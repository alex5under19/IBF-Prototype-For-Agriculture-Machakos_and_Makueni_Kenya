# Changelog

## Cluster version with `config.yaml` — 2026-11-04

Goal: run every notebook on the cluster from one settings file. Methods, thresholds and output file
names are unchanged, and with the shipped `config.yaml` every setting has the same value as before
(checked notebook by notebook). The saved cell outputs are the ones from the last run before these edits.

### All notebooks
- New first code cell **SETTINGS**: finds `config.yaml` (repo root, or `IBF_CONFIG`), sets `IBF_ROOT`,
  `DATA_DIR`, `OUTPUTS`, `RUN_DIR`, provides `FILE("key")` and `county_setting()`, and runs the notebook
  from `outputs/<module>/`.
- Every hard-coded input path (`/home/forecast/OGELO/...`, `C:/Users/Admin/...`) now comes from
  `config.yaml` → `files`.

### Settings moved to `config.yaml`

| Notebook | Settings now read from config |
|---|---|
| ECMWF_Data_Download | `output_dir` |
| ECMWF_Daily_Hindcast_Data_Processing | `NETCDF_GLOB`, `COUNTY_SHP`, `SUBCOUNTY_SHP`, `YEAR_START`, `YEAR_END`, `SEASON_MONTHS` |
| Convert_WRF_Ensembled_Forecast_data_to_sub-county_csv | `WRF_FILE`, `SHAPEFILE`, `START_DATE`, `END_DATE` |
| Climate_Forecast_and_SPI_Information | `WRF_FILE`, `CHIRPS_FILE`, `SHAPEFILE`, `COUNTY`, `SEASON`, `YEAR`, `CLIM_START`/`CLIM_END`; `OUTPUT_ROOT` = `RUN_DIR` |
| Processing_Beans_Maize_Crop_Land_Information | `INPUT_RASTER`, `SUBCOUNTY_SHP`; output folder = `RUN_DIR` |
| Rural_Population_Density_Exposure_Information | `POP_RASTER`, `SUBCOUNTY_SHP`, `POP_YEAR`; output folder = `RUN_DIR` |
| Vulnerability_Indicators_Processing | `COUNTIES`, `CENSUS_DIR`; `BASE_DIR` = `RUN_DIR` |
| Crop_Water_Demand_WRF_FAO56 | `COUNTY`, `SEASON_YEAR`, `PLANTING_S1/S2`, `SEASON_START/END`, `RUN_SCENARIO`, `SHAPEFILE`, `WRF_FILE` |
| Pest_Disease_Risk_Estimation | same as Crop_Water_Demand |
| Flash_Flood_conditions_Estimtations | `DATA_PATH`, `SHAPEFILE`, `COUNTY`, `DEM_DIR` |
| 01_Study_Area_Setup | `COUNTY`, sub-county shapefile |
| 02_Hazard_Exposure_SPI | SPI raster (2×, now the hazard notebook's output); cropland shapefile (Exposure output); `spi_hazard_classes.tif` written to `RUN_DIR` |
| 03_Yield_Forecast | `model_path`, forecast CSV (now `WRF_daily_data_ML.csv` from Convert_WRF), `STAT_FILE`, `PREDICTION_SOURCE` |
| 04_Yield_Impact_Assessment | yield CSV (2×), `CROPLAND_SHP` and cropland read (Exposure output), `SUBCOUNTY_SHP` |
| 05_Population_Affected | `pop_cropland` (now `Machakos_Makueni_population_2021.tif` from Rural_Population), `tot_pop` |
| Yield_Forecasting_Part1 | `COUNTY`, `PATH_BINARY`, `PATH_YIELDS`, `PATH_CLIMATE`, `PATH_VULN`, `YEAR_MIN`, `YEAR_MAX` |
| Yield_Forecasting_Part2 | `COUNTY`, vulnerability CSV, `FORECAST_YEAR`, `PATH_FORECAST`, `SHAPEFILE_PATH` (2×), `CSV_PATH` (2×, year from config) |

### Fixes (ECMWF_Data_Download)
- `leadtime_months = [...]` had a trailing comma that made it a tuple.
- The specific humidity file was saved to the working folder; it now goes to
  `data/ecmwf/pressure_levels/`, apart from the daily files the hindcast notebook globs.

### Linked notebooks
Consumers now read four files straight from their producers, under the producer's name, instead of a
renamed copy: SPI raster (02), rural population raster (05), `WRF_daily_data_ML.csv` (03),
cropland shapefile and clipped population (unchanged names). Two links are prepared but not switched on
(hindcast climate CSV, vulnerability CSV); see README, "Handoffs to finish".

### Added: WRF ensembling notebook
- `Data_Processing_Manipulation/Ensembling_WRF_Forecast_Data.ipynb`: raw 6-hourly WRF members → daily
  members → ensemble mean → ERA5-equivalent variables → ERA5 names. It writes `files.wrf`, the forecast
  file every other forecast notebook reads.
- SETTINGS cell added. `COF`, member selection and day window moved to `config.yaml` → `wrf_ensemble`.
  Paths moved to `files.wrf_members_root`, `wrf_extra_vars_dir`, `wrf_daily_members_dir`,
  `wrf_ensemble_mean`, `wrf`. One line added to create the output folder. No other code changed.
- `{cof}` is filled only in this notebook's SETTINGS cell; the other notebooks are unchanged.
- New `run_pipeline.sh` stage `ensemble` (not in the default run; it needs the raw WRF runs).
- Pest risk, crop water demand and flash floods are now described as **impact estimations** in the READMEs.

### Documentation
- Each module folder's `README.md` rewritten from a full read of its notebooks: what the module answers,
  method (equations, thresholds, classes), how to read the outputs, outputs, inputs and settings,
  limitations and references. Inconsistencies found in the code are listed under "Limitations" /
  "Things to check" in the relevant README; none were changed.

### Added
- `config.yaml`, `README.md`, a `README.md` in each module folder, `data/README.md`
- `environment.yml` (includes `pyyaml`), `run_pipeline.sh` (headless run, honours `IBF_CONFIG`), `.gitignore`

### Not changed on purpose
- Duplicate Mavoko polygon in the sub-county shapefile (see README, Known issues).
- Method parameters (risk thresholds, flood rules, SPI classes, crop coefficients, grid resolution).
- ECMWF download years and area (in the download notebook).
- Commented-out old paths left in place as comments.
