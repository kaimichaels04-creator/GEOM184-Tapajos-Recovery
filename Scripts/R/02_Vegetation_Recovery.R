# =====================================================
# GEOM184 - TAPAJOS FOREST FIRE RECOVERY
# Stage 2: Vegetation recovery analysis
# =====================================================

# Project directory
project_dir <- "C:/LocalData/Geom184_Tapajos"

# Import annual statistics
annual <- read.csv(file.path(
  project_dir,
  "Statistics",
  "Tapajos_Landsat_Annual_Statistics.csv"
))

# Separate forest groups
burned <- subset(
  annual, forest_group == "Burned"
)

reference <- subset(
  annual, forest_group == "Reference"
)

# Order chronologically
burned <- burned[order(burned$year), ]

reference <- reference[order(reference$year), ]

years <- 2014:2024

# Verify matching years
stopifnot(
  all(burned$year == years),
  all(reference$year == years)
)

# Vegetation indices
indices <- c("NBR", "NDVI", "EVI")

# Pre-fire period
baseline_years <- years %in% c(2014, 2015)

# Calculate recovery for each index
results <- list()

for (index in indices) {
  
  column <- paste0(index, "_mean")
  
  b <- burned[[column]]
  r <- reference[[column]]
  
  # Pre-fire averages
  burned_baseline <- mean(b[baseline_years])
  reference_baseline <- mean(r[baseline_years])
  
  # Absolute change from pre-fire baseline
  burned_change <- b - burned_baseline
  
  reference_change <- r - reference_baseline
  
  # Reference-adjusted recovery
  adjusted <- burned_change - reference_change
  
  # Store results
  results[[index]] <- data.frame(
    
    year = years,
    index = index,
    
    burned = b,
    reference = r,
    
    burned_baseline = burned_baseline,
    reference_baseline = reference_baseline,
    
    burned_change = burned_change,
    reference_change = reference_change,
    
    reference_adjusted_change = adjusted
    
  )
}

# Combine results into one table
recovery <- do.call(rbind, results)

rownames(recovery) <- NULL

# Display results
print(recovery)

# Export results
write.csv(
  recovery,
  file.path(
    project_dir,
    "Processed_Data",
    "Recovery_Statistics.csv"
  ),
  row.names = FALSE
)


# =====================================================
# FIGURE 4 - VEGETATION RECOVERY
# =====================================================

library(ggplot2)
library(patchwork)

# Output directory
figure_dir <- file.path(project_dir, "Figures")

# Consistent forest group colours
group_colours <- c(
  "Burned" = "#B4440E",
  "Reference" = "#00736E"
)

# Identify low coverage years
low_years <- data.frame(
  year = years[
    pmin(
      burned$coverage_1_percent,
      reference$coverage_1_percent
    ) < 80
  ]
)

# Common graph theme
report_theme <- theme_bw(base_size = 11) +
  
  theme(
    panel.grid.minor = element_blank(),
    panel.grid.major = element_line(
      colour = "grey90"
    ),
    plot.title = element_text(face = "bold"),
    axis.text.x = element_text(
      angle = 45,
      hjust = 1
    ),
    legend.position = "bottom"
  )

# Function to create individual index graphs
plot_index <- function(index, panel_title) {
  
  plot_data <- data.frame(
    year = annual$year,
    group = annual$forest_group,
    mean = annual[[paste0(index, "_mean")]],
    sd = annual[[paste0(index, "_stdDev")]]
  )
  
  ggplot(
    plot_data,
    aes(x = year, y = mean)
  ) +
    
    # Low observation coverage
    geom_rect(
      data = low_years,
      aes(
        xmin = year - 0.45,
        xmax = year + 0.45,
        ymin = -Inf,
        ymax = Inf
      ),
      inherit.aes = FALSE,
      fill = "grey85",
      alpha = 0.6
    ) +
    
    # Standard deviation bands
    geom_ribbon(
      aes(
        ymin = mean - sd,
        ymax = mean + sd,
        fill = group
      ),
      alpha = 0.15,
      colour = NA,
      show.legend = FALSE
    ) +
    
    # Fire year
    geom_vline(
      xintercept = 2016,
      linetype = "dotted",
      colour = "grey40"
    ) +
    
    geom_line(
      aes(colour = group, linetype = group),
      linewidth = 0.9
    ) +
    
    geom_point(
      aes(colour = group, shape = group),
      size = 2
    ) +
    
    scale_colour_manual(values = group_colours) +
    
    scale_fill_manual(values = group_colours) +
    
    scale_linetype_manual(
      values = c(
        "Burned" = "solid",
        "Reference" = "dashed"
      )
    ) +
    
    scale_shape_manual(
      values = c(
        "Burned" = 16,
        "Reference" = 17
      )
    ) +
    
    scale_x_continuous(breaks = years) +
    
    labs(
      title = panel_title,
      x = "Year",
      y = "Index value",
      colour = "Forest group",
      linetype = "Forest group",
      shape = "Forest group"
    ) +
    
    report_theme
}

