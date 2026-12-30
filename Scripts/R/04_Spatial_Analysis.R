# =====================================================
# GEOM184 - TAPAJOS FOREST FIRE RECOVERY
# Stage 4: Spatial analysis
# =====================================================

library(terra)

project_dir <- "C:/LocalData/Geom184_Tapajos"

landsat_dir <- file.path(
  project_dir,
  "Raw_Data",
  "Landsat"
)

# Exclude the low-coverage year of 2021
selected_years <- setdiff(2014:2024, 2021)

# Load forest groups
forest_raster <- rast(
  file.path(
    landsat_dir,
    "Tapajos_Forest_Groups.tif"
  )
)

# Load agricultural distance
distance_raster <- rast(
  file.path(
    landsat_dir,
    "Tapajos_Distance_to_Agriculture.tif"
  )
)

# Check alignment
stopifnot(
  compareGeom(forest_raster, distance_raster)
)

# Extract forest classes and distances
forest_class <- values(forest_raster, mat = FALSE)

distance_m <- values(distance_raster, mat = FALSE)

distance_m[
  !is.finite(distance_m) | distance_m < 0
] <- NA

# Identify eligible forest pixels
eligible <- forest_class %in% c(1, 2)

# Create storage for annual NBR values
nbr_values <- matrix(
  NA_real_,
  nrow = ncell(forest_raster),
  ncol = length(selected_years)
)

colnames(nbr_values) <- paste0(
  "NBR_", selected_years
)

# Maintain a consistent spatial sample
consistent <- eligible

# Load annual Landsat rasters
for (i in seq_along(selected_years)) {
  
  yr <- selected_years[i]
  
  img <- rast(
    file.path(
      landsat_dir,
      paste0("Tapajos_Landsat_", yr, ".tif")
    )
  )
  
  stopifnot(
    compareGeom(forest_raster, img[[1]])
  )
  
  # Extract vegetation indices and observation counts
  v <- values(img[[6:9]], mat = TRUE)
  
  v[v == -9999] <- NA
  
  # Retain pixels with valid indices and observations
  valid <- rowSums(is.finite(v)) == 4 &
    v[, 4] >= 1
  
  consistent <- consistent & valid
  
  # Band 7: NBR
  nbr_values[, i] <- v[, 2]
}

# Identify retained raster cells
cells <- which(consistent)

# Extract projected coordinates
coords <- xyFromCell(forest_raster, cells)

# Produce spatial dataset
spatial_pixels <- data.frame(
  cell = cells,
  easting = coords[, 1],
  northing = coords[, 2],
  forest_group = ifelse(
    forest_class[cells] == 1,
    "Burned",
    "Reference"
  ),
  distance_m = distance_m[cells],
  nbr_values[cells, , drop = FALSE]
)

# Calculate pre-fire baseline
spatial_pixels$NBR_baseline <- rowMeans(
  spatial_pixels[, c("NBR_2014", "NBR_2015")]
)

# Calculate initial dNBR
spatial_pixels$dNBR_2016 <-
  spatial_pixels$NBR_baseline -
  spatial_pixels$NBR_2016

# Calculate remaining NBR difference in 2024
spatial_pixels$NBR_change_2024 <-
  spatial_pixels$NBR_2024 -
  spatial_pixels$NBR_baseline

# Display verification results
cat("\nSPATIAL SAMPLE SIZES\n")
print(table(spatial_pixels$forest_group))

cat("\nDISTANCE TO AGRICULTURE\n")
print(summary(spatial_pixels$distance_m))

cat("\nINITIAL dNBR BY FOREST GROUP\n")
print(
  by(
    spatial_pixels$dNBR_2016,
    spatial_pixels$forest_group,
    summary
  )
)

cat("\nMISSING DISTANCE VALUES\n")
print(sum(is.na(spatial_pixels$distance_m)))

# Export spatial dataset
write.csv(
  spatial_pixels,
  file.path(
    project_dir,
    "Processed_Data",
    "Spatial_Pixel_Dataset.csv"
  ),
  row.names = FALSE
)

# =====================================================
# 4.2 RECOVERY BY RELATIVE BURN SEVERITY
# =====================================================

library(ggplot2)

# Extract burned forest pixels
burned_pixels <- subset(
  spatial_pixels,
  forest_group == "Burned"
)

# Extract reference forest pixels
reference_pixels <- subset(
  spatial_pixels,
  forest_group == "Reference"
)

# Calculate severity tercile boundaries
severity_breaks <- quantile(
  burned_pixels$dNBR_2016,
  probs = c(1/3, 2/3),
  na.rm = TRUE
)

cat("\nSEVERITY THRESHOLDS\n")
print(severity_breaks)

