# =====================================================
# GEOM184 - TAPAJOS FOREST FIRE RECOVERY
# Stage 1: Data preparation and verification
# =====================================================

library(terra)

# Select Tapajos_Landsat_Annual_Statistics.csv
annual_file <- file.choose()

# Identify the raw data folder
project_dir <- "C:/LocalData/Geom184_Tapajos"

data_dir <- file.path(project_dir, "Raw_Data")
cat("Data directory:\n", data_dir, "\n\n")

# List all available files
files <- list.files(
  data_dir,
  recursive = TRUE,
  full.names = TRUE
)

print(files)

# Check all eleven annual Landsat rasters
years <- 2014:2024

expected <- paste0(
  "Tapajos_Landsat_", years, ".tif"
)

inventory <- data.frame(
  Year = years,
  File = expected,
  Available = expected %in% basename(files)
)

print(inventory)

cat("\nAvailable Landsat rasters:",
    sum(inventory$Available), "of 11\n")

cat("\nMissing rasters:\n")

print(
  inventory$File[!inventory$Available]
)

# =====================================================
# VERIFY ANNUAL STATISTICS
# =====================================================

annual <- read.csv(annual_file)

cat("\nANNUAL STATISTICS\n")

print(names(annual))

cat("\nNumber of records:", nrow(annual), "\n")

print(table(annual$year, annual$forest_group))

cat("\nMissing values:\n")

print(colSums(is.na(annual)))

# =====================================================
# VERIFY LANDSAT RASTER PROPERTIES
# =====================================================

raster_paths <- files[
  match(expected, basename(files))
]

landsat <- lapply(raster_paths, rast)

names(landsat) <- years

# Use 2014 as the reference raster
reference <- landsat[[1]]

# Display reference raster properties
cat("\nREFERENCE RASTER\n")

print(reference)

# Check all annual rasters
raster_checks <- data.frame(
  Year = years,
  
  Bands = sapply(landsat, nlyr),
  
  Resolution_X = sapply(landsat, function(x) res(x)[1]),
  
  Resolution_Y = sapply(landsat, function(x) res(x)[2]),
  
  Aligned = sapply(landsat, function(x) {
    
    compareGeom(
      reference,
      x,
      stopOnError = FALSE
    )
    
  })
)

cat("\nRASTER ALIGNMENT RESULTS\n")

print(raster_checks)

# =====================================================
# VERIFY SUPPORTING RASTERS
# =====================================================

forest_groups <- rast(
  files[match(
    "Tapajos_Forest_Groups.tif",
    basename(files)
  )]
)

agriculture_distance <- rast(
  files[match(
    "Tapajos_Distance_to_Agriculture.tif",
    basename(files)
  )]
)

cat("\nForest mask alignment:\n")

print(compareGeom(
  reference,
  forest_groups,
  stopOnError = FALSE
))

cat("\nAgricultural distance alignment:\n")

print(compareGeom(
  reference,
  agriculture_distance,
  stopOnError = FALSE
))

cat("\nForest classification values:\n")

print(freq(forest_groups))

