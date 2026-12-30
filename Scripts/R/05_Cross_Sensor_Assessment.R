# =====================================================
# GEOM184 - TAPAJOS FOREST FIRE RECOVERY
# Stage 5: Cross-sensor assessment
# =====================================================

library(ggplot2)
library(patchwork)

project_dir <- "C:/LocalData/Geom184_Tapajos"

sentinel_dir <- file.path(
  project_dir,
  "Raw_Data",
  "Sentinel2"
)

# Import cross-sensor comparison
sentinel_comparison <- read.csv(
  file.path(
    sentinel_dir,
    "Tapajos_Sentinel_Landsat_Comparison.csv"
  ),
  na.strings = c("", "NA", "null")
)

# Inspect available data
cat("\nAVAILABLE VARIABLES\n")
print(names(sentinel_comparison))

cat("\nAVAILABLE RECORDS\n")
print(sentinel_comparison)

cat("\nYEAR AND FOREST GROUP\n")
print(
  table(
    sentinel_comparison$year,
    sentinel_comparison$forest_group
  )
)

# Retain the two valid comparison years
comparison <- subset(
  sentinel_comparison,
  year %in% c(2019, 2024)
)

# Verify comparison records
stopifnot(
  nrow(comparison) == 4,
  !anyDuplicated(
    comparison[, c("year", "forest_group")]
  )
)

# Check spatial coverage
cat("\nSENTINEL-2 COVERAGE\n")

print(
  comparison[, c(
    "year",
    "forest_group",
    "S2_coverage_percent",
    "S2_three_percent",
    "common_coverage_percent"
  )]
)

# =====================================================
# 5.2 CROSS-SENSOR FOREST CONTRASTS
# =====================================================

indices <- c("NDVI", "NBR", "EVI")

comparison_years <- c(2019, 2024)

contrast_results <- list()

for (yr in comparison_years) {
  
  b <- subset(
    comparison,
    year == yr & forest_group == "Burned"
  )
  
  r <- subset(
    comparison,
    year == yr & forest_group == "Reference"
  )
  
  stopifnot(nrow(b) == 1, nrow(r) == 1)
  
  for (idx in indices) {
    
    landsat_column <- paste0("L8_", idx)
    sentinel_column <- paste0("S2_", idx)
    
    landsat_contrast <-
      b[[landsat_column]] - r[[landsat_column]]
    
    sentinel_contrast <-
      b[[sentinel_column]] - r[[sentinel_column]]
    
    contrast_results[[length(contrast_results) + 1]] <-
      data.frame(
        Year = yr,
        Index = idx,
        Landsat_contrast = landsat_contrast,
        Sentinel_contrast = sentinel_contrast,
        Contrast_difference =
          sentinel_contrast - landsat_contrast,
        Direction_agreement =
          sign(landsat_contrast) ==
          sign(sentinel_contrast)
      )
  }
}

sensor_contrasts <- do.call(
  rbind,
  contrast_results
)

cat("\nCROSS-SENSOR FOREST CONTRASTS\n")

print(sensor_contrasts, digits = 5)

# Export results
write.csv(
  sensor_contrasts,
  file.path(
    project_dir,
    "Processed_Data",
    "Cross_Sensor_Forest_Contrasts.csv"
  ),
  row.names = FALSE
)

# =====================================================
# 5.3 CROSS-SENSOR DIFFERENCES
# =====================================================

agreement_results <- list()

for (i in seq_len(nrow(comparison))) {
  
  for (idx in indices) {
    
    landsat_value <-
      comparison[[paste0("L8_", idx)]][i]
    
    sentinel_value <-
      comparison[[paste0("S2_", idx)]][i]
    
    mae <-
      comparison[[paste0(idx, "_MAE")]][i]
    
    agreement_results[[length(agreement_results) + 1]] <-
      data.frame(
        Year = comparison$year[i],
        Forest_group = comparison$forest_group[i],
        Index = idx,
        Landsat = landsat_value,
        Sentinel = sentinel_value,
        Signed_difference =
          sentinel_value - landsat_value,
        Mean_absolute_error = mae
      )
  }
}

sensor_agreement <- do.call(
  rbind,
  agreement_results
)

cat("\nABSOLUTE SENSOR DIFFERENCES\n")

print(sensor_agreement, digits = 5)

write.csv(
  sensor_agreement,
  file.path(
    project_dir,
    "Processed_Data",
    "Cross_Sensor_Agreement.csv"
  ),
  row.names = FALSE
)

# =====================================================
# 5.4 FIGURE 6 - CROSS-SENSOR COMPARISON
# =====================================================

figure_dir <- file.path(project_dir, "Figures")

