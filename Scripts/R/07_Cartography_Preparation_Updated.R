# =====================================================
# GEOM184 - TAPAJOS FOREST FIRE RECOVERY
# Stage 6: Cartography preparation
# =====================================================

library(terra)

project_dir <- "C:/LocalData/Geom184_Tapajos"

landsat_dir <- file.path(
  project_dir,
  "Raw_Data",
  "Landsat"
)

output_dir <- file.path(
  project_dir,
  "Processed_Data"
)

# =====================================================
# INSPECT MAPPING DATASETS
# =====================================================

boundaries <- vect(
  file.path(
    landsat_dir,
    "Tapajos_boundaries.geojson"
  )
)

forest_mask <- rast(
  file.path(
    landsat_dir,
    "Tapajos_Forest_Groups.tif"
  )
)

land_fire <- rast(
  file.path(
    landsat_dir,
    "Tapajos_land_fire_groups.tif"
  )
)

cat("\nBOUNDARY ATTRIBUTES\n")
print(as.data.frame(boundaries))

cat("\nBOUNDARY COORDINATE SYSTEM\n")
print(crs(boundaries))

cat("\nLAND COVER AND FIRE RASTER\n")
print(land_fire)

cat("\nLAND COVER AND FIRE VALUES\n")
print(freq(land_fire))

# =====================================================
# LOAD VALID ANNUAL NBR
# =====================================================

load_nbr <- function(yr) {
  
  img <- rast(
    file.path(
      landsat_dir,
      paste0("Tapajos_Landsat_", yr, ".tif")
    )
  )
  
  stopifnot(
    compareGeom(forest_mask, img[[7]])
  )
  
  nbr <- img[[7]]
  clear_dates <- img[[9]]
  
  # Remove invalid observations
  nbr <- ifel(
    nbr == -9999 | clear_dates < 1,
    NA,
    nbr
  )
  
  return(nbr)
}

# Load baseline and comparison years
nbr2014 <- load_nbr(2014)
nbr2015 <- load_nbr(2015)
nbr2016 <- load_nbr(2016)
nbr2018 <- load_nbr(2018)
nbr2024 <- load_nbr(2024)

# Require valid observations in both baseline years
nbr_baseline <- (nbr2014 + nbr2015) / 2

# Calculate dNBR
dnbr2016 <- nbr_baseline - nbr2016
dnbr2018 <- nbr_baseline - nbr2018
dnbr2024 <- nbr_baseline - nbr2024

# Eligible forest mask
eligible_mask <- ifel(
  forest_mask == 1 | forest_mask == 2,
  1,
  NA
)

# =====================================================
# EXPORT PRE-FIRE BASELINE
# =====================================================

writeRaster(
  nbr_baseline,
  file.path(
    output_dir,
    "Tapajos_NBR_Baseline_2014_2015.tif"
  ),
  overwrite = TRUE,
  datatype = "FLT4S",
  NAflag = -9999
)

# =====================================================
# EXPORT dNBR DATASETS
# =====================================================

dnbr_list <- list(
  "2016" = dnbr2016,
  "2018" = dnbr2018,
  "2024" = dnbr2024
)

for (yr in names(dnbr_list)) {
  
  dnbr <- dnbr_list[[yr]]
  
  # All valid exported pixels
  writeRaster(
    dnbr,
    file.path(
      output_dir,
      paste0("Tapajos_dNBR_", yr, ".tif")
    ),
    overwrite = TRUE,
    datatype = "FLT4S",
    NAflag = -9999
  )
  
  # Eligible forest pixels only
  dnbr_eligible <- mask(
    dnbr,
    eligible_mask
  )
  
  writeRaster(
    dnbr_eligible,
    file.path(
      output_dir,
      paste0(
        "Tapajos_dNBR_Eligible_",
        yr,
        ".tif"
      )
    ),
    overwrite = TRUE,
    datatype = "FLT4S",
    NAflag = -9999
  )
}

cat("\nMAPPING DATASETS EXPORTED\n")

print(
  list.files(
    output_dir,
    pattern = "\\.tif$"
  )
)

# =====================================================
# PREPARE STUDY AREA MAP LAYERS
# =====================================================

# Extract the 2015 land cover band
landcover2015 <- land_fire[[3]]

stopifnot(
  grepl("2015", names(landcover2015))
)

names(landcover2015) <- "Land_cover_2015"

writeRaster(
  landcover2015,
  file.path(
    output_dir,
    "Tapajos_Land_Cover_2015.tif"
  ),
  datatype = "INT1U",
  NAflag = 255,
  overwrite = TRUE
)

# Remove non-eligible pixels from the forest groups
forest_display <- ifel(
  forest_mask == 1 | forest_mask == 2,
  forest_mask,
  NA
)

writeRaster(
  forest_display,
  file.path(
    output_dir,
    "Tapajos_Eligible_Forest_Display.tif"
  ),
  datatype = "INT1U",
  NAflag = 255,
  overwrite = TRUE
)


# =====================================================
# FIGURE 3: ADD dNDVI AND dEVI CHANGE RASTERS
# =====================================================
# Preserve the original cartography workflow above.
# Use the already-calculated seasonal indices exported
# from GEE, rather than recalculating indices from
# seasonal median reflectance bands.
# Baseline: valid observations in BOTH 2014 and 2015.
# Positive change = increase relative to baseline.
# As for the original full dNBR maps, retain all valid
# pixels within the exported study/reference polygons,
# not just the eligible forest groups.

load_valid_index <- function(yr, index_name, band_number) {
  img <- rast(file.path(landsat_dir,
                        paste0("Tapajos_Landsat_", yr, ".tif")))

  stopifnot(nlyr(img) >= 9,
            names(img)[band_number] == index_name,
            names(img)[9] == "clear_dates",
            compareGeom(forest_mask, img[[band_number]]))

  index <- img[[band_number]]
  clear_dates <- img[[9]]

  # The same minimum clear-date requirement as load_nbr().
  valid_index <- ifel(
    is.na(index) | is.na(clear_dates) |
      index == -9999 | clear_dates < 1,
    NA,
    index
  )

  return(valid_index)
}

index_bands <- c(NDVI = 6L, EVI = 8L)
comparison_years <- c(2016L, 2018L, 2024L)

for (index_name in names(index_bands)) {
  band_number <- index_bands[[index_name]]

  index2014 <- load_valid_index(2014, index_name, band_number)
  index2015 <- load_valid_index(2015, index_name, band_number)

  # Arithmetic propagates missing data: both years are required.
  baseline <- (index2014 + index2015) / 2

  for (yr in comparison_years) {
    observed <- load_valid_index(yr, index_name, band_number)
    difference <- observed - baseline
    names(difference) <- paste0("d", index_name)

    output_file <- file.path(
      output_dir, paste0("Tapajos_d", index_name, "_", yr, ".tif")
    )

    writeRaster(difference, output_file, overwrite = TRUE,
                datatype = "FLT4S", NAflag = -9999)

    # Report the actual range and valid pixel count (not display limits).
    cat("\nEXPORTED:", basename(output_file), "\n")
    print(global(difference, c("min", "max", "mean"), na.rm = TRUE))
    print(global(!is.na(difference), "sum", na.rm = TRUE))
  }
}

cat("\nFIGURE 3: ADDITIONAL CHANGE RASTERS EXPORTED\n")