# Classify relative severity
burned_pixels$severity <- cut(
  burned_pixels$dNBR_2016,
  breaks = c(-Inf, severity_breaks, Inf),
  labels = c("Lower", "Moderate", "Higher"),
  include.lowest = TRUE
)

cat("\nPIXELS PER SEVERITY GROUP\n")
print(table(burned_pixels$severity))

# Storage for annual results
severity_results <- list()

# Calculate reference baseline
reference_baseline <- mean(
  reference_pixels$NBR_baseline
)

# Analyse each severity group
for (group in levels(burned_pixels$severity)) {
  
  pixels <- subset(
    burned_pixels,
    severity == group
  )
  
  baseline <- mean(pixels$NBR_baseline)
  
  for (yr in selected_years) {
    
    column <- paste0("NBR_", yr)
    
    nbr <- pixels[[column]]
    
    reference_mean <- mean(
      reference_pixels[[column]]
    )
    
    absolute_change <- mean(nbr) - baseline
    
    adjusted_change <- absolute_change -
      (reference_mean - reference_baseline)
    
    severity_results[[length(severity_results) + 1]] <-
      data.frame(
        year = yr,
        severity = group,
        pixels = nrow(pixels),
        baseline = baseline,
        mean_dNBR = mean(pixels$dNBR_2016),
        NBR_mean = mean(nbr),
        NBR_sd = sd(nbr),
        absolute_change = absolute_change,
        reference_adjusted_change = adjusted_change
      )
  }
}

severity_trajectory <- do.call(
  rbind,
  severity_results
)

severity_trajectory$severity <- factor(
  severity_trajectory$severity,
  levels = c("Lower", "Moderate", "Higher")
)

# Display selected years
print(
  subset(
    severity_trajectory,
    year %in% c(2016, 2018, 2019, 2024)
  )
)

# Export results
write.csv(
  severity_trajectory,
  file.path(
    project_dir,
    "Processed_Data",
    "Severity_Recovery_Trajectories.csv"
  ),
  row.names = FALSE
)

# =====================================================
# 4.3 RECOVERY SUMMARY
# =====================================================

first_return <- function(year, change) {
  
  recovered <- year[
    year > 2016 &
      is.finite(change) &
      change >= 0
  ]
  
  if (length(recovered) == 0) {
    return(NA_integer_)
  }
  
  min(recovered)
}

severity_summary <- do.call(
  rbind,
  lapply(
    levels(severity_trajectory$severity),
    function(group) {
      
      d <- subset(
        severity_trajectory,
        severity == group
      )
      
      data.frame(
        Severity = group,
        Pixels = d$pixels[1],
        Mean_dNBR = d$mean_dNBR[1],
        Initial_decline_percent =
          -100 * d$absolute_change[d$year == 2016] /
          d$baseline[1],
        Absolute_recovery_year = first_return(
          d$year,
          d$absolute_change
        ),
        Adjusted_recovery_year = first_return(
          d$year,
          d$reference_adjusted_change
        ),
        NBR_2024 = d$NBR_mean[d$year == 2024],
        Adjusted_change_2024 =
          d$reference_adjusted_change[d$year == 2024]
      )
    }
  )
)

cat("\nSEVERITY RECOVERY SUMMARY\n")

print(severity_summary)

write.csv(
  severity_summary,
  file.path(
    project_dir,
    "Processed_Data",
    "Severity_Recovery_Summary.csv"
  ),
  row.names = FALSE
)

# =====================================================
# 4.4 AGRICULTURAL PROXIMITY ANALYSIS
# =====================================================

# Distance in kilometres
spatial_pixels$distance_km <-
  spatial_pixels$distance_m / 1000

# Define agricultural distance bands
spatial_pixels$distance_band <- cut(
  spatial_pixels$distance_km,
  breaks = c(0, 1, 2, 3, 4, 5, Inf),
  labels = c(
    "0-<1 km",
    "1-<2 km",
    "2-<3 km",
    "3-<4 km",
    "4-<5 km",
    "5+ km"
  ),
  right = FALSE,
  include.lowest = TRUE
)

# Examine sample distribution
cat("\nPIXELS PER DISTANCE BAND\n")

print(
  table(
    spatial_pixels$distance_band,
    spatial_pixels$forest_group
  )
)

# Calculate statistics by forest group and distance
distance_summary <- aggregate(
  cbind(
    NBR_baseline,
    dNBR_2016,
    NBR_2016,
    NBR_2018,
    NBR_2019,
    NBR_2024,
    NBR_change_2024
  ) ~ forest_group + distance_band,
  data = spatial_pixels,
  FUN = mean
)

# Calculate sample sizes
distance_counts <- aggregate(
  cell ~ forest_group + distance_band,
  data = spatial_pixels,
  FUN = length
)

names(distance_counts)[3] <- "pixels"

