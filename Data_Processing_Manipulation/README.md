# Data processing and manipulation

These notebooks turn raw model output into the files and tables the other modules use. They are the
first step of every run.

| Notebook | Turns | Into | Used by |
|---|---|---|---|
| `Ensembling_WRF_Forecast_Data.ipynb` | raw 6-hourly WRF runs (lagged members) | one daily ensemble-mean forecast file with ERA5 variable names (`files.wrf`) | **every forecast notebook**: WRF conversion, hazard/SPI, crop water demand, pest risk, flash floods |
| `ECMWF_Data_Download.ipynb` | Copernicus CDS requests | ECMWF SEAS5 hindcast NetCDF files | hindcast processing before models training |
| `ECMWF_Daily_Hindcast_Data_Processing.ipynb` | ECMWF hindcast files (51 members) | daily weather per sub-county, past years | ML and statistical yield model (training, validation and testing) |
| `Convert_WRF_Ensembled_Forecast_data_to_sub-county_csv.ipynb` | WRF seasonal forecast (gridded) | daily forecast weather per sub-county | yield forecasts (`03`, Part 2) |

**Run order:** `Ensembling_WRF_Forecast_Data` → `Convert_WRF_Ensembled_Forecast_data_to_sub-county_csv`.
The ECMWF download → hindcast processing pair is independent and only needed to (re)build the training
data for the statistical and machine learning models.

## 0. `Ensembling_WRF_Forecast_Data.ipynb`: building the WRF seasonal forecast file

ICPAC runs WRF several times for each GHACOF, each run starting a day or a few hours apart (a **lagged
ensemble**, e.g. 6 members started 2–6 August 2026). This notebook turns those runs into the single daily
forecast file that the rest of the pipeline reads.

**Stage 1: each member to daily values** (runs once per member; existing daily files are kept unless
`OVERWRITE = True`)
1. Find the members under `files.wrf_members_root` (`<member>/WRFRUN/wrfout_d01_*`).
2. Check each member's 6-hourly time steps. Members with gaps or duplicated steps are dropped.
3. Convert 4 steps (6-hourly) into one day:
   - **daily means** for temperature, humidity, wind, pressure, fluxes, radiation, soil moisture and
     temperature (4 layers), vegetation, albedo, and similar variables
   - **daily rainfall** = RAINC + RAINNC (+ RAINSH and bucket counters), differenced from the cumulative
     total, with the last value of the previous file carried forward so the first day of each file covers
     a full 24 h
   - **runoff** (`SFROFF`, `UDROFF`) differenced the same way, because these are cumulative counters
   - **T2MAX / T2MIN** copied from the member's `wrfdaily` files, which record extremes at every model
     time step. The date offset is matched automatically.
4. Write `<member>_daily.nc` to `files.wrf_daily_members_dir`.

**Stage 2: ensemble mean**
1. Select members (`wrf_ensemble.n_members`, `member_order`: latest / earliest / spread).
2. Keep only the days present in **every** selected member (lagged starts), optionally limited to
<<<<<<< HEAD
   `day_start`:`day_end`.
3. Average each variable across members, ignoring missing values. The number of members N is written to
   the file and printed.
=======
   `day_start`–`day_end`.
3. Average each variable across members, ignoring missing values. Every variable found in **any** member
   is averaged over the members that have it, so T2MAX/T2MIN are kept even when one member has no
   `wrfdaily` files. The number of members N is written to the file for each variable and printed.
>>>>>>> Improved notebook:improved_data_processing and other scripts, read.me
4. Write `files.wrf_ensemble_mean`. For 2026: N = 6 members, 149 common days, 7 Aug 2026 – 2 Jan 2027.

**Checks:** rainfall must be ≥ 0, daily totals must add up to the cumulative total, and variables that
climb all season (an accumulated counter averaged by mistake), integer codes, negative runoff and
isolated extreme rainfall are flagged.

**Adding ERA5-equivalent variables** to the ensemble file:

| Variable | How it is computed |
|---|---|
| `d2m` dewpoint (K) | from ensemble `Q2` and `PSFC`, Magnus formula |
| `mx2t24`, `mn2t24` (K) | ensemble-mean `T2MAX` / `T2MIN` from Stage 2, on the same days as every other variable. Only if they are missing does the notebook fall back to the single-run `wrfdaily` files in `files.wrf_extra_vars_dir`, with a warning |
| `ssr` net shortwave (J/m²) | ensemble `SWDOWN` × (1 − ensemble `ALBEDO`) × 86,400, both from Stage 2. Fallback for `ALBEDO`: the single-run `wrfout` files |

**Renaming to ERA5 names:** a new file `files.wrf` is written with ERA5-style names, while the input is
kept. The WRF `Times` text becomes a standard numeric `time` coordinate, so xarray reads it as dates.
Two variables are also converted to ERA5 units, because WRF stores them as daily-mean fluxes (W/m²):

