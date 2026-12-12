##============================================================================##
## 02a - Data tidying: create baseline ZIP code shapefiles
### Use ESRI polygons
### Use HUD centroids
### Find non-matching and replace with geometric centroids 

## setup ---------------------------------------------------------------------

pacman::p_load(
  tidyverse,
  sf,
  ggsflabel
)

crs_wgs84  <- st_crs(4326)  # WGS84 coordinate reference system

## data import ---------------------------------------------------------------

zip_centroids <- st_read("https://services.arcgis.com/VTyQ9soqVukalItT/arcgis/rest/services/ZIP_Code_Population_Weighted_Centroids/FeatureServer/0/query?outFields=*&where=1%3D1&f=geojson") %>% 
  st_transform(crs = crs_wgs84)

# https://services.arcgis.com/P3ePLMYs2RVChkJx/arcgis/rest/services/USA_ZIP_Code_Areas_anaylsis/FeatureServer/0/
esri_zip <- st_read("https://services.arcgis.com/P3ePLMYs2RVChkJx/arcgis/rest/services/USA_ZIP_Code_Areas_anaylsis/FeatureServer/0/query?outFields=*&where=1%3D1&f=geojson") %>% 
  st_transform(crs = crs_wgs84)

bm_zip <- st_read("data/raw/shapefiles/ZIP shapefile/California_Zip_Codes.shp") %>% 
  st_transform(crs = crs_wgs84) %>% 
  sf::st_make_valid()

## data wrangle -------------------------------------------------------------

ca_esri_zip <- esri_zip %>% filter(STATE == "CA") %>% 
  select(-OBJECTID)
ca_zip_centroids <- zip_centroids %>% 
  filter(STD_ZIP5 %in% ca_esri_zip$ZIP_CODE) %>% 
  select(-OBJECTID)

intersections <- ca_zip_centroids %>% 
  st_join(ca_esri_zip, join = st_within)

# which centroids fall within the same polygon?
intersections %>% filter(STD_ZIP5 == ZIP_CODE) %>% nrow()

# which don't?
intersections %>% filter(STD_ZIP5 != ZIP_CODE) %>% nrow()

non_within <- intersections %>% filter(STD_ZIP5 != ZIP_CODE)
no_within_zip <- ca_esri_zip %>% filter(ZIP_CODE %in% non_within$STD_ZIP5)

# assign zip codes that don't have matching points to polygons a geometric centroid
non_within_centroids <- no_within_zip %>% st_centroid()
not_included_centroids <- ca_esri_zip %>% 
  filter(ZIP_CODE %!in% ca_zip_centroids$STD_ZIP5) %>% 
  st_centroid()

## bind back into one centroid file

new_centroids <- bind_rows(
  # matching centroids + polygons
  intersections %>% 
    filter(STD_ZIP5 == ZIP_CODE),
  # non matching centroids + polygons, assigned geometric centroid
  non_within_centroids,
  # polygons that didn't have centroids, assigned geometry centroid
  not_included_centroids
) %>% 
  select(zipcode = ZIP_CODE)

## save files ----------------------------------------------------------------
st_write(new_centroids, "data/interim/shapefiles/zip_popweight_centroids.geojson", append=FALSE)
st_write(ca_esri_zip, "data/interim/shapefiles/zip_polygons.geojson", append=FALSE)