# Combine statistics and sample sizes
distance_summary <- merge(
  distance_summary,
  distance_counts,
  by = c("forest_group", "distance_band")
)

# Calculate percentage NBR decline
distance_summary$Initial_decline_percent <-
  100 * distance_summary$dNBR_2016 /
  distance_summary$NBR_baseline

# Sort results
distance_summary <- distance_summary[
  order(
    distance_summary$forest_group,
    distance_summary$distance_band
  ),
]

# Display results
cat("\nAGRICULTURAL DISTANCE SUMMARY\n")

print(distance_summary, digits = 4)

# Export results
write.csv(
  distance_summary,
  file.path(
    project_dir,
    "Processed_Data",
    "Agricultural_Distance_Recovery.csv"
  ),
  row.names = FALSE
)

# =====================================================
# 4.5 SPATIAL BLOCK ANALYSIS
# =====================================================

# Retain burned forest pixels
block_pixels <- subset(
  spatial_pixels,
  forest_group == "Burned"
)

# Function to create spatial blocks
create_blocks <- function(data, block_size) {
  
  data$block_id <- paste(
    floor(data$easting / block_size),
    floor(data$northing / block_size),
    sep = "_"
  )
  
  # Calculate block means
  blocks <- aggregate(
    cbind(
      easting,
      northing,
      distance_km,
      NBR_baseline,
      dNBR_2016,
      NBR_2024,
      NBR_change_2024
    ) ~ block_id,
    data = data,
    FUN = mean
  )
  
  # Count pixels within each block
  counts <- aggregate(
    cell ~ block_id,
    data = data,
    FUN = length
  )
  
  names(counts)[2] <- "pixels"
  
  blocks <- merge(
    blocks,
    counts,
    by = "block_id"
  )
  
  # Remove very sparsely represented blocks
  blocks <- subset(blocks, pixels >= 10)
  
  blocks$block_size <- block_size
  
  return(blocks)
}

# Create primary and sensitivity block datasets
blocks_500 <- create_blocks(block_pixels, 500)

blocks_300 <- create_blocks(block_pixels, 300)

# Check sample sizes
cat("\nSPATIAL BLOCK SAMPLE SIZES\n")

print(
  data.frame(
    Block_size_m = c(500, 300),
    Blocks = c(
      nrow(blocks_500),
      nrow(blocks_300)
    ),
    Retained_pixels = c(
      sum(blocks_500$pixels),
      sum(blocks_300$pixels)
    )
  )
)

# =====================================================
# REGRESSION MODELS
# =====================================================

analyse_blocks <- function(blocks) {
  
  # Model 1: Distance and initial severity
  model1 <- lm(
    dNBR_2016 ~ distance_km + NBR_baseline,
    data = blocks
  )
  
  # Model 2: Distance and final NBR
  model2 <- lm(
    NBR_2024 ~ distance_km,
    data = blocks
  )
  
  # Model 3: Final NBR accounting for baseline
  # and initial burn severity
  model3 <- lm(
    NBR_2024 ~ distance_km +
      NBR_baseline + dNBR_2016,
    data = blocks
  )
  
  models <- list(model1, model2, model3)
  
  data.frame(
    Block_size_m = blocks$block_size[1],
    
    Blocks = nrow(blocks),
    
    Model = c(
      "Initial severity adjusted",
      "Final NBR unadjusted",
      "Final NBR adjusted"
    ),
    
    Distance_coefficient = sapply(
      models,
      function(m) {
        unname(coef(m)["distance_km"])
      }
    ),
    
    R_squared = sapply(
      models,
      function(m) {
        summary(m)$r.squared
      }
    ),
    
    Adjusted_R_squared = sapply(
      models,
      function(m) {
        summary(m)$adj.r.squared
      }
    )
  )
}

# Run analyses at both spatial scales
block_results <- rbind(
  analyse_blocks(blocks_500),
  analyse_blocks(blocks_300)
)

cat("\nSPATIAL BLOCK REGRESSION RESULTS\n")

print(block_results, digits = 5)

# Export results
write.csv(
  block_results,
  file.path(
    project_dir,
    "Processed_Data",
    "Spatial_Block_Regression.csv"
  ),
  row.names = FALSE
)

write.csv(
  rbind(blocks_500, blocks_300),
  file.path(
    project_dir,
    "Processed_Data",
    "Spatial_Block_Statistics.csv"
  ),
  row.names = FALSE
)

# =====================================================
# 4.6 FIGURE 7 - SEVERITY AND AGRICULTURAL PROXIMITY
# =====================================================

library(ggplot2)
library(patchwork)

figure_dir <- file.path(project_dir, "Figures")

# Consistent forest group colours
forest_colours <- c(
  Burned = "#B54811",
  Reference = "#007F7B"
)

