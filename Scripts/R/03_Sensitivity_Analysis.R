# =====================================================
# GEOM184 - TAPAJOS FOREST FIRE RECOVERY
# Stage 3: Sensitivity analysis
# =====================================================

project_dir <- "C:/LocalData/Geom184_Tapajos"

# Import annual statistics
annual <- read.csv(
  file.path(
    project_dir,
    "Statistics",
    "Tapajos_Landsat_Annual_Statistics.csv"
  )
)

# Separate forest groups
burned <- subset(
  annual, forest_group == "Burned"
)

reference <- subset(
  annual, forest_group == "Reference"
)

burned <- burned[order(burned$year), ]
reference <- reference[order(reference$year), ]

years <- 2014:2024
indices <- c("NBR", "NDVI", "EVI")

stopifnot(
  all(burned$year == years),
  all(reference$year == years)
)

# Define alternative baselines
baselines <- list(
  "2014 only" = 2014,
  "2015 only" = 2015,
  "2014-2015 mean" = c(2014, 2015)
)

# Function to identify first observed recovery
first_recovery <- function(year, change) {
  
  valid <- year > 2016 &
    is.finite(change) &
    change >= 0
  
  if (any(valid)) {
    
    return(min(year[valid]))
    
  } else {
    
    return(NA_integer_)
    
  }
}

# Store results
sensitivity <- list()

counter <- 1

# Compare every index and baseline
for (idx in indices) {
  
  column <- paste0(idx, "_mean")
  
  b <- burned[[column]]
  r <- reference[[column]]
  
  for (baseline_name in names(baselines)) {
    
    pre <- years %in% baselines[[baseline_name]]
    
    b_base <- mean(b[pre])
    r_base <- mean(r[pre])
    
    # Absolute recovery
    absolute <- b - b_base
    
    # Reference-adjusted recovery
    adjusted <- (b - b_base) - (r - r_base)
    
    sensitivity[[counter]] <- data.frame(
      
      Index = idx,
      
      Baseline = baseline_name,
      
      Burned_baseline = b_base,
      
      Reference_baseline = r_base,
      
      Decline_2016_percent =
        -100 * absolute[years == 2016] / b_base,
      
      Absolute_recovery_year =
        first_recovery(years, absolute),
      
      Adjusted_recovery_year =
        first_recovery(years, adjusted),
      
      Absolute_change_2024 =
        absolute[years == 2024],
      
      Adjusted_change_2024 =
        adjusted[years == 2024]
      
    )
    
    counter <- counter + 1
    
  }
  
}

# Combine sensitivity results
baseline_sensitivity <- do.call(
  rbind,
  sensitivity
)

rownames(baseline_sensitivity) <- NULL

# Display results
print(baseline_sensitivity)

# Export results
write.csv(
  baseline_sensitivity,
  file.path(
    project_dir,
    "Processed_Data",
    "Baseline_Sensitivity.csv"
  ),
  row.names = FALSE
)

# =====================================================
# STAGE 3.2 - OBSERVATION THRESHOLD SENSITIVITY
# =====================================================

library(terra)

# Locate Landsat rasters
landsat_dir <- file.path(
  project_dir,
  "Raw_Data",
  "Landsat"
)

raster_files <- file.path(
  landsat_dir,
  paste0("Tapajos_Landsat_", years, ".tif")
)

stopifnot(all(file.exists(raster_files)))

# Load forest classification
forest_mask <- rast(
  file.path(
    landsat_dir,
    "Tapajos_Forest_Groups.tif"
  )
)

forest <- values(
  forest_mask,
  mat = FALSE
)

# Forest classification codes
groups <- c(
  "Burned" = 1,
  "Reference" = 2
)

# Alternative observation thresholds
thresholds <- c(1, 3)

# Store results
pixel_results <- list()

# Process each annual Landsat raster
for (yr in years) {
  
  cat("Processing year:", yr, "\n")
  
  img <- rast(
    file.path(
      landsat_dir,
      paste0("Tapajos_Landsat_", yr, ".tif")
    )
  )
  
  # Extract NDVI, NBR, EVI and clear date count
  v <- values(
    img[[c(6, 7, 8, 9)]],
    mat = TRUE
  )
  
  colnames(v) <- c(
    "NDVI", "NBR", "EVI", "clear_count"
  )
  
  # Remove remaining NoData values
  v[v == -9999] <- NA_real_
  
  # Require valid values for all three indices
  valid_indices <- rowSums(
    is.finite(v[, 1:3])
  ) == 3
  
  for (threshold in thresholds) {
    
    for (group in names(groups)) {
      
      eligible <- !is.na(forest) &
        forest == groups[group]
      
      valid <- eligible &
        valid_indices &
        is.finite(v[, "clear_count"]) &
        v[, "clear_count"] >= threshold
      
      n_valid <- sum(valid)
      n_eligible <- sum(eligible)
      
      pixel_results[[length(pixel_results) + 1]] <-
        data.frame(
          
          year = yr,
          forest_group = group,
          minimum_clear_dates = threshold,
          
          eligible_pixels = n_eligible,
          valid_pixels = n_valid,
          
          coverage_percent =
            100 * n_valid / n_eligible,
          
          NDVI_mean = if (n_valid > 0)
            mean(v[valid, "NDVI"])
          else NA_real_,
          
          NBR_mean = if (n_valid > 0)
            mean(v[valid, "NBR"])
          else NA_real_,
          
          EVI_mean = if (n_valid > 0)
            mean(v[valid, "EVI"])
          else NA_real_
          
        )
    }
  }
}

