##============================================================================##
## 04b - Untransformed models

## setup ---------------------------------------------------------------------

pacman::p_load(
  tidyverse, #tidy data toolkit
  magrittr,  #mapping functions, extended pipe
  sf,        #spatial structure
  lme4,      #mixed models
  gnm        #generalized non linear models
)

# function to extract quasi-AIC
calc_qaic <- function(model, chat) {
  # Extract log likelihood and degrees of freedom
  ll <- as.numeric(logLik(model))
  
  # K = number of parameters (plus 1 to account for estimating chat)
  k <- attr(logLik(model), "df") + 1 
  
  # Formula
  qaic_val <- (-2 * ll / chat) + (2 * k)
  return(qaic_val)
}

# pivot untransformed vars longer
data %<>% 
  pivot_longer(
    cols = c(
      "PM_daily_avg", "PM_max_1hr", "PM_max_2hr", "PM_max_4hr", "PM_max_8hr"),
    names_to = "measure",
    values_to = "exposure"
  )

# determine scalars for specific Air Basin x PM metric
sds <- data %>% 
  group_by(
    Air_Basin,
    measure) %>%
  summarise(
    iqr = IQR(exposure, na.rm = T),
    sd = sd(exposure, na.rm = T),
    med = median(exposure, na.rm = T),
    standard = 10
  ) %>% 
  ungroup()

# define unique strata
data$stratum <- as.factor(as.factor(data$year):as.factor(data$month):as.factor(data$dow):as.factor(data$zipcode))

### Modeling function -------------------------------------------------------
mod_func <- function(exp, out, scalar, name, 
                     # optionally can stratify by air basin
                     air_basin){
  
  dat <- data %>% 
    filter(measure == exp,
           # Air_Basin == air_basin
    ) %>% 
    drop_na() %>% 
    mutate(exposure = exposure/scalar)
  
  # for sensitivity test: adjusted for daily average PM
  # model_formula <- str_c(out, " ~ exposure + tmmx_C + PM_daily_avg + holiday + sph")
  
  # for sensitivity test: interaction with daily SD
  # model_formula <- str_c(out, " ~ ", "exposure*PM_daily_sd + tmmx_C + holiday + sph")
  
  # for main models
  model_formula <- str_c(out, " ~ exposure + tmmx_C + holiday + sph")
  
  model <- gnm(as.formula(model_formula),
               data=dat, 
               family=quasipoisson,
               eliminate=factor(stratum))
  
  summary(model)$coef %>% 
    data.frame() %>% 
    rownames_to_column(var = "variable") %>% 
    mutate(
      # Air_Basin = air_basin,
      Exposure = exp,
      Outcome = out,
      Scale = scalar,
      Name = name,
      IRR = exp(Estimate),
      LCI = exp(Estimate - (1.96*`Std..Error`)),
      UCI = exp(Estimate + (1.96*`Std..Error`)),
      qAIC = calc_qaic(model))
}

# gather arguments
arg_df <- expand_grid(
  exp = data %>% pull(measure) %>% unique(),
  out = data %>% dplyr::select(all_resp) %>% colnames(),
  air_basin = unique(data$Air_Basin)
) %>% 
  left_join(
    sds %>% 
      # pull scalar of choice for each air basin metric
      select(measure, 
             Air_Basin, 
             standard) %>% 
      pivot_longer(cols = -c(measure, Air_Basin
      ), 
      values_to = "scalar"), 
    by = c(
      "exp" = "measure", 
      "air_basin" = "Air_Basin"
    )
  )

# define arguments to map over
arg_list <- list(
  exp = arg_df$exp,
  out = arg_df$out,
  air_basin = arg_df$air_basin,
  name = arg_df$name,
  scalar = arg_df$scalar
)

# map over permutations and model
untransformed_results <- pmap_dfr(
  arg_list,
  mod_func,
  .progress = T
)