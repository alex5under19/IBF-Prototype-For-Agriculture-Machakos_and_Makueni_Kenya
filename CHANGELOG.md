# Changelog

## No machine-specific paths in the repo — 2026-11-30

- `config.yaml`: `paths.root` is `null` (= the repo folder); new `paths.wrf_raw` for the raw WRF runs, used as
  `{wrf_raw}` in `files.wrf_members_root` and `files.wrf_extra_vars_dir`. Set per machine with `IBF_ROOT` and
  `IBF_WRF_RAW` (README, section 2).
- New `env.example.sh`: template for each person's own folders. Copy to `env.sh` (git-ignored) and edit;
  `run_pipeline.sh` loads it automatically. README "Setup" step 2 explains it.
- SETTINGS cell (all notebooks): a relative or null `paths.root` resolves against `config.yaml`'s folder;
  `FILE()` fills `{wrf_raw}` and stops with a clear message when it is needed but not set.
- PROJ cell: the hand-coded `PROJ_HAND` path is now the optional `IBF_PROJ_DATA` variable; without it the
  environment's own PROJ database is used.
- Removed commented-out old absolute paths and the one-off `fix_proj_fallback.py`.
- Notebook outputs cleared (they held server paths and large plots); executed copies still go to
  `outputs/executed_notebooks/` via `run_pipeline.sh`.

## GeoTIFF dashboard layers — 2026-11-12

- Every map saved as PNG is also saved as a GeoTIFF of the values it shows, in a `geotiff/` folder next to the
  PNG, same name, one band per panel: EPSG:4326 (exposure layers keep their own grid), cell-edge georeferencing,
  DEFLATE, NoData set, units and product metadata; class maps as uint8 codes with the colour table and `CLASSES` /
  `COLORS` tags. Charts and tables stay PNG only. Root `README.md`, "Dashboard layers (GeoTIFF)".
- New `GEOTIFF EXPORT` cell (same in each mapping notebook): Hazard, Exposure (2), Crop water demand, Pests, Flash
  floods, 02, 03, 04, Statistical Part 2, and both return-period notebooks.
- Pest weekly and aphid action maps also get `_risk.tif` (weekly risk 0–1).
- No existing output changes: with the same settings, every PNG and CSV is byte-identical to before.
- Hazard: noted in its README that two older GeoTIFFs are offset by half a cell and the SPI classification
  GeoTIFF holds −3 outside the study area (left unchanged; use `geotiff/`).

## Pest and crop water demand IBF levels from return periods; ML model choice — 2026-11-11

### New: `Data_Processing_Manipulation/Pest_Risk_Return_Periods.ipynb`
- Runs the pest models (copied unchanged from `Pest_Disease_Risk_Estimation`) on the daily hindcast
  (`files.hindcast_daily_nc`, 1981–2025) and fits return periods and IBF thresholds: Be Aware / High Risk /
  Extreme Risk = weekly risk reached once in 2 / 5 / 20 seasons, trend-adjusted to `season.year`.
- Standard SETTINGS cell; hindcast, planting dates, reference period and forecast year come from
  `config.yaml`. Outputs in `outputs/Data_Processing_Manipulation/Pest_Return_Periods/`; the threshold files
  are now `pest_ibf_thresholds_from_return_periods.csv` and `pest_ibf_thresholds_gridded.nc` (`pest_`
  prefix, as crop water demand will have its own), plus `pest_ibf_thresholds_check.csv` and
  `pest_ibf_thresholds_gridded_summary.csv`.
- Adds `Machakos County` and `Makueni County` units next to `STUDY AREA` and the sub-counties, so a
  single-county pest run has study-area levels for its county.

### `Pest_Disease_Risk_Estimation`
- `pest_risk.level_source: return_periods` (default) classes risk with those thresholds: maps and `pct_*`
  columns with each grid cell's levels, sub-county rows and heatmap with the sub-county's levels, study-area
  rows and aphid actions with the study-area (or county) levels. A value is at a level when it is ≥ the level.
