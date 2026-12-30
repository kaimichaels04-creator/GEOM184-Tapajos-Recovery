# GEOM184 — Post-fire vegetation recovery in Tapajós, Brazil

**University of Exeter | MSc Geographical Information Science | GEOM184 Project A**

This repository documents the remote sensing and GIS workflow used to assess vegetation recovery following the mapped June 2016 forest fire in the Tapajós region of Pará, Brazil. It brings together the Google Earth Engine (GEE) scripts, exported datasets, R statistical analysis, QGIS project and final figures produced for the group project.

The repository was assembled after the main analysis as a reproducibility archive and electronic appendix. It is not a record of GitHub-based collaboration throughout the original project.

## 1. Study design

The assessment uses a southern fire-affected study polygon (approximately 2,591 ha) and a northern reference polygon (approximately 1,986 ha). The analysis groups were screened using MapBiomas forest formation in both 2014 and 2015, and mapped fire history from 2013 to 2024:

- **Eligible burned forest:** pre-fire forest with a mapped June 2016 fire and one mapped fire year during the screening period.
- **Eligible reference forest:** pre-fire forest with no mapped fire during the screening period.
- **Other pixels:** pixels not meeting these eligibility criteria.

The Landsat analysis spans 2014–2024, with a July–October seasonal window in each year and the 2014–2015 mean as the primary pre-fire baseline. NDVI, NBR and EVI are used to investigate spectral recovery; Sentinel-2 provides a cross-sensor comparison and GEDI L4A provides complementary biomass and spatial-sampling information.

## 2. Repository structure

All paths below are relative to the repository root. The directory structure follows the original local analysis project; retain these folder names when moving the project to another computer. Where a script or archived file has been renamed, use the actual filename shown in the repository and the input paths declared in the script.

```text
GEOM184-Tapajos-Recovery/
├── README.md
├── Scripts/
│   ├── GEE/                 Earth Engine JavaScript / exported script text
│   └── R/                   Numbered R analysis scripts
├── Raw_Data/
│   ├── Landsat/             Annual imagery and forest screening rasters
│   ├── Sentinel2/           Sentinel-2 composites and comparison tables
│   ├── GEDI/                Biomass and sampling records
│   └── Boundaries/          Administrative and supporting boundary layers
├── Processed_Data/          Derived rasters and R analysis tables
├── Statistics/              GEE-exported summary statistics
├── QGIS/                    QGIS project and associated map layouts
├── Figures/                 Final report maps, graphs and workflow
└── Documentation/           Supporting notes, if included
```

## 3. Google Earth Engine scripts

The scripts in `Scripts/GEE/` implement data acquisition, quality screening, spatial harmonisation and export. The functions below may be combined in a single script or divided among several archived scripts, depending on the original Code Editor setup.

| Processing component | Purpose and outputs |
|---|---|
| Study area and fire screening | Defines the study/reference polygons, uses MapBiomas land cover and fire history to identify eligible forest groups, and calculates fire-history masks. Exports group classification, land/fire layers, boundaries and site statistics. |
| Landsat 8 processing | Uses Collection 2 Level-2 surface reflectance; scales bands, masks poor-quality observations and saturation, mosaics overlapping acquisitions by date, and calculates NDVI, NBR and EVI. Produces July–October annual median composites for 2014–2024, per-pixel clear-date counts and forest-group statistics. |
| Sentinel-2 processing | Uses harmonised surface reflectance, cloud/scene-quality screening and comparable seasonal composites. The retained comparison years are 2019 and 2024. NDVI/EVI are derived at 10 m and NBR at 20 m, with comparison to Landsat on a common 30 m grid. Exports composites and cross-sensor statistics. |
| Agricultural context | Derives straight-line distance to mapped 2015 agricultural land on a 30 m grid using MapBiomas land-cover information. The raster supports spatial analyses and distance extraction at GEDI locations. |
| GEDI L4A assessment | Applies GEDI quality screening, summarises annual above-ground biomass density (AGBD) at sampled locations in 2019 and 2024, retains uncertainty and observation counts, and exports biomass statistics, coordinates and agricultural-distance information. |