# Combine results
pixel_sensitivity <- do.call(
  rbind,
  pixel_results
)

rownames(pixel_sensitivity) <- NULL

# Display results
print(pixel_sensitivity)

# Export annual results
write.csv(
  pixel_sensitivity,
  file.path(
    project_dir,
    "Processed_Data",
    "Observation_Threshold_Sensitivity.csv"
  ),
  row.names = FALSE
)

# =====================================================
# COMPARE RECOVERY BETWEEN OBSERVATION THRESHOLDS
# =====================================================

threshold_recovery <- list()

for (threshold in c(1, 3)) {
  
  b <- subset(
    pixel_sensitivity,
    forest_group == "Burned" &
      minimum_clear_dates == threshold
  )
  
  r <- subset(
    pixel_sensitivity,
    forest_group == "Reference" &
      minimum_clear_dates == threshold
  )
  
  b <- b[order(b$year), ]
  r <- r[order(r$year), ]
  
  stopifnot(
    all(b$year == years),
    all(r$year == years)
  )
  
  pre <- years %in% c(2014, 2015)
  
  for (idx in indices) {
    
    column <- paste0(idx, "_mean")
    
    # Recalculate baseline for each threshold
    b_base <- mean(b[[column]][pre])
    r_base <- mean(r[[column]][pre])
    
    # Absolute and reference-adjusted change
    absolute <- b[[column]] - b_base
    
    adjusted <- absolute -
      (r[[column]] - r_base)
    
    # Recovery years
    absolute_year <- first_recovery(
      years,
      absolute
    )
    
    adjusted_year <- first_recovery(
      years,
      adjusted
    )
    
    # Record results
      threshold_recovery[[length(threshold_recovery) + 1]] <- data.frame(
      
      Index = idx,
      
      Minimum_clear_dates = threshold,
      
      Burned_baseline = b_base,
      
      Reference_baseline = r_base,
      
      Decline_2016_percent =
        -100 * absolute[years == 2016] /
        b_base,
      
      Absolute_recovery_year =
        absolute_year,
      
      Adjusted_recovery_year =
        adjusted_year,
      
      Adjusted_change_2018 =
        adjusted[years == 2018],
      
      Adjusted_change_2024 =
        adjusted[years == 2024]
      
    )
    
  }
  
}

# Combine results
threshold_summary <- do.call(
  rbind,
  threshold_recovery
)

rownames(threshold_summary) <- NULL

# Display results
print(threshold_summary)

# Export summary
write.csv(
  threshold_summary,
  file.path(
    project_dir,
    "Processed_Data",
    "Observation_Threshold_Recovery.csv"
  ),
  row.names = FALSE
)

# =====================================================
# STAGE 3.3 - CONSISTENT PIXEL ANALYSIS
# =====================================================

# Load annual vegetation and observation values
annual_values <- list()

for (yr in years) {
  
  img <- rast(
    file.path(
      landsat_dir,
      paste0("Tapajos_Landsat_", yr, ".tif")
    )
  )
  
  v <- values(
    img[[c(6, 7, 8, 9)]],
    mat = TRUE
  )
  
  colnames(v) <- c(
    "NDVI", "NBR", "EVI", "clear_count"
  )
  
  v[v == -9999] <- NA_real_
  
  annual_values[[as.character(yr)]] <- v
}

# Function to identify valid pixels
valid_pixels <- function(v, threshold) {
  
  rowSums(is.finite(v[, 1:3])) == 3 &
    is.finite(v[, "clear_count"]) &
    v[, "clear_count"] >= threshold
}