| WRF | ERA5 name | Conversion | Units in `files.wrf` |
|---|---|---|---|
| `LH` latent heat flux | `ie` | × 86,400 s ÷ 2.45×10⁶ J/kg ÷ 1,000, sign reversed | m of water per day, negative = evaporation (ERA5 `e`) |
| `SWDOWN` | `ssrd` | × 86,400 s | J/m² per day |

All other variables keep their WRF units.

| WRF | ERA5 name | | WRF | ERA5 name |
|---|---|---|---|---|
| T2 | t2m | | SMOIS | swvl |
| RAINFALL | tp | | TSLB | stl |
| U10 / V10 | u10 / v10 | | SWDOWN | ssrd |
| PSFC | sp | | LH | ie |
| Q2 | q2 | | HFX | ishf |
| XLAT / XLONG | latitude / longitude | | SFROFF / UDROFF | ro / ssro |

**Settings** (`config.yaml`): `wrf_ensemble.cof`, `n_members`, `member_order`, `day_start`, `day_end`;
paths `files.wrf_members_root`, `wrf_extra_vars_dir`, `wrf_daily_members_dir`, `wrf_ensemble_mean`, `wrf`.
Variable lists, time steps per day and compression stay in the notebook.

**Run:** `./run_pipeline.sh ensemble`. This is not part of the default run, because it needs the raw WRF
runs. Run it once per season, before everything else.

## 1. `ECMWF_Data_Download.ipynb`

Downloads ECMWF SEAS5 (system 51) seasonal hindcasts for the area 5°N–5°S, 33°E–42°E (Kenya):

| Request | Details |
|---|---|
| Daily single levels (`seasonal-original-single-levels`) | 12 variables: rainfall, 10 m wind (u, v), 2 m dewpoint, 2 m temperature, evaporation, max/min 2 m temperature, soil temperature level 1, net and downward solar radiation, soil moisture. Forecasts starting 1 September, 1981–2025, lead days 1–120. One file per variable |
| Monthly pressure level (`seasonal-monthly-pressure-levels`) | specific humidity at 850 hPa. Starts Sep–Dec, 1981–2023, lead months 1–4, ensemble mean and monthly mean |

Files go to `data/ecmwf/`; the monthly humidity file goes to `data/ecmwf/pressure_levels/`.
Needs a CDS account and `~/.cdsapirc` (see main README). Downloads can take many hours, so it is not part
of the default `run_pipeline.sh` run; use `./run_pipeline.sh download`.

## 2. `ECMWF_Daily_Hindcast_Data_Processing.ipynb`

**Method**
1. Open all daily files in `data/ecmwf/` and **average the 51 ensemble members**.
   - **Accumulated variables to daily values.** In SEAS5, `tp`, `e`, `ssr` and `ssrd` are totals since the
     forecast start (1 September). They are differenced along the lead time, within each start date, so
     each day holds that day's total; the first lead time (0–24 h) is already a one-day total. Negative
     rainfall from data packing is set to 0.
2. Build a daily date axis: valid date = forecast start + lead time. Where start dates overlap, the
   first occurrence of each date is kept.
3. Keep the season months and years in `config.yaml` → `hindcast`.
4. Convert units:

   | Variable | From | To |
   |---|---|---|
   | `tp` rainfall, `e` evaporation | m | mm |
   | `t2m`, `mx2t24`, `mn2t24`, `d2m`, `stl1` | K | °C |
   | `ssr`, `ssrd` radiation | J/m² | MJ/m² |
   | `vsw` soil moisture | m³/m³ | % |
   | `u10`, `v10`, new `wind_speed` | m/s | km/h |

5. Interpolate from 1° to **0.01°** over the study area (linear), and clip to the county boundary.
6. Assign each 0.01° point to the sub-county it falls in; average every variable per sub-county and day.

**Output** (in `outputs/Data_Processing_Manipulation/`): `Final_sub_county_daily_hindcast_data_<start>_<end>.csv`,
with columns `Sub_County, time, tp, t2m, u10, d2m, e, mn2t24, mx2t24, wind_speed, ssr, ssrd, stl1, vsw, v10, z`.

## 3. `Convert_WRF_Ensembled_Forecast_data_to_sub-county_csv.ipynb`

**Method**
1. Open the WRF daily ensemble-mean forecast (ERA5 variable names). Its 2-D latitude/longitude grid is
   converted to 1-D, and the notebook stops if the grid is curvilinear.
2. Keep the forecast window (`season.start`–`season.end` of `season.year`).
3. **Check units by their values**, converting only what is still in raw units: K → °C, m → mm,
   J/m² → MJ/m², downward radiation from per-second to per-day if it looks ~86,400× too small, and the
   evaporation sign flipped to the ERA5 convention. Wind speed is computed from u and v. A WRF file made
   before 10 Nov 2026 still has `ie` and `ssrd` in W/m²; these are converted too (`ie` × 86,400 ÷ 2.45×10⁶
   → mm/day, `ssrd` × 0.0864 → MJ/m²/day), so old and new files give the same table.