- Stops if the thresholds are missing or were fitted for another year, reference planting date, model or
  sub-county. Legends name the hindcast; the CSV gets `level_be_aware`, `level_high_risk`, `level_extreme_risk`.
- Output folders get `_RP` with return-period levels. `level_source: fixed` gives the previous outputs.
- **Interim limitation:** thresholds from the ECMWF SEAS5 hindcast are applied to the WRF forecast until a WRF
  hindcast is available (then change `files.hindcast_daily_nc` and `return_periods.hindcast_name`).

### New: `Data_Processing_Manipulation/Crop_Water_Demand_Return_Periods.ipynb`
- Runs the FAO-56 bean water model (copied unchanged from `Crop_Water_Demand_WRF_FAO56`) on the same hindcast
  and fits, per scenario, window (week, stage, season), area unit and grid cell, the WA reached or undercut once
  in 2 / 5 / 20 seasons (dry levels) and reached or exceeded once in 5 / 20 seasons (wet flags).
- Standard SETTINGS cell; settings from `config.yaml`. Outputs in
  `outputs/Data_Processing_Manipulation/Crop_Water_Demand_Return_Periods/`, with `cwd_wa_levels_gridded.nc` and
  `cwd_wa_levels_area.csv` (`cwd_` prefix). The grid file now records each window's DAP range and the planting
  dates; county units added next to the study area and sub-counties.

### `Crop_Water_Demand_WRF_FAO56`
- `crop_water_demand.level_source: return_periods` (default) classes every weekly, stage and seasonal map cell by
  cell with that scenario's and window's dry levels (Yellow ≤ 1-in-2, Orange ≤ 1-in-5, Red ≤ 1-in-20); CSVs get
  `wet_flag` (1-in-5 / 1-in-20 wet). Windows without levels keep the fixed deficit thresholds, with a note.
- Stops if the levels are missing or fitted for another year or planting dates. Folders end `_FAO56_RP`.
  `level_source: fixed` gives the previous outputs.

### `config.yaml`
- New: `pest_risk.level_source`, `crop_water_demand.level_source`, `return_periods.hindcast_name`,
  `yield_forecast.model`; `files.hindcast_daily_nc`, `pest_return_periods_dir`, `pest_thresholds_csv`,
  `pest_thresholds_grid`, `cwd_return_periods_dir`, `cwd_levels_csv`, `cwd_levels_grid`.
- `files.yield_model` → `files.yield_model_dir`; the model file is `<dir>/<yield_forecast.model>.pkl`.

### `03_Yield_Forecast`
- ML model chosen with `yield_forecast.model` (`rf_tuned`, `xgb_tuned`, `gb_tuned`); titles, the forecast label
  passed to 04 and file names use its label (e.g. `XGB_tuned`; before, always `GB_tuned`).

### Other
- `run_pipeline.sh`: new stages `pest_thresholds` and `water_thresholds` (after `processing`, before the impact
  estimations).
- `environment.yml`: `xgboost` added (needed for `xgb_tuned.pkl`).
- `Data_Processing_Manipulation/README.md`: unresolved Git merge-conflict markers removed (the 10 November
  text kept).
- READMEs updated: root, `data/`, `Data_Processing_Manipulation`, `Pest_Risk_Occurrence`,
  `Crop_Water_Demand_Estimation`, `Yield_Forecasting_and_Impacts`.

## Corrections — 2026-11-10 (results change)

- `ECMWF_Daily_Hindcast_Data_Processing`: accumulated `tp`, `e`, `ssr`, `ssrd` converted to daily values.
- `Ensembling_WRF_Forecast_Data`: ensemble keeps every member's variables (T2MAX/T2MIN from the ensemble);
  `ie` and `ssrd` converted to ERA5 units. `Convert_WRF_…` handles older files in W/m².
- `02_Hazard_Exposure_SPI`: SPI classes identical to `Hazard_Information`; charts use cropland and the action-level
  cut-offs. `04`: impact score on a fixed scale. `05`: Moderate Gain counted; population density converted to people.
- Details: `Data_Processing_Manipulation/README.md` and `Yield_Forecasting_and_Impacts/README.md`,
  "Changes on 10 November 2026".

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
