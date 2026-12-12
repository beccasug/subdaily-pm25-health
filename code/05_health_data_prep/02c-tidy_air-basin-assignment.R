##============================================================================##
## 02c - Tidying: ZIP Code - Air Basins
# Assign each ZIP code with an air basin

## setup ---------------------------------------------------------------------

pacman::p_load(
  tidyverse,
  sf
)

crs_wgs84  <- st_crs(4326)  # WGS84 coordinate reference system

## data import --------------------------------------------------------------

zip_codes <- readRDS("data/interim/shapefiles/zip_polygons.geojson")

# https://www.arcgis.com/home/item.html?id=92a150b5365b4a73b99acbc14947eced#overview
air_basins <- st_read("~/OneDrive - UCSF/protect-obj-2/data/raw/air-basins/ca_air_basins/CaAirBasin.shp")

air_basins %<>% 
  st_transform(crs = st_crs(zip_codes))

# 2. Calculate initial area of the target polygons
zip_codes$area_orig <- st_area(zip_codes)

# 3. Perform intersection (keeps attributes from both)
intersections <- st_intersection(zip_codes, air_basins)

# 4. Calculate intersection area
intersections$area_inter <- st_area(intersections)

# 5. Calculate percentage intersection
intersections <- intersections %>%
  mutate(percent_overlap = as.numeric(area_inter / area_orig))

# 6. Assign each ZCTA its maximum intersecting air basin 
zip_air_basin <- intersections %>% 
  st_drop_geometry() %>% 
  group_by(ZIP_CODE) %>% 
  slice_max(percent_overlap) %>% 
  mutate(zipcode = as.numeric(ZIP_CODE)) %>% 
  ungroup() %>% 
  select(zipcode, percent_overlap, Air_Basin = NAME) %>% 
  distinct(.keep_all = T)

## save data ----------------------------------------------------------------
save(zip_air_basin, file = "data/interim/air_basins/zip_air_basin.rds")