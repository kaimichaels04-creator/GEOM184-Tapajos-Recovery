# Data sources and provenance — GEOM184 Tapajós recovery

**University of Exeter | MSc Geographical Information Science | GEOM184 Project A**

This document records the origin, version, spatial and temporal coverage, analytical use and attribution of the data used to assess vegetation recovery following the mapped June 2016 fire in Tapajós, Pará, Brazil. It complements the main repository README. The recorded source versions should be preserved when reproducing the submitted analysis rather than automatically substituting newer collections.

## 1. Source dataset register

| Dataset and provider | Collection / product | Resolution | Period used | Role |
|---|---|---|---|---|
| Landsat 8 — US Geological Survey (USGS) | Collection 2, Tier 1, Level-2 surface reflectance | 30 m for selected bands | July–October annually, 2014–2024 | Primary spectral recovery time series, NBR baseline, dNBR and false-colour mapping |
| Sentinel-2 — European Union Copernicus / European Space Agency (ESA) | Harmonised Level-2A surface reflectance | 10 m and 20 m for selected bands; comparison at 30 m | July–October, 2019 and 2024 | Independent optical sensor comparison of NDVI, NBR and EVI |
| Cloud Score+ — Google | V1, Sentinel-2 Harmonised quality-assessment product | 10 m | Sentinel-2 comparison years | Additional cloud-quality screening |
| MapBiomas Brazil — MapBiomas | Land Use and Land Cover Collection 10, version 2 | 30 m | 2013–2024; 2014–2015 forest and 2015 agricultural context | Forest eligibility, land-cover context and distance to agriculture |
| MapBiomas Fire — MapBiomas | Fire Collection 5.1, monthly burned-area product, version 1 | 30 m | 2013–2024 | June 2016 burn detection and mapped fire-history screening |
| GEDI — NASA GEDI mission / ORNL DAAC | Level 4A aboveground biomass density (monthly raster product) | Nominal 25 m sampling/product grid | 2019 and 2024 | Complementary biomass assessment, prediction uncertainty and sampling limitations |
| Natural Earth | 1:50 million-scale country and first-order administrative boundaries | Vector; generalised at 1:50m scale | Static locator-map context | Brazil and Pará geographical inset |
| Project study and reference polygons | Group-defined analysis boundaries | Vector | Fixed across the analysis | Spatial selection and clipping of inputs |

## 2. Landsat 8

