##============================================================================##
## 04b - Untransformed models

## setup ---------------------------------------------------------------------

pacman::p_load(
  tidyverse, #tidy data toolkit
  magrittr,  #mapping functions, extended pipe
  sf,        #spatial structure
  lme4,      #mixed models
  fixest     #estimator w/ robust SEs
)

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
  # model_formula <- str_c(out, " ~ exposure + tmmx_C + PM_daily_avg + holiday + sph | stratum")
  
  # for sensitivity test: interaction with daily SD
  # model_formula <- str_c(out, " ~ ", "exposure*PM_daily_sd + tmmx_C + holiday + sph | stratum")
  
  # for main models
  model_formula <- str_c(out, " ~ exposure + tmmx_C + holiday + sph | stratum")
  
  model <- feglm(as.formula(model_formula),
               data=dat, 
               family=poisson(link = "log"),
               vcov = ~zipcode)
  
  summary(model)$coeftable %>% 
    as.data.frame() %>% 
    rownames_to_column(var = "variable") %>% 
    janitor::clean_names() %>% 
    mutate(
      # Air_Basin = air_basin,
      Exposure = exp,
      Outcome = out,
      Scale = scalar,
      Name = name,
      IRR = exp(estimate),
      LCI = exp(estimate - (1.96*std_error)),
      UCI = exp(estimate + (1.96*std_error)),
      aic = stats::AIC(model)
      )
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