# Generate individual graphs
p1 <- plot_index("NBR", "(a) NBR")

p2 <- plot_index("NDVI", "(b) NDVI")

p3 <- plot_index("EVI", "(c) EVI")

# Reference-adjusted recovery graph
p4 <- ggplot(
  recovery,
  aes(
    x = year,
    y = reference_adjusted_change
  )
) +
  
  geom_rect(
    data = low_years,
    aes(
      xmin = year - 0.45,
      xmax = year + 0.45,
      ymin = -Inf,
      ymax = Inf
    ),
    inherit.aes = FALSE,
    fill = "grey85",
    alpha = 0.6
  ) +
  
  geom_hline(
    yintercept = 0,
    colour = "black",
    linewidth = 0.5
  ) +
  
  geom_vline(
    xintercept = 2016,
    linetype = "dotted",
    colour = "grey40"
  ) +
  
  geom_line(
    aes(colour = index),
    linewidth = 0.9
  ) +
  
  geom_point(
    aes(colour = index, shape = index),
    size = 2
  ) +
  
  scale_colour_manual(
    values = c(
      "NBR" = "#B4440E",
      "NDVI" = "#488236",
      "EVI" = "#295D91"
    )
  ) +
  
  scale_shape_manual(
    values = c(
      "NBR" = 16,
      "NDVI" = 15,
      "EVI" = 17
    )
  ) +
  
  scale_x_continuous(breaks = years) +
  
  labs(
    title = "(d) Reference-adjusted recovery",
    x = "Year",
    y = "Reference-adjusted change",
    colour = "Index",
    shape = "Index"
  ) +
  
  report_theme

# Combine all four panels
figure4 <- (p1 + p2) / (p3 + p4) +
  
  plot_layout(guides = "collect") +
  
  plot_annotation(
    caption = paste(
      "Ribbons indicate +/- 1 spatial standard deviation.",
      "Dotted line marks the 2016 fire.",
      "\nGrey shading indicates less than 80% coverage",
      "with at least one clear date in either group."
    )
  )

figure4 <- figure4 &
  theme(legend.position = "bottom")

# Display figure
print(figure4)

# Export PNG
ggsave(
  file.path(figure_dir, "Figure_4_Recovery.png"),
  plot = figure4,
  width = 11,
  height = 8,
  dpi = 300,
  bg = "white"
)

# Export vector PDF
ggsave(
  file.path(figure_dir, "Figure_4_Recovery.pdf"),
  plot = figure4,
  width = 11,
  height = 8,
  bg = "white"
)

# =====================================================
# FIGURE 5 - LANDSAT OBSERVATION COVERAGE
# =====================================================

# Construct coverage dataset
coverage <- rbind(
  
  data.frame(
    year = annual$year,
    group = annual$forest_group,
    percentage = annual$coverage_1_percent,
    threshold = "(a) At least one clear date"
  ),
  
  data.frame(
    year = annual$year,
    group = annual$forest_group,
    percentage = annual$coverage_3_percent,
    threshold = "(b) At least three clear dates"
  )
  
)

# Specify panel order
coverage$threshold <- factor(
  coverage$threshold,
  levels = c(
    "(a) At least one clear date",
    "(b) At least three clear dates"
  )
)

# Create 80% coverage threshold for panel A
coverage_threshold <- data.frame(
  threshold = "(a) At least one clear date",
  limit = 80
)