- **Provider:** USGS; distributed through Google Earth Engine.
- **GEE collection:** `LANDSAT/LC08/C02/T1_L2`.
- **Documentation:** [Earth Engine dataset catalogue](https://developers.google.com/earth-engine/datasets/catalog/LANDSAT_LC08_C02_T1_L2).
- **Input spectral bands:** SR_B2 (blue), SR_B3 (green), SR_B4 (red), SR_B5 (near-infrared), SR_B7 (short-wave infrared 2).
- **Preprocessing:** Surface reflectance is scaled using the Collection 2 factor (0.0000275) and offset (−0.2). The archived preparation code excludes fill, dilated cloud, cirrus, cloud, cloud shadow and snow using QA_PIXEL, as well as radiometrically saturated observations using QA_RADSAT.
- **Derived products:** Valid acquisitions are mosaicked by calendar date, NDVI, NBR and EVI are calculated, and seasonal median composites and per-pixel clear-date counts are exported. The 2014–2015 mean NBR provides the pre-fire baseline; sensitivity tests examine alternative baselines and clear-date thresholds.
- **Repository files:** `Raw_Data/Landsat/Tapajos_Landsat_2014.tif` through `Tapajos_Landsat_2024.tif`; `Statistics/Tapajos_Landsat_Annual_Statistics.csv`; `Statistics/Tapajos_Site_Statistics.csv`.
- **Attribution:** USGS Landsat 8 Collection 2 Level-2 surface reflectance. The catalogue identifies these data as public domain; acknowledge USGS.

## 3. Sentinel-2 and Cloud Score+

- **Provider:** Copernicus Sentinel-2, European Union and ESA; Cloud Score+ supplied by Google.
- **GEE collections:** `COPERNICUS/S2_SR_HARMONIZED` and `GOOGLE/CLOUD_SCORE_PLUS/V1/S2_HARMONIZED`.
- **Documentation:** [Sentinel-2 surface reflectance](https://developers.google.com/earth-engine/datasets/catalog/COPERNICUS_S2_SR_HARMONIZED) and [Cloud Score+](https://developers.google.com/earth-engine/datasets/catalog/GOOGLE_CLOUD_SCORE_PLUS_V1_S2_HARMONIZED).
- **Processing:** Harmonised surface reflectance and quality screening are used to generate comparable seasonal composites. NDVI and EVI use the 10 m bands; NBR uses the 20 m SWIR resolution. Cross-sensor comparisons use the common 30 m analysis grid, with comparisons retained for 2019 and 2024. Cloud Score+ supports identification of valid observations alongside scene classification; check the final archived script for the exact selected QA band and threshold.
- **Repository files:** `Raw_Data/Sentinel2/Tapajos_Sentinel2_10m_2019.tif`, `Tapajos_Sentinel2_10m_2024.tif`, `Tapajos_Sentinel2_NBR_20m_2019.tif`, `Tapajos_Sentinel2_NBR_20m_2024.tif`, and `Tapajos_Sentinel_Landsat_Comparison.csv`.
- **Attribution:** Contains modified Copernicus Sentinel data (2019, 2024); acknowledge Google Cloud Score+ where used. Consult the respective catalogue terms for redistribution.

## 4. MapBiomas land cover

- **Provider:** MapBiomas Brazil.
- **GEE asset:** `projects/mapbiomas-public/assets/brazil/lulc/collection10/mapbiomas_brazil_collection10_coverage_v2`.
- **Documentation:** [Collection 10 algorithm and methodology document (v2)](https://brasil.mapbiomas.org/wp-content/uploads/sites/4/2025/09/ATBD-Collection_10_v2.pdf), [Earth Engine asset downloads](https://brasil.mapbiomas.org/en/downloads/assets-no-google-earth-engine/).
- **Processing:** Annual mapped land cover is used to restrict the forest groups to pixels classified as forest formation (class 3) in both 2014 and 2015. The 2015 map supplies pre-fire land-cover context and the agricultural mask used to calculate straight-line distance in metres. The exact agricultural class selection is defined in the agricultural-distance GEE script.
- **Mapped classes displayed in Figure 1:** 3 — forest formation; 15 — pasture; 25 — other non-vegetated areas; 41 — other temporary crops.
- **Repository files:** `Raw_Data/Landsat/Tapajos_land_fire_groups.tif`, `Tapajos_Forest_Groups.tif`; `Tapajos_Distance_to_Agriculture.tif` (in the raw input folder defined by the spatial-analysis script). Derived display layers are in `Processed_Data/`.
- **Attribution:** Project MapBiomas — Annual Mapping of Land Use and Land Cover in Brazil, Collection 10, version 2. [MapBiomas data-use and attribution information](https://brasil.mapbiomas.org/en/uso-de-dados/).

## 5. MapBiomas Fire

- **Provider:** MapBiomas Fire (MapBiomas Fogo).
- **GEE asset:** `projects/mapbiomas-public/assets/brazil/fire/collection5_1/mapbiomas_fire_collection51_monthly_burned_v1`.
- **Documentation:** [MapBiomas Fire monthly burned-area product](https://brasil.mapbiomas.org/en/iniciativas-e-produtos/fogo/mapeamento-anual/mensal/).
- **Processing:** Annual bands `burned_monthly_2013` through `burned_monthly_2024` are checked for mapped burn months. June 2016 is selected using month code 6. Eligible burned forest must be inside the study polygon, be forest in both pre-fire years, have the June 2016 mapped burn, and have one mapped fire year during screening. Eligible reference forest must be inside the reference polygon, be forest in both pre-fire years and have no positive mapped fire detection during the screening period.
- **Repository files:** `Raw_Data/Landsat/Tapajos_land_fire_groups.tif`, `Tapajos_Forest_Groups.tif`.
- **Limitation:** No mapped fire detection does not prove that fire was absent or that observations were complete. A count of mapped fire years is not the number of individual fires.
- **Attribution:** Project MapBiomas Fire — Collection 5.1, monthly burned-area mapping. [Data-use information](https://brasil.mapbiomas.org/en/uso-de-dados/).

## 6. GEDI Level 4A biomass

- **Provider:** NASA Global Ecosystem Dynamics Investigation (GEDI); distributed through ORNL DAAC and Earth Engine.
- **GEE collection:** `LARSE/GEDI/GEDI04_A_002_MONTHLY` (GEDI L4A monthly raster product).
- **Documentation:** [Earth Engine GEDI L4A catalogue](https://developers.google.com/earth-engine/datasets/catalog/LARSE_GEDI_GEDI04_A_002_MONTHLY).
- **Variables:** Aboveground biomass density (AGBD, Mg ha⁻¹), model prediction standard error (AGBD_SE), observation count and geographic coordinates.
- **Processing:** Quality-screened observations are summarised for sampled locations in the eligible burned and reference forests. The exported sampling data retain 2019 and 2024; distance to mapped 2015 agriculture is extracted for each sampled location.
- **Repository files:** `Raw_Data/GEDI/Tapajos_GEDI_Sampling_Locations.csv`, `Tapajos_GEDI_Points.geojson`, `Tapajos_GEDI_Biomass_2019_2024.csv`, `Tapajos_GEDI_Biomass_Differences.csv`, `Tapajos_GEDI_Distance_Statistics.csv`.
- **Limitation:** GEDI provides spatially discontinuous samples rather than full-coverage biomass observations. Locations and agricultural-distance distributions differ between years, especially in the reference forest. No pre-fire GEDI baseline is available, so these samples cannot independently establish the magnitude of post-fire biomass recovery.
- **Attribution:** NASA GEDI L4A aboveground biomass density; see the catalogue for the data citation and usage terms.

## 7. Boundaries and locator mapping

- **Natural Earth:** [1:50m cultural vector downloads](https://www.naturalearthdata.com/downloads/50m-cultural-vectors/) and [terms of use](https://www.naturalearthdata.com/about/terms-of-use/). Public-domain data. Country boundaries (`ne_50m_admin_0_countries.shp`) and first-order administrative boundaries (`ne_50m_admin_1_states_provinces.shp`) provide the Figure 1 locator inset. Retain the associated shapefile components and archive metadata in `Raw_Data/Boundaries/`. The specific downloaded Natural Earth release has not been independently established.
- **Study/reference polygons:** Project-defined geometries, exported from GEE to `Raw_Data/Landsat/Tapajos_boundaries.geojson` (EPSG:4326). The study polygon covers approximately 2,591 ha and the reference polygon approximately 1,986 ha. These are analytical polygons and are not official administrative boundaries. The QGIS locator point is derived from the study location.

## 8. Derived data and spatial reference

The originating datasets above are distinct from the project-derived outputs. The primary Landsat and forest screening rasters use WGS 84 / UTM zone 21S (EPSG:32721) on a 30 m grid. The Sentinel-2 inputs retain their 10 m and 20 m grids before the comparison at 30 m. Exported raster NoData (−9999) must not be treated as zero.

- `Raw_Data/`: locally archived GEE exports and supporting vector data; these are often already processed or filtered from the external products, not untouched satellite acquisitions.
- `Statistics/`: original GEE summary statistics.
- `Processed_Data/`: R-derived recovery, sensitivity, relative severity, agricultural-distance, spatial-block, cross-sensor and GEDI statistics, plus cartographic rasters (including dNBR).
- `QGIS/`: project and layouts referencing the local data.
- `Figures/`: final visual outputs.

The eligibility group raster is coded 0 = other pixels, 1 = eligible burned forest and 2 = eligible reference forest. dNBR is the 2014–2015 mean NBR minus the comparison-year NBR; positive values indicate an NBR decrease.

## 9. Data use and reproducibility

Dataset metadata and links were consulted on 30 December 2026; this is not a claim that all original data were acquired on that date. The MapBiomas and Landsat asset IDs are recorded in the available project screening code; the Sentinel-2, Cloud Score+ and GEDI collection identifiers should be checked against the final archived JavaScript files before publication. The source versions and exact processing parameters in those final scripts take precedence over current catalogue releases. File names are from the archived exports; directory placement follows the repository README and should agree with the actual R input paths.

When sharing or reusing this repository, acknowledge each originating data provider, follow the relevant product terms and refer to the associated report for scientific citations. The original datasets retain their own licensing conditions; any licence applied to the group's original scripts does not override those conditions.