4. Cut a box around the sub-counties (+0.25°) and interpolate from the native ~0.25° grid to **0.05°**,
   so each sub-county is covered by enough cells. The notebook warns if any has fewer than 3.
5. Assign each grid cell to a sub-county once, by spatial join. If a sub-county caught no cell, the
   nearest cell to its centroid is used and flagged in the `source` column.
6. Average every variable per sub-county and day.

**Outputs** (in `outputs/Data_Processing_Manipulation/`)

| File | Layout | Used by |
|---|---|---|
| `Machakos_Makueni_WRF_daily_climate.csv` | all variables, with Date, Year, Month, DOY, source | reference |
| `WRF_daily_data_statistical.csv` | legacy ERA5 names (`e`, `stl1`, `vsw`) to match the hindcast table | Yield_Forecasting_Part2 |
| `WRF_daily_data_ML.csv` | descriptive names (`air_temperature`, `rainfall`, …) plus sub-county centroid longitude/latitude; no date column by default (`ML_INCLUDE_TIME`) | 03_Yield_Forecast |

## Settings

| Item | Where |
|---|---|
| WRF file, ECMWF folder, shapefiles | `files.wrf`, `files.ecmwf_dir`, `files.subcounty_shp`, `files.county_shp` in `config.yaml` |
| Forecast window | `season.year`, `season.start`, `season.end` |
| Hindcast years and months | `hindcast.year_start`, `year_end`, `months` |
| Download years, area, variables; interpolation resolution; unit options | in the notebooks |
<<<<<<< HEAD
=======

## Changes on 10 November 2026 (results change)

Three problems found while documenting the code were fixed. **Outputs differ from earlier runs.**

| Problem | Fix | Notebook |
|---|---|---|
| ECMWF `tp`, `e`, `ssr`, `ssrd` were season-to-date totals, not daily values (e.g. `ssr` rose 16 → 30 → 46 → 62 MJ/m² over the first four days) | Differenced along the lead time within each start date | `ECMWF_Daily_Hindcast_Data_Processing` |
| `mx2t24`, `mn2t24` and `ssr` came from **one** WRF run (started 3 Aug), joined by position, so shifted ~4 days against the ensemble (starts 7 Aug). The ensemble T2MAX/T2MIN was missing because Stage 2 only kept the first member's variables, and that member had no `wrfdaily` files | Stage 2 keeps every variable found in any member. `mx2t24`/`mn2t24` now use the ensemble T2MAX/T2MIN (N = 5 of 6 members in 2026), and `ssr` uses the ensemble ALBEDO, all on the same days. The single-run files are only a fallback | `Ensembling_WRF_Forecast_Data` |
| `ie` (latent heat flux) and `ssrd` stayed in W/m² but were labelled mm/day and MJ/m² (`ie` ≈ −88, `ssrd` ≈ 310; check printed `ssr/ssrd = 0.07`) | Converted to ERA5 units when writing `files.wrf`; the conversion notebook also handles older files still in W/m². Expected now: `ie` ≈ −3 mm/day, `ssrd` ≈ 22 MJ/m²/day, `ssr/ssrd` ≈ 0.8 | `Ensembling_WRF_Forecast_Data`, `Convert_WRF_…` |

**To bring outputs up to date, re-run in this order:**
1. `Ensembling_WRF_Forecast_Data`: Stage 1 is quick (existing member files are kept); Stage 2, the
   added-variables cell and the rename cell rebuild `files.wrf`.
2. `Convert_WRF_Ensembled_Forecast_data_to_sub-county_csv`, then every notebook that reads the WRF file or
   its CSVs (hazard, crop water demand, pest risk, flash floods, `03`, Part 2).
3. `ECMWF_Daily_Hindcast_Data_Processing`, if you use its table.

**What will change downstream:** `mx2t24`/`mn2t24` values and dates (crop water demand ET₀, pest risk),
aflatoxin solar suitability (`ssrd` now in MJ/m²/day), and the ML/statistical CSVs (`evaporation`,
`solar_rad_downwards`, `e`, `ssrd` columns). Check that the ML model in `03` was trained with
`solar_rad_downwards` in MJ/m²/day and `evaporation` in mm/day, since its predictions use these columns.

## Things to check before relying on these tables

1. **Mavoko appears twice in the shapefile**, so the statistical and ML CSVs have 1,380 rows instead of
   1,288 (Mavoko twice per day). See the main README.
2. **Part 1 of the statistical model divides `tp`, `ssrd` and `vsw` by 100.** Check this against the units
   the hindcast table now has (`tp` mm/day, `ssrd` MJ/m²/day, `vsw` %) before linking it to Part 1.
>>>>>>> Improved notebook:improved_data_processing and other scripts, read.me