severity_colours <- c(
  Lower = "#287D8E",
  Moderate = "#BB850D",
  Higher = "#AD392C"
)

# Figure theme
spatial_theme <- theme_bw(base_size = 11) +
  theme(
    panel.grid.minor = element_blank(),
    plot.title = element_text(face = "bold"),
    legend.position = "bottom",
    axis.title = element_text(face = "bold")
  )

# Avoid connecting observations across 2021
severity_trajectory$period <- ifelse(
  severity_trajectory$year < 2021,
  "2014-2020",
  "2022-2024"
)

# =====================================================
# PANEL A - RECOVERY BY SEVERITY
# =====================================================

p7a <- ggplot(
  severity_trajectory,
  aes(
    x = year,
    y = reference_adjusted_change,
    colour = severity,
    shape = severity
  )
) +
  annotate(
    "rect",
    xmin = 2020.5,
    xmax = 2021.5,
    ymin = -Inf,
    ymax = Inf,
    fill = "grey70",
    alpha = 0.2
  ) +
  geom_hline(
    yintercept = 0,
    colour = "grey30"
  ) +
  geom_vline(
    xintercept = 2016,
    linetype = "dotted"
  ) +
  geom_line(
    aes(group = interaction(severity, period)),
    linewidth = 0.85
  ) +
  geom_point(size = 2.5) +
  scale_colour_manual(
    values = severity_colours
  ) +
  scale_shape_manual(
    values = c(16, 17, 15)
  ) +
  scale_x_continuous(
    breaks = 2014:2024
  ) +
  labs(
    title = "(a) Recovery by relative burn severity",
    x = "Year",
    y = "Reference-adjusted NBR change",
    colour = "Severity",
    shape = "Severity"
  ) +
  spatial_theme

# =====================================================
# PREPARE DISTANCE DATA
# =====================================================

distance_summary$distance_band <- factor(
  distance_summary$distance_band,
  levels = c(
    "0-<1 km",
    "1-<2 km",
    "2-<3 km",
    "3-<4 km",
    "4-<5 km",
    "5+ km"
  )
)

distance_labels <- c(
  "0-<1",
  "1-<2",
  "2-<3",
  "3-<4",
  "4-<5",
  "5+"
)

# =====================================================
# PANEL B - INITIAL SPECTRAL DISTURBANCE
# =====================================================

p7b <- ggplot(
  distance_summary,
  aes(
    x = distance_band,
    y = dNBR_2016,
    fill = forest_group
  )
) +
  geom_col(
    position = position_dodge(width = 0.8),
    width = 0.7
  ) +
  scale_fill_manual(
    values = forest_colours
  ) +
  scale_x_discrete(
    labels = distance_labels
  ) +
  labs(
    title = "(b) Initial spectral disturbance",
    x = "Distance to agriculture (km)",
    y = "Mean dNBR (2016)",
    fill = "Forest group"
  ) +
  spatial_theme

# =====================================================
# PANEL C - LONG-TERM NBR CHANGE
# =====================================================

p7c <- ggplot(
  distance_summary,
  aes(
    x = distance_band,
    y = NBR_change_2024,
    fill = forest_group
  )
) +
  geom_hline(
    yintercept = 0,
    colour = "grey30"
  ) +
  geom_col(
    position = position_dodge(width = 0.8),
    width = 0.7
  ) +
  scale_fill_manual(
    values = forest_colours
  ) +
  scale_x_discrete(
    labels = distance_labels
  ) +
  labs(
    title = "(c) Long-term NBR change",
    x = "Distance to agriculture (km)",
    y = "2024 NBR minus pre-fire baseline",
    fill = "Forest group"
  ) +
  spatial_theme

# =====================================================
# COMBINE FIGURE
# =====================================================

figure7 <- (
  p7a / (p7b | p7c)
) +
  plot_layout(
    heights = c(1.1, 1),
    guides = "collect"
  ) +
  plot_annotation(
    caption = paste(
      "Baseline: 2014-2015 mean.",
      "Severity groups derived from burned forest dNBR terciles.",
      "\n2021 excluded due to insufficient observation coverage."
    ),
    theme = theme(
      plot.caption = element_text(size = 9)
    )
  )

figure7 <- figure7 &
  theme(
    legend.position = "bottom",
    legend.box = "vertical"
  )

print(figure7)

# =====================================================
# EXPORT FIGURE 7
# =====================================================

ggsave(
  file.path(
    figure_dir,
    "Figure_7_Spatial_Recovery.png"
  ),
  plot = figure7,
  width = 11,
  height = 8,
  dpi = 300,
  bg = "white"
)

ggsave(
  file.path(
    figure_dir,
    "Figure_7_Spatial_Recovery.pdf"
  ),
  plot = figure7,
  width = 11,
  height = 8,
  bg = "white"
)