# Create graph
figure5 <- ggplot(
  coverage,
  aes(
    x = year,
    y = percentage,
    fill = group
  )
) +
  
  geom_col(
    position = position_dodge(width = 0.8),
    width = 0.72
  ) +
  
  # Display coverage threshold in panel A only
  geom_hline(
    data = coverage_threshold,
    aes(yintercept = limit),
    inherit.aes = FALSE,
    colour = "grey40",
    linetype = "dashed"
  ) +
  
  facet_wrap(
    ~threshold,
    ncol = 1
  ) +
  
  scale_fill_manual(values = group_colours) +
  
  scale_x_continuous(breaks = years) +
  
  scale_y_continuous(
    limits = c(0, 100),
    breaks = seq(0, 100, 20),
    expand = expansion(mult = c(0, 0.05))
  ) +
  
  labs(
    x = "Year",
    y = "Eligible pixels (%)",
    fill = "Forest group",
    caption = paste(
      "Landsat 8, July-October seasonal observations.",
      "\nDashed line indicates the 80% coverage",
      "threshold used to flag low-coverage years."
    )
  ) +
  
  report_theme +
  
  theme(
    strip.background = element_blank(),
    strip.text = element_text(
      face = "bold",
      hjust = 0,
      size = 11
    )
  )

# Display figure
print(figure5)

# Export PNG
ggsave(
  file.path(
    figure_dir,
    "Figure_5_Observation_Coverage.png"
  ),
  plot = figure5,
  width = 9,
  height = 6.5,
  dpi = 300,
  bg = "white"
)

# Export PDF
ggsave(
  file.path(
    figure_dir,
    "Figure_5_Observation_Coverage.pdf"
  ),
  plot = figure5,
  width = 9,
  height = 6.5,
  bg = "white"
)

# =====================================================
# QUANTIFY POST-FIRE RECOVERY TIME
# =====================================================

fire_year <- 2016

# Function to identify first observed recovery year
first_recovery <- function(year, change) {
  
  eligible <- year > fire_year &
    is.finite(change) &
    change >= 0
  
  if (any(eligible)) {
    
    return(min(year[eligible]))
    
  } else {
    
    return(NA_integer_)
    
  }
}

# Function to identify sustained observed recovery
sustained_recovery <- function(year, change) {
  
  for (i in which(year > fire_year)) {
    
    remaining <- change[i:length(change)]
    
    if (all(is.finite(remaining)) &&
        all(remaining >= 0)) {
      
      return(year[i])
      
    }
  }
  
  return(NA_integer_)
}

# Store recovery results
recovery_summary <- list()

for (idx in indices) {
  
  d <- subset(recovery, index == idx)
  
  d <- d[order(d$year), ]
  
  fire <- subset(d, year == fire_year)
  
  final <- subset(d, year == 2024)
  
  absolute_year <- first_recovery(
    d$year,
    d$burned_change
  )
  
  adjusted_year <- first_recovery(
    d$year,
    d$reference_adjusted_change
  )
  
  recovery_summary[[idx]] <- data.frame(
    
    Index = idx,
    
    Pre_fire_baseline = fire$burned_baseline,
    
    Fire_year_value = fire$burned,
    
    Initial_decline_percent =
      -100 * fire$burned_change /
      fire$burned_baseline,
    
    Absolute_recovery_year = absolute_year,
    
    Reference_adjusted_recovery_year =
      adjusted_year,
    
    Years_to_adjusted_recovery =
      adjusted_year - fire_year,
    
    Sustained_absolute_recovery =
      sustained_recovery(
        d$year,
        d$burned_change
      ),
    
    Sustained_adjusted_recovery =
      sustained_recovery(
        d$year,
        d$reference_adjusted_change
      ),
    
    Final_2024_value = final$burned,
    
    Final_adjusted_change =
      final$reference_adjusted_change
    
  )
}

# Combine summary statistics
recovery_summary <- do.call(
  rbind,
  recovery_summary
)

rownames(recovery_summary) <- NULL

# Display results
print(recovery_summary)

# Export summary table
write.csv(
  recovery_summary,
  file.path(
    project_dir,
    "Processed_Data",
    "Recovery_Time_Summary.csv"
  ),
  row.names = FALSE
)