# Prepare contrast data in long format
contrast_long <- rbind(
  data.frame(
    Year = sensor_contrasts$Year,
    Index = sensor_contrasts$Index,
    Sensor = "Landsat 8",
    Contrast = sensor_contrasts$Landsat_contrast
  ),
  data.frame(
    Year = sensor_contrasts$Year,
    Index = sensor_contrasts$Index,
    Sensor = "Sentinel-2",
    Contrast = sensor_contrasts$Sentinel_contrast
  )
)

# Set plotting order
contrast_long$Index <- factor(
  contrast_long$Index,
  levels = c("NDVI", "NBR", "EVI")
)

contrast_long$Sensor <- factor(
  contrast_long$Sensor,
  levels = c("Landsat 8", "Sentinel-2")
)

sensor_agreement$Index <- factor(
  sensor_agreement$Index,
  levels = c("NDVI", "NBR", "EVI")
)

sensor_agreement$Year <- factor(
  sensor_agreement$Year
)

# Colours
sensor_colours <- c(
  "Landsat 8" = "#398A61",
  "Sentinel-2" = "#356B9C"
)

forest_colours <- c(
  Burned = "#B54811",
  Reference = "#007F7B"
)

# =====================================================
# FIGURE THEME
# =====================================================

sensor_theme <- theme_bw(base_size = 11) +
  theme(
    panel.grid.minor = element_blank(),
    plot.title = element_text(face = "bold"),
    axis.title = element_text(face = "bold"),
    legend.position = "bottom",
    strip.background = element_blank(),
    strip.text = element_text(
      face = "bold",
      hjust = 0,
      size = 12
    )
  )

# =====================================================
# PANELS A AND B - FOREST CONTRASTS
# =====================================================

p6ab <- ggplot(
  contrast_long,
  aes(
    x = Index,
    y = Contrast,
    fill = Sensor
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
  facet_wrap(
    ~ Year,
    nrow = 1,
    labeller = as_labeller(
      c(
        "2019" = "(a) 2019",
        "2024" = "(b) 2024"
      )
    )
  ) +
  scale_fill_manual(
    values = sensor_colours
  ) +
  labs(
    x = NULL,
    y = "Burned minus reference",
    fill = "Sensor"
  ) +
  sensor_theme

# =====================================================
# PANEL C - SIGNED SENSOR DIFFERENCES
# =====================================================

p6c <- ggplot(
  sensor_agreement,
  aes(
    x = Index,
    y = Signed_difference,
    colour = Forest_group,
    shape = Year,
    group = interaction(Forest_group, Year)
  )
) +
  geom_hline(
    yintercept = 0,
    colour = "grey30"
  ) +
  geom_point(
    position = position_dodge(width = 0.65),
    size = 3
  ) +
  scale_colour_manual(
    values = forest_colours
  ) +
  scale_shape_manual(
    values = c(16, 17)
  ) +
  labs(
    title = "(c) Signed sensor difference",
    x = NULL,
    y = "Sentinel-2 minus Landsat 8",
    colour = "Forest group",
    shape = "Year"
  ) +
  sensor_theme

# =====================================================
# PANEL D - MEAN ABSOLUTE DIFFERENCE
# =====================================================

p6d <- ggplot(
  sensor_agreement,
  aes(
    x = Index,
    y = Mean_absolute_error,
    colour = Forest_group,
    shape = Year,
    group = interaction(Forest_group, Year)
  )
) +
  geom_point(
    position = position_dodge(width = 0.65),
    size = 3
  ) +
  expand_limits(y = 0) +
  scale_colour_manual(
    values = forest_colours
  ) +
  scale_shape_manual(
    values = c(16, 17)
  ) +
  labs(
    title = "(d) Mean absolute difference",
    x = NULL,
    y = "Mean absolute difference",
    colour = "Forest group",
    shape = "Year"
  ) +
  sensor_theme

# =====================================================
# COMBINE FIGURE
# =====================================================

figure6 <- (
  p6ab / (p6c | p6d)
) +
  plot_layout(
    guides = "collect"
  ) +
  plot_annotation(
    caption = paste(
      "Landsat 8 and Sentinel-2 seasonal composites;",
      "comparison at 30 m resolution.",
      "\nBoth comparison years achieved 100% common",
      "spatial coverage across the eligible forest groups."
    ),
    theme = theme(
      plot.caption = element_text(size = 9)
    )
  )

figure6 <- figure6 &
  theme(
    legend.position = "bottom",
    legend.box = "vertical"
  )

print(figure6)

# =====================================================
# EXPORT FIGURE
# =====================================================

ggsave(
  file.path(
    figure_dir,
    "Figure_6_Cross_Sensor_Comparison.png"
  ),
  plot = figure6,
  width = 11,
  height = 8,
  dpi = 300,
  bg = "white"
)

ggsave(
  file.path(
    figure_dir,
    "Figure_6_Cross_Sensor_Comparison.pdf"
  ),
  plot = figure6,
  width = 11,
  height = 8,
  bg = "white"
)