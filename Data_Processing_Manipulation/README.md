# Data processing and manipulation

These notebooks turn gridded climate data into the tables and files the other modules use: one row
per sub-county per day.

| Notebook | Turns | Into | Used by |
|---|---|---|---|
| `ECMWF_Data_Download.ipynb` | Copernicus CDS requests | ECMWF SEAS5 hindcast NetCDF files | hindcast processing |
| `ECMWF_Daily_Hindcast_Data_Processing.ipynb` | ECMWF hindcast files (51 members) | daily weather per sub-county, past years | statistical yield model (training) |
| `Convert_WRF_Ensembled_Forecast_data_to_sub-county_csv.ipynb` | WRF seasonal forecast (gridded) | daily forecast weather per sub-county | yield forecasts (`03`, Part 2) |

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
   evaporation sign flipped to the ERA5 convention. Wind speed is computed from u and v.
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

## Things to check before relying on these tables

These were found while documenting the code. They are not changed, because changing them would change
results.

1. **ECMWF accumulated variables are not converted to daily values.** In SEAS5, `tp`, `e`, `ssr` and `ssrd`
   are totals accumulated since the forecast start. The hindcast notebook converts units but does not
   difference consecutive days. The saved output shows this: `ssr` rises 16 → 30 → 46 → 62 MJ/m² over
   the first four days. Differencing day to day (as `cumulative_to_daily` does in the crop water notebook)
   would give daily values.
2. **Two WRF variables are not in the units their labels say.** In the 2026 file, evaporation `ie` is
   stored in W/m² (it appears to be latent heat flux) and downward radiation `ssrd` in W/m². Neither matched a conversion rule, so the
   CSVs carry `ie` ≈ −88 (labelled mm/day) and `ssrd` ≈ 310 (labelled MJ/m²). The notebook's own check
   printed `ssr/ssrd = 0.07 — radiation units still look wrong`. Converting W/m² to MJ/m²/day is × 0.0864;
   converting latent heat flux to mm/day is ÷ 28.4.
3. **Mavoko appears twice in the shapefile**, so the statistical and ML CSVs have 1,380 rows instead of
   1,288 (Mavoko twice per day). See the main README.
