##============================================================================##
## 02b - Data acquisition: ZIP gridmet
### Assign tmmn and tmmx to zip code geometric centroids for years of interest

## setup ---------------------------------------------------------------------

pacman::p_load(
  terra, 
  lubridate)

## data import ---------------------------------------------------------------

### centroid data ----
zip_centroids <- st_read("zip_popweight_centroids.geojson")

zip_centroids_index <- zip_centroids %>% 
  mutate(ID = row_number()) %>% 
  st_drop_geometry()

### gridmet data ----
tmmn_files <- list.files("data/raw/gridmet/tmmn", full.names = T)
tmmx_files <- list.files("data/raw/gridmet/tmmx", full.names = T)
sph_files <- list.files("data/raw/gridmet/sph", full.names = T)

## process data ----

### function to pull and process data ----

process_func <- function(temp, year){
  
  temp_rast <- rast(str_c("data/raw/gridmet/", temp, "/", temp, "_", year, ".nc"))
  temp_point_values <- extract(temp_rast, temp_centroids)
  
  temp_df <- temp_point_values %>%
    pivot_longer(cols = -"ID") %>%
    mutate(
      excel_num = as.numeric(str_extract(name, pattern = "[0-9]{5}")),
      date = as_date(excel_num, origin = "1899-12-30"),
      type = temp
      ) %>%
    left_join(
      zip_centroids_index, by = "ID"
    ) %>%
    select(zipcode, date, type, value)

  return(temp_df)
}

# test
temp_results <- process_func("tmmn", 2018)

# args
years <- c(2018:2025)

arg_df <- expand_grid(
  temp = c("sph"),
  year = years
)

arg_list <- list(
  temp = arg_df$temp,
  year = arg_df$year
)

# map function over arguments
temp_results <- pmap_dfr(
  .l = arg_list,
  .f = process_func,
  .progress = T
)

# pivot wider
gridmet_zip <- temp_results %>% 
  pivot_wider(
    names_from = type,
    values_from = value
  ) 
## save results -------------------------------------------------------------
write_rds(gridmet_zip, file = "data/interim/gridmet/gridmet_sph_2018-2025.rds")