# Function to calculate consistent-pixel statistics
fixed_sample <- function(selected_years, threshold) {
  
  # Identify pixels valid in every selected year
  common <- Reduce(
    "&",
    lapply(
      annual_values[as.character(selected_years)],
      valid_pixels,
      threshold = threshold
    )
  )
  
  output <- list()
  
  for (group in names(groups)) {
    
    eligible <- !is.na(forest) &
      forest == groups[group]
    
    sample <- eligible & common
    
    n <- sum(sample)
    
    for (yr in selected_years) {
      
      v <- annual_values[[as.character(yr)]]
      
      output[[length(output) + 1]] <- data.frame(
        
        year = yr,
        
        forest_group = group,
        
        minimum_clear_dates = threshold,
        
        eligible_pixels = sum(eligible),
        
        common_pixels = n,
        
        retained_percent =
          100 * n / sum(eligible),
        
        NDVI_mean = if (n > 0)
          mean(v[sample, "NDVI"])
        else NA_real_,
        
        NBR_mean = if (n > 0)
          mean(v[sample, "NBR"])
        else NA_real_,
        
        EVI_mean = if (n > 0)
          mean(v[sample, "EVI"])
        else NA_real_
        
      )
      
    }
    
  }
  
  do.call(rbind, output)
}

# Select years, excluding poor coverage in 2021
common_years <- years[years != 2021]

# Compare one-date and three-date requirements
common_stats <- rbind(
  
  fixed_sample(common_years, 1),
  
  fixed_sample(common_years, 3)
  
)

rownames(common_stats) <- NULL

# Display common sample sizes
common_counts <- unique(
  common_stats[, c(
    "forest_group",
    "minimum_clear_dates",
    "eligible_pixels",
    "common_pixels",
    "retained_percent"
  )]
)

cat("\nCONSISTENT PIXEL SAMPLE SIZES\n")

print(common_counts)

# Export results
write.csv(
  common_stats,
  file.path(
    project_dir,
    "Processed_Data",
    "Consistent_Pixel_Statistics.csv"
  ),
  row.names = FALSE
)

# =====================================================
# STAGE 3.4 - FINAL CONSISTENT PIXEL RECOVERY
# =====================================================

# Repeat consistent pixel analysis including 2021
common_with_2021 <- fixed_sample(years, 1)

# Combine sensitivity scenarios
fixed_results <- rbind(
  
  transform(
    common_stats,
    Scenario = "Excluding 2021"
  ),
  
  transform(
    common_with_2021,
    Scenario = "Including 2021"
  )
  
)

# Calculate recovery under each scenario
final_sensitivity <- list()

for (scenario in unique(fixed_results$Scenario)) {
  
  scenario_data <- subset(
    fixed_results,
    Scenario == scenario
  )
  
  for (k in unique(scenario_data$minimum_clear_dates)) {
    
    b <- subset(
      scenario_data,
      forest_group == "Burned" &
        minimum_clear_dates == k
    )
    
    r <- subset(
      scenario_data,
      forest_group == "Reference" &
        minimum_clear_dates == k
    )
    
    b <- b[order(b$year), ]
    r <- r[order(r$year), ]
    
    stopifnot(all(b$year == r$year))
    
    pre <- b$year %in% c(2014, 2015)
    
    for (idx in indices) {
      
      column <- paste0(idx, "_mean")
      
      # Calculate consistent-pixel baselines
      b_base <- mean(b[[column]][pre])
      r_base <- mean(r[[column]][pre])
      
      # Calculate recovery trajectories
      absolute <- b[[column]] - b_base
      
      adjusted <- absolute -
        (r[[column]] - r_base)
      
      # Summarise results
      final_sensitivity[[length(final_sensitivity) + 1]] <-
        data.frame(
          
          Scenario = scenario,
          
          Minimum_clear_dates = k,
          
          Index = idx,
          
          Burned_pixels = b$common_pixels[1],
          
          Reference_pixels = r$common_pixels[1],
          
          Absolute_recovery_year =
            first_recovery(b$year, absolute),
          
          Adjusted_recovery_year =
            first_recovery(b$year, adjusted),
          
          Adjusted_change_2018 =
            adjusted[b$year == 2018],
          
          Adjusted_change_2024 =
            adjusted[b$year == 2024]
          
        )
    }
  }
}

# Combine final results
fixed_recovery_summary <- do.call(
  rbind,
  final_sensitivity
)

rownames(fixed_recovery_summary) <- NULL

# Print final results
print(fixed_recovery_summary)

# Export statistics
write.csv(
  fixed_recovery_summary,
  file.path(
    project_dir,
    "Processed_Data",
    "Fixed_Pixel_Recovery_Summary.csv"
  ),
  row.names = FALSE
)

write.csv(
  fixed_results,
  file.path(
    project_dir,
    "Processed_Data",
    "Fixed_Pixel_Annual_Statistics.csv"
  ),
  row.names = FALSE
)