##============================================================================##
## 04a - Transformed models

## setup ---------------------------------------------------------------------

pacman::p_load(
  tidyverse, #tidy data toolkit
  magrittr,  #mapping functions, extended pipe
  sf,        #spatial structure
  lme4,      #mixed models
  gnm        #generalized non linear models
)

### Modeling function -------------------------------------------------------
mod_func <- function(exp, out, hour_scalar, 
                     # has additional parameters for stratified models
                     # daily_cat
                     # air_basin
){
  
  dat <- data %>% 
    mutate(!!sym(exp) := !!sym(exp)/hour_scalar) #%>% 
    
    # filter(AQI_category == daily_cat)
    # filter(Air_Basin == air_basin)
  
  model_formula <- str_c(out, " ~ ", exp, "+ tmmx_C + holiday + sph")
  
  model <- gnm(as.formula(model_formula),
               data=dat, 
               family=quasipoisson,
               eliminate=factor(stratum))
  
  summary(model)$coef %>% 
    data.frame() %>% 
    rownames_to_column(var = "variable") %>% 
    mutate(
      # Air_Basin = air_basin,
      # Daily_AQI_Cat = daily_cat,
      Exposure = exp,
      Outcome = out,
      Hr_Scale = hour_scalar,
      IRR = exp(Estimate),
      LCI = exp(Estimate - (1.96*`Std..Error`)),
      UCI = exp(Estimate + (1.96*`Std..Error`)))
}

# gather arguments
# first df is to estimate subdaily IRRs
arg_df <- expand_grid(
  exp = data %>% select(AQI_good_hours:AQI_haz_hours,
  ) %>% colnames(),
  out = data %>% dplyr::select(all_resp) %>% colnames(),
  hour_scalar = seq(1:24),
  # daily_cat = unique(data$AQI_category)
  # air_basin = unique(data$Air_Basin)
) %>% 
  # following arguments are to estimate daily IRRs
  bind_rows(
    expand_grid(
      exp = data %>% select(
        daily_AQI_good:daily_AQI_mod
      ) %>% colnames(),
      out = data %>% dplyr::select(all_resp) %>% colnames(),
      hour_scalar = 1,
      # daily_cat = unique(data$AQI_category)
      air_basin = unique(data$Air_Basin)
    )
  )

# define arguments to map over
arg_list <- list(
  exp = arg_df$exp,
  out = arg_df$out,
  hour_scalar = arg_df$hour_scalar,
  # daily_cat = arg_df$daily_cat
  # air_basin = arg_df$air_basin
)

# map over permutations and model each
aqi_results <- pmap_dfr(
  arg_list,
  mod_func,
  .progress = T
)