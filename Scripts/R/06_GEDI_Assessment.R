# =====================================================
# GEOM184 - TAPAJOS FOREST FIRE RECOVERY
# Stage 5: GEDI biomass assessment
# =====================================================

library(ggplot2)
library(terra)
library(patchwork)

project_dir <- "C:/LocalData/Geom184_Tapajos"

gedi_dir <- file.path(
  project_dir,
  "Raw_Data",
  "GEDI"
)

# Import GEDI sampling locations
gedi <- read.csv(
  file.path(
    gedi_dir,
    "Tapajos_GEDI_Sampling_Locations.csv"
  )
)

# Import GEE biomass statistics
gedi_gee <- read.csv(
  file.path(
    gedi_dir,
    "Tapajos_GEDI_Biomass_2019_2024.csv"
  )
)

# Inspect dataset
cat("\nGEDI VARIABLES\n")
print(names(gedi))

cat("\nTOTAL SAMPLING LOCATIONS\n")
print(nrow(gedi))

cat("\nLOCATIONS BY YEAR AND FOREST GROUP\n")
print(
  table(
    gedi$year,
    gedi$forest_group
  )
)

cat("\nMISSING VALUES\n")
print(colSums(is.na(gedi)))

cat("\nGEE BIOMASS STATISTICS\n")
print(gedi_gee)

cat("\nAGBD DISTRIBUTION\n")
print(summary(gedi$AGBD))

cat("\nDISTANCE TO AGRICULTURE\n")
print(summary(gedi$distance_m))

# =====================================================
# GEDI BIOMASS AND SAMPLING STATISTICS
# =====================================================

gedi_results <- list()

for (yr in c(2019, 2024)) {
  
  for (group in c("Burned", "Reference")) {
    
    d <- subset(
      gedi,
      year == yr & forest_group == group
    )
    
    gedi_results[[length(gedi_results) + 1]] <-
      data.frame(
        Year = yr,
        Forest_group = group,
        Sampled_locations = nrow(d),
        Observations = sum(d$observation_count),
        Mean_AGBD = mean(d$AGBD),
        Median_AGBD = median(d$AGBD),
        SD_AGBD = sd(d$AGBD),
        Mean_prediction_SE = mean(d$AGBD_SE),
        Mean_distance_m = mean(d$distance_m),
        Median_distance_m = median(d$distance_m),
        Minimum_distance_m = min(d$distance_m),
        Maximum_distance_m = max(d$distance_m)
      )
  }
}

gedi_summary <- do.call(
  rbind,
  gedi_results
)

cat("\nBIOMASS SUMMARY\n")

print(
  gedi_summary[, c(
    "Year",
    "Forest_group",
    "Sampled_locations",
    "Observations",
    "Mean_AGBD",
    "Median_AGBD",
    "SD_AGBD",
    "Mean_prediction_SE"
  )],
  digits = 5
)

cat("\nSPATIAL SAMPLING SUMMARY\n")

print(
  gedi_summary[, c(
    "Year",
    "Forest_group",
    "Sampled_locations",
    "Mean_distance_m",
    "Median_distance_m",
    "Minimum_distance_m",
    "Maximum_distance_m"
  )],
  digits = 5
)

# Export results
write.csv(
  gedi_summary,
  file.path(
    project_dir,
    "Processed_Data",
    "GEDI_Biomass_Sampling_Summary.csv"
  ),
  row.names = FALSE
)

# =====================================================
# GEDI SAMPLING DISTANCE OVERLAP
# =====================================================

overlap_results <- list()

for (group in c("Burned", "Reference")) {
  
  d19 <- subset(
    gedi,
    year == 2019 & forest_group == group
  )
  
  d24 <- subset(
    gedi,
    year == 2024 & forest_group == group
  )
  
  # Shared distance range
  lower <- max(
    min(d19$distance_m),
    min(d24$distance_m)
  )
  
  upper <- min(
    max(d19$distance_m),
    max(d24$distance_m)
  )
  
  # Locations within the shared distance range
  n19 <- sum(
    d19$distance_m >= lower &
      d19$distance_m <= upper
  )
  
  n24 <- sum(
    d24$distance_m >= lower &
      d24$distance_m <= upper
  )
  
  overlap_results[[length(overlap_results) + 1]] <-
    data.frame(
      Forest_group = group,
      Shared_min_m = lower,
      Shared_max_m = upper,
      Locations_2019 = n19,
      Locations_2024 = n24,
      Percent_2019 = 100 * n19 / nrow(d19),
      Percent_2024 = 100 * n24 / nrow(d24)
    )
}

gedi_overlap <- do.call(
  rbind,
  overlap_results
)

cat("\nGEDI COMPARABLE DISTANCE RANGE\n")
print(gedi_overlap)

write.csv(
  gedi_overlap,
  file.path(
    project_dir,
    "Processed_Data",
    "GEDI_Sampling_Overlap.csv"
  ),
  row.names = FALSE
)

# =====================================================
# GEDI SAMPLING DISTANCE OVERLAP
# =====================================================

overlap_results <- list()

for (group in c("Burned", "Reference")) {
  
  d19 <- subset(
    gedi,
    year == 2019 & forest_group == group
  )
  
  d24 <- subset(
    gedi,
    year == 2024 & forest_group == group
  )
  
  # Shared distance range
  lower <- max(
    min(d19$distance_m),
    min(d24$distance_m)
  )
  
  upper <- min(
    max(d19$distance_m),
    max(d24$distance_m)
  )
  
  # Locations within the shared distance range
  n19 <- sum(
    d19$distance_m >= lower &
      d19$distance_m <= upper
  )
  
  n24 <- sum(
    d24$distance_m >= lower &
      d24$distance_m <= upper
  )
  
  overlap_results[[length(overlap_results) + 1]] <-
    data.frame(
      Forest_group = group,
      Shared_min_m = lower,
      Shared_max_m = upper,
      Locations_2019 = n19,
      Locations_2024 = n24,
      Percent_2019 = 100 * n19 / nrow(d19),
      Percent_2024 = 100 * n24 / nrow(d24)
    )
}

gedi_overlap <- do.call(
  rbind,
  overlap_results
)

cat("\nGEDI COMPARABLE DISTANCE RANGE\n")
print(gedi_overlap)

write.csv(
  gedi_overlap,
  file.path(
    project_dir,
    "Processed_Data",
    "GEDI_Sampling_Overlap.csv"
  ),
  row.names = FALSE
)

# =====================================================
# 5.6 FIGURE 8 - GEDI BIOMASS AND SAMPLING
# =====================================================

figure_dir <- file.path(project_dir, "Figures")

landsat_dir <- file.path(
  project_dir,
  "Raw_Data",
  "Landsat"
)

# Import eligible forest groups
forest_mask <- rast(
  file.path(
    landsat_dir,
    "Tapajos_Forest_Groups.tif"
  )
)

# Convert sampling coordinates to spatial points
gedi_points <- vect(
  gedi,
  geom = c("longitude", "latitude"),
  crs = "EPSG:4326"
)

# Project to the Landsat coordinate system
gedi_utm <- project(
  gedi_points,
  crs(forest_mask)
)

# Extract projected coordinates
gedi_coords <- crds(gedi_utm)

gedi_map <- data.frame(
  gedi,
  easting = gedi_coords[, 1],
  northing = gedi_coords[, 2]
)

# Prepare forest mask for plotting
mask_df <- as.data.frame(
  forest_mask,
  xy = TRUE,
  na.rm = TRUE
)

names(mask_df)[3] <- "forest_class"

mask_df <- subset(
  mask_df,
  forest_class %in% c(1, 2)
)

# Map extent
x_min <- xmin(forest_mask)
x_max <- xmax(forest_mask)
y_min <- ymin(forest_mask)
y_max <- ymax(forest_mask)

# Prepare variables
gedi$distance_km <- gedi$distance_m / 1000

gedi$Year <- factor(gedi$year)

forest_colours <- c(
  Burned = "#B54811",
  Reference = "#007F7B"
)

gedi_theme <- theme_bw(base_size = 11) +
  theme(
    panel.grid.minor = element_blank(),
    plot.title = element_text(face = "bold"),
    axis.title = element_text(face = "bold"),
    legend.position = "bottom"
  )

# =====================================================
# PANEL A - BIOMASS DISTRIBUTION
# =====================================================

p8a <- ggplot(
  gedi,
  aes(
    x = Year,
    y = AGBD,
    fill = forest_group
  )
) +
  geom_boxplot(
    width = 0.6,
    position = position_dodge(width = 0.75),
    outlier.size = 1.2
  ) +
  scale_fill_manual(
    values = forest_colours
  ) +
  labs(
    title = "(a) Above-ground biomass density",
    x = "Year",
    y = expression("AGBD (Mg " * ha^{-1} * ")"),
    fill = "Forest group"
  ) +
  gedi_theme

# =====================================================
# PANEL B - AGRICULTURAL DISTANCE DISTRIBUTION
# =====================================================