### Running the GEE scripts

1. Open the [Earth Engine Code Editor](https://code.earthengine.google.com/) using an authorised Earth Engine account and Cloud project.
2. Load the archived scripts into the JavaScript editor.
3. Check the geometry imports, especially the study and reference polygons. If the original scripts rely on the Imports section, restore those definitions using the archived generated code or the included boundary GeoJSON. Match the original variable names and confirm the final reference polygon selection.
4. Check dataset identifiers, year filters, export settings and any private asset permissions before running.
5. Run the site-screening and Landsat processing first, followed by Sentinel-2 and GEDI/agricultural-distance processing. Execute the relevant export tasks and store the results in the appropriate local folders.

The archived GEE exports can be used directly for the R analysis without rerunning all Earth Engine tasks. Re-executing GEE scripts may incur processing and export usage.

## 4. Input data and file locations

The original GEE export set comprises 27 files. The principal input datasets are described below. Local folder assignments should match the paths declared in the R scripts.

| Folder / principal files | Data contents |
|---|---|
| `Raw_Data/Landsat/Tapajos_Landsat_2014.tif` to `Tapajos_Landsat_2024.tif` | Eleven annual Landsat 8 seasonal composites. Each contains blue, green, red, NIR, SWIR2, NDVI, NBR, EVI and clear-date count bands, in that order. |
| `Raw_Data/Landsat/Tapajos_land_fire_groups.tif` | Multi-band MapBiomas land cover and mapped fire history plus derived screening information and eligible group classification. |
| `Raw_Data/Landsat/Tapajos_Forest_Groups.tif` | Fixed forest-group mask: 0 = other pixels; 1 = eligible burned forest; 2 = eligible reference forest. |
| `Raw_Data/Landsat/Tapajos_boundaries.geojson` | Study and reference polygon geometries and attributes. Geographic WGS 84 (EPSG:4326). |
| `Raw_Data/` — `Tapajos_Distance_to_Agriculture.tif` | Distance, in metres, to mapped 2015 agriculture. Use the exact subfolder referenced in the spatial-analysis script. |
| `Raw_Data/Sentinel2/Tapajos_Sentinel2_10m_2019.tif`, `Tapajos_Sentinel2_10m_2024.tif` | Sentinel-2 10 m seasonal products for both comparison years. |
| `Raw_Data/Sentinel2/Tapajos_Sentinel2_NBR_20m_2019.tif`, `Tapajos_Sentinel2_NBR_20m_2024.tif` | Sentinel-2 NBR seasonal products at 20 m. |
| `Raw_Data/Sentinel2/Tapajos_Sentinel_Landsat_Comparison.csv` | Forest-group index means, sensor differences, mean absolute differences and valid-pixel coverage for 2019 and 2024. |
| `Raw_Data/GEDI/Tapajos_GEDI_Sampling_Locations.csv` and `Tapajos_GEDI_Points.geojson` | GEDI sampled locations, forest-group assignments, AGBD, prediction uncertainty, observation counts and agricultural distance. |
| `Raw_Data/GEDI/Tapajos_GEDI_Biomass_2019_2024.csv`, `Tapajos_GEDI_Biomass_Differences.csv`, `Tapajos_GEDI_Distance_Statistics.csv` | GEE-exported GEDI summaries, biomass contrasts and agricultural-distance statistics. Biomass differences require interpretation in light of changing sample locations. |
| `Statistics/Tapajos_Landsat_Annual_Statistics.csv` and `Tapajos_Site_Statistics.csv` | GEE-exported annual index statistics, observation coverage and initial site screening summaries. |
| `Raw_Data/Boundaries/` | Natural Earth administrative boundaries (1:50m country and first-order administrative boundaries) used for the Brazil/Pará locator map. |

The common Landsat analysis grid uses **WGS 84 / UTM zone 21S (EPSG:32721)** at **30 m** resolution. Exported raster values of **−9999** represent NoData and must not be treated as zero. The Sentinel-2 and GEDI inputs retain their respective product characteristics and are harmonised or sampled as required.

## 5. R statistical analysis

The scripts in `Scripts/R/` are numbered in execution order.

| Script | Purpose |
|---|---|
| `01_Data_Verification.R` | Checks the input inventory, coordinate systems, raster geometry and alignment, band structure, pixel-group codes, missing values and consistency of the exported datasets. |
| `02_Vegetation_Recovery.R` | Summarises annual NDVI, NBR and EVI for burned and reference forest; derives the 2014–2015 baseline, absolute and reference-adjusted trajectories and the first observed return to baseline. Produces recovery figure(s) and supporting statistics. |
| `03_Sensitivity_Analysis.R` | Tests alternative pre-fire baseline choices, minimum one versus three clear acquisition dates, annual versus consistently observed pixel samples, and inclusion versus exclusion of low-coverage 2021. Records recovery timing and the retained pixel sample sizes. |
| `04_Spatial_Analysis.R` | Derives initial 2016 dNBR, classifies burned forest into relative severity terciles, examines recovery by severity and 1 km agricultural-distance bands, and fits descriptive spatial-block regressions using 300 m and 500 m blocks. |
| `05_Cross_Sensor_Assessment.R` | Compares Landsat 8 and Sentinel-2 forest-group contrasts, signed differences and mean absolute differences in NDVI, NBR and EVI in 2019 and 2024. |
| `06_GEDI_Assessment.R` | Summarises AGBD distributions, sample sizes, prediction uncertainty, agricultural-distance distributions and common distance ranges for the two GEDI years; produces biomass boxplots and spatial sampling maps. |
| `07_Cartography_Preparation.R` | Prepares pre-fire NBR, dNBR rasters for 2016, 2018 and 2024 (including eligible-only versions), 2015 land cover and display-ready forest groups for QGIS. |

### Running the R scripts

The analyses were developed in RStudio using R 4.6.1. Install the packages named in the scripts' `library()` calls before running; the script headers are the authoritative dependency list.

1. Clone or download the repository and preserve the folder structure.
2. In RStudio, set the working directory to the repository root.
3. Check the `project_dir` and other file-path definitions at the beginning of each script. The original scripts may contain the author's Windows path (`C:/LocalData/Geom184_Tapajos`); replace it with the location of the copied repository on your own machine. If the script uses `getwd()`, run it from the repository root.
4. Run scripts 01–07 in order, following any instructions in their headers. Ensure required source files exist before proceeding.
5. Generated tables and rasters are written to `Processed_Data/`; generated figures are written to `Figures/` according to the scripts' output settings.

Existing processed files can be viewed without rerunning all scripts. A full rerun may overwrite derived outputs; use a separate working copy if preserving the submitted version is important.

### Selected derived results

`Processed_Data/` contains R-generated statistics and mapping datasets, including, where present:

- `Observation_Threshold_Recovery.csv`, `Consistent_Pixel_Statistics.csv` and `Fixed_Pixel_Annual_Statistics.csv`: observation-threshold and fixed-sample sensitivity results.
- `Severity_Recovery_Summary.csv` and `Severity_Recovery_Trajectories.csv`: severity-stratified recovery.
- `Spatial_Block_Regression.csv` and `Spatial_Block_Statistics.csv`: spatial-block analyses.
- `Cross_Sensor_Forest_Contrasts.csv` and `Cross_Sensor_Agreement.csv`: relative and absolute sensor agreement.
- `GEDI_Biomass_Sampling_Summary.csv` and `GEDI_Sampling_Overlap.csv`: biomass and spatial-sampling context.
- `Tapajos_Land_Cover_2015.tif`, `Tapajos_Eligible_Forest_Display.tif` and `Tapajos_Locator_Point.gpkg`: Figure 1 supporting layers.
- `Tapajos_NBR_Baseline_2014_2015.tif`, `Tapajos_dNBR_2016.tif`, `Tapajos_dNBR_2018.tif`, `Tapajos_dNBR_2024.tif` and their eligible-only counterparts: Figure 3 supporting layers and alternative analytical masks.

## 6. QGIS project

Open `QGIS/Tapajos_Final_Maps.qgz` in QGIS 3.44.

The project preserves the layer configuration, map symbology, coordinate reference systems, placement of cartographic elements and saved print layouts used for the two principal maps:

- **Figure 1 — Study area and geographical location:** 2015 land-cover context, eligible burned and reference forest groups, study/reference boundaries, and a Brazil/Pará locator inset with the study-location marker.
- **Figure 3 — Spatial disturbance and recovery:** 2016 Landsat false-colour composite (SWIR2/NIR/red) and matched dNBR maps for 2016, 2018 and 2024. The dNBR panels share the same geographic extent and continuous colour range for temporal comparability.

The QGIS project references the source and processed datasets stored in the other repository folders. The project file is not a self-contained copy of all raster and vector data. Preserve relative paths and, if QGIS reports missing layers, relink them to the corresponding files in `Raw_Data/` or `Processed_Data/`. The two finished layouts can be opened from the Project menu or Layout Manager and exported as PNG/PDF.

## 7. Final report figures

| Figure | Content | Production |
|---|---|---|
| 1 | Study area, analysis groups and geographical location | QGIS |
| 2 | Integrated GEE–R–QGIS workflow | Workflow diagram |
| 3 | 2016 false-colour imagery and dNBR in 2016, 2018 and 2024 | QGIS |
| 4 | Absolute and reference-adjusted vegetation-index trajectories | R |
| 5 | Spatial coverage under alternative clear-observation thresholds | R |
| 6 | Landsat–Sentinel-2 comparison and sensor agreement | R |
| 7 | Severity-stratified recovery and agricultural-distance context | R |
| 8 | GEDI biomass distributions and spatial sampling limitations | R |

## 8. Interpretation and methodological limitations

- **Recovery definition:** spectral recovery is the first observed post-disturbance return to the baseline, assessed both with and without reference adjustment. It is not proof of sustained recovery or restoration of original biomass, structure or biodiversity.
- **dNBR:** mean pre-fire NBR (2014–2015) minus the comparison-year NBR; positive values indicate declines relative to baseline, negative values indicate increases.
- **Cloud and coverage:** 2021 has reduced clear-observation coverage and is flagged; analyses test inclusion/exclusion of this year and stricter observation thresholds. Fixed-sample analyses control changing spatial coverage, but strict thresholds substantially reduce sample size.
- **Forest groups and severity:** mapped fire history is not evidence that undetected fire is absent. Severity terciles are relative study-specific groups, not externally validated absolute burn-severity classes.
- **Agricultural distance:** a spatial proxy based on 2015 land cover, not a causal estimate of agricultural influence. Spatial blocks reduce sensitivity to pixel-level clustering without guaranteeing independence.
- **Cross-sensor comparison:** agreement in direction does not make absolute Landsat and Sentinel-2 index values interchangeable.
- **GEDI:** 2019 and 2024 have uneven and spatially different sampled locations, and no pre-fire GEDI baseline is available. Differences in sample biomass cannot be interpreted directly as biomass recovery or decline.

## 9. Data sources and acknowledgement

- USGS Landsat 8 Collection 2 Level-2 surface reflectance (`LANDSAT/LC08/C02/T1_L2`).
- Copernicus Sentinel-2 Harmonized surface reflectance (`COPERNICUS/S2_SR_HARMONIZED`).
- NASA GEDI Level 4A aboveground biomass density.
- MapBiomas Brazil land cover Collection 10, version 2, and Fire Collection 5.1 monthly burned-area history.
- Natural Earth 1:50m administrative boundaries.

The originating data providers retain their respective attribution and usage requirements. No blanket redistribution licence is asserted by this repository. See the associated report for full dataset and academic references, group contributions and interpretation.

**Software:** Google Earth Engine, R/RStudio and QGIS. This repository supports the open-source GIS project workflow and preserves the archived source code, data and outputs for inspection and reproducibility.
