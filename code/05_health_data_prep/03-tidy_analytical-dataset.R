##============================================================================##
## 03 - Analytical dataset formation

## setup ---------------------------------------------------------------------

pacman::p_load(
  tidyverse,     #tidy data toolkit
  magrittr,      #mapping functions, extended pipe
  sf,            #spatial structure
  tigris,        #spatial datasets
  zctaCrosswalk  #spatial datasets
  ) 

## data import ---------------------------------------------------------------

# ESRI-maintained California ZIP codes https://gis.data.ca.gov/datasets/ca-zip-code-boundaries/about
zip_ca <- st_read("USA_ZIP_Code_Areas_anaylsis_-8030337519481127108.geojson")

# Extreme heat data via UCSD / Benmarhnia Lab
load("gridmet_temperature_CAzip_99to22.RData")

# Humidity data (see 02b)
sph <- readRDS("gridmet_sph_2018-2025.rds")

# AQI PM (objective 2)
aqi_pm <- readRDS("pm_daily_metrics-2018_2023.rds") %>% 
  mutate(date = as_date(date))

# air basins (see 02c)
zip_air_basin <- read_rds("zip_air_basin.rds")

# health outcomes
hcai_pdd <- readRDS("pdd_with_icd_zcta_day.rds") 
hcai_ed <- readRDS("ed_with_icd_zcta_day.rds") 

## data wrangle -------------------------------------------------------------

# Get date range
min_date <- min(aqi_pm$date)
max_date <- max(aqi_pm$date)

hcai_clean <- bind_rows(
  ed_with_icd_zcta_day %>% 
  # hcai_ed %>% 
    mutate(outcome_source = "EDVs"),
  pdd_with_icd_zcta_day %>% 
  # hcai_pdd %>% 
    mutate(outcome_source = "Hospitalizations")
) %>% 
  # exclude non-geolocated observations
  filter(!patzip %in% c("", "00000", "99999", "XXXXX", "YYYYY", "ZZZZZ"),
         is.na(patzip) == F)

health_data_zip <- hcai_clean %>%
  filter(
    # filter for California ZIP codes
    patzip %in% zip_ca$ZIP_CODE,
    # bound by date range of exposure data
    date >= min_date,
    date <= max_date,
  ) %>% 
  mutate(
    zipcode = as.numeric(patzip)
  )

data <- aqi_pm %>% 
  right_join(
    health_data_zip,
    by = c("date", "zipcode")
  ) %>% 
  mutate(
    # add temporal vars: year, month, day of week, week of month, holidays
    year = year(date),
    month = month(date),
    dow = wday(date),
    day = lubridate::day(date),
    wom = (day - 1) %/% 7 + 1,
    #  New Year’s Day, Memorial Day, Independence Day, Labor Day,Thanksgiving, and Christmas Day
    holiday = case_when(
      month == 1 & day == 1 ~ 1,
      month == 5 & dow == 1 & wom == 4 ~ 1,
      month == 7 & day == 4 ~ 1,
      month == 9 & dow == 1 & wom == 1 ~ 1,
      month == 11 & dow == 4 & wom == 4 ~ 1,
      month == 12 & day == 25 ~ 1,
      TRUE ~ 0
    )
  ) %>% 
  # excludes days with no pollution data
  filter(is.na(available_hours) == F,
  ) %>% 
  mutate(
    # assigns daily AQI categories for PM
    daily_AQI_good = ifelse(PM_daily_avg <= 9, 1, 0),
    daily_AQI_mod = ifelse(PM_daily_avg > 9 & PM_daily_avg <= 35.4, 1, 0),
    daily_AQI_unh_sg = ifelse(PM_daily_avg > 35.4 & PM_daily_avg <= 55.4, 1, 0),
    daily_AQI_unh = ifelse(PM_daily_avg > 55.4 & PM_daily_avg <= 125.4, 1, 0),
    daily_AQI_vunh = ifelse(PM_daily_avg > 125.4 & PM_daily_avg <= 225.4, 1, 0),
    daily_AQI_haz = ifelse(PM_daily_avg > 225.4, 1, 0),
  ) %>% 
  mutate(
    asthma_copd = asthma+copd,
  ) %>% 
  left_join(
    temp_99to22, 
    by = c("zipcode" = "zip", 
           "date" = "date")
  ) %>% 
  left_join(
    zip_air_basin
  ) %>% 
  left_join(
    sph %>% mutate(zipcode = as.numeric(zipcode)), by = c("zipcode", "date")
  )

# define unique strata
data$stratum <- as.factor(as.factor(data$year):as.factor(data$month):as.factor(data$dow):as.factor(data$zipcode))

### Tabular summary statistics ----

data %>% 
  pivot_longer(
    cols = c("PM_max_1hr", "PM_max_2hr", "PM_max_4hr", "PM_max_8hr", "PM_daily_avg")
  ) %>% 
  select(
    zipcode, date, name, value, Air_Basin
  ) %>%
  group_by(name, Air_Basin) %>% 
  summarise(
    mean = mean(value, na.rm = T),
    sd = sd(value, na.rm = T),
    median = median(value, na.rm = T),
    iqr = IQR(value, na.rm = T)
  ) %>% 
  mutate_if(is.numeric, round, 1) %>% 
  mutate(`Mean (SD)` = str_c(mean, " (", sd, ")"),
         `Median [IQR]` = str_c(median, " (", iqr, ")")) %>% 
  select(variable = name, `Air Basin` = Air_Basin, `Mean (SD)`, `Median [IQR]`) %>% 
  write_csv(file = "output/aqi/sum_stats_ca_model_air_basin.csv")

aqi_pm %>% 
  pivot_longer(
    cols = c("PM_max_1hr", "PM_max_2hr", "PM_max_4hr", "PM_max_8hr", "PM_daily_avg")
  ) %>% 
  select(
    zipcode, date, name, value
  ) %>%
  group_by(name) %>% 
  summarise(
    mean = mean(value, na.rm = T),
    sd = sd(value, na.rm = T),
    median = median(value, na.rm = T),
    iqr = IQR(value, na.rm = T)
  ) %>% 
  mutate_if(is.numeric, round, 1) %>% 
  mutate(`Mean (SD)` = str_c(mean, " (", sd, ")"),
         `Median [IQR]` = str_c(median, " (", iqr, ")")) %>% 
  select(variable = name, `Mean (SD)`, `Median [IQR]`) %>% 
  write_csv(file = "output/aqi/sum_stats_all_data.csv")