p8b <- ggplot(
  gedi,
  aes(
    x = Year,
    y = distance_km,
    fill = forest_group
  )
) +
  geom_boxplot(
    width = 0.6,
    position = position_dodge(width = 0.75),
    outlier.size = 1.2
  ) +
  scale_fill_manual(
    values = forest_colours
  ) +
  labs(
    title = "(b) Sampling distance to agriculture",
    x = "Year",
    y = "Distance to agriculture (km)",
    fill = "Forest group"
  ) +
  gedi_theme

# =====================================================
# GEDI SAMPLING MAP FUNCTION
# =====================================================

create_gedi_map <- function(yr, title_text) {
  
  points <- subset(
    gedi_map,
    year == yr
  )
  
  sample_text <- paste0(
    "Burned: ",
    sum(points$forest_group == "Burned"),
    " | Reference: ",
    sum(points$forest_group == "Reference")
  )
  
  ggplot() +
    
    # Eligible forest background
    geom_tile(
      data = mask_df,
      aes(x = x, y = y),
      width = 30,
      height = 30,
      fill = "grey85"
    ) +
    
    # GEDI sampling locations
    geom_point(
      data = points,
      aes(
        x = easting,
        y = northing,
        colour = forest_group
      ),
      size = 1.3,
      alpha = 0.9
    ) +
    
    scale_colour_manual(
      values = forest_colours
    ) +
    
    # One-kilometre scale bar
    annotate(
      "segment",
      x = x_min + 200,
      xend = x_min + 1200,
      y = y_min - 200,
      yend = y_min - 200,
      linewidth = 1.2
    ) +
    
    annotate(
      "text",
      x = x_min + 700,
      y = y_min + 30,
      label = "1 km",
      size = 3
    ) +
    
    # Grid north arrow
    annotate(
      "segment",
      x = x_max + 200,
      xend = x_max + 200,
      y = y_max - 650,
      yend = y_max - 100,
      arrow = grid::arrow(
        length = grid::unit(2.5, "mm"),
        type = "closed"
      ),
      linewidth = 0.8
    ) +
    
    annotate(
      "text",
      x = x_max + 200,
      y = y_max + 120,
      label = "N",
      fontface = "bold",
      size = 3.5
    ) +
    
    # Coordinate grids in kilometres
    scale_x_continuous(
      breaks = seq(
        724000, 730000, by = 2000
      ),
      labels = function(x) x / 1000
    ) +
    
    scale_y_continuous(
      breaks = seq(
        9669000, 9677000, by = 2000
      ),
      labels = function(x) x / 1000
    ) +
    
    coord_fixed(
      xlim = c(x_min - 400, x_max + 500),
      ylim = c(y_min - 400, y_max + 400),
      expand = FALSE
    ) +
    
    labs(
      title = title_text,
      subtitle = sample_text,
      x = "Easting (km)",
      y = "Northing (km)"
    ) +
    
    gedi_theme +
    
    theme(
      legend.position = "none",
      plot.subtitle = element_text(size = 10),
      panel.ontop = TRUE,
      panel.background = element_blank()
    )
}

# Create both sampling maps
p8c <- create_gedi_map(
  2019,
  "(c) GEDI sampling, 2019"
)

p8d <- create_gedi_map(
  2024,
  "(d) GEDI sampling, 2024"
)
p8c <- p8c + guides(colour = "none")
p8d <- p8d + guides(colour = "none")
# =====================================================
# COMBINE FIGURE 8
# =====================================================

figure8 <- (
  (p8a | p8b) /
    (p8c | p8d)
) +
  plot_layout(
    heights = c(1, 1.6),
    guides = "collect"
  ) +
  plot_annotation(
    caption = paste(
      "Sources: NASA GEDI L4A and MapBiomas-derived",
      "eligible forest masks, processed in GEE and R.",
      "\nGrey indicates eligible forest;",
      "coloured points indicate GEDI sampling locations.",
      "\nWGS 84 / UTM zone 21S (EPSG:32721);",
      "north arrows indicate grid north."
    ),
    theme = theme(
      plot.caption = element_text(size = 9)
    )
  )

figure8 <- figure8 &
  theme(
    legend.position = "bottom"
  )

print(figure8)

# Export PNG
ggsave(
  file.path(
    figure_dir,
    "Figure_8_GEDI_Assessment.png"
  ),
  plot = figure8,
  width = 11,
  height = 10,
  dpi = 300,
  bg = "white"
)

# Export PDF
ggsave(
  filename = file.path(
    figure_dir,
    "Figure_8_GEDI_Final.png"
  ),
  plot = figure8,
  width = 11,
  height = 10,
  units = "in",
  dpi = 300,
  bg = "white"
)