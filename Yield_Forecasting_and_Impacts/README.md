# Yield forecasting and impacts — main IBF pipeline

This is where the impact chain comes together: **hazard** (SPI forecast) × **exposure** (cropland,
rural population) → **impact** (bean yield change, cropland and people affected) → **action levels**
and recommended anticipatory actions per sub-county.

Run the notebooks in order. Each hands its results to the next through
`outputs/Yield_Forecasting_and_Impacts/pipeline_outputs/`.

```
01 Study area ─► 02 SPI exposure
              └► 03 Yield forecast ─► 04 Yield impact ─► 05 Population affected
```

Before running: the SPI raster (`Hazard_Information`), cropland and population layers
(`Exposure_Information`), the WRF ML table (`Data_Processing_Manipulation`) and, for the statistical
option, Part 2 of `Statistical_Bean_Forecasting_Socio-economic`.

---

## 01 · Study area setup

Sets the county for the whole pipeline (`study_area.county` in `config.yaml`: Machakos, Makueni or
both). It loads the sub-county boundaries, fixes names (`?7` → Mavoko, Machakos Town → Machakos) and
computes centroids in UTM 36S.

**Outputs:** `pipeline_outputs/run_config.json` (county, sub-county list, tags), which 02–05 read, and
`pipeline_outputs/<county>_subcounties.gpkg`.

---

## 02 · Hazard exposure (SPI)

*How much cropland in each sub-county falls under each forecast dry or wet class?*

**Method**
1. Classify the continuous SPI forecast raster into 8 classes. These are the same ICPAC localised
   thresholds and the same 8 map classes as `Hazard_Information/Climate_Forecast_and_SPI_Information.ipynb`,
   so a pixel gets the same class in both. Each class includes its upper bound (SPI −0.84 is Severe
   Drought; SPI +2.00 is Very Wet).

   | Class | SPI range | Hazard_Information classes merged |
   |---|---|---|
   | 5 Extreme Drought | ≤ −1.50 | Extreme + Exceptional Drought |
   | 4 Severe Drought | −1.50 to −0.84 | |
   | 3 Moderate Drought | −0.84 to −0.43 | |
   | 2 Mild Drought | −0.43 to −0.09 | |
   | 1 Near Normal | −0.09 to +0.43 | Near Normal + Near Normal Wet |
   | 6 Moderately Wet | +0.43 to +1.50 | Slightly Wet + Moderately Wet |
   | 7 Very Wet | +1.50 to +2.00 | |
   | 8 Extremely Wet | > +2.00 | |

   Pixels with the raster's NoData value are left unclassified.

2. Area of each class per sub-county (ha).
3. Overlay the maize & beans cropland: cropland area in each class per sub-county.
4. **Critical exposure:** dry = Severe + Extreme Drought; wet = Moderately + Very + Extremely Wet, each
   as % of the sub-county's cropland.
5. **IBF action level** from the critical share, separately for dry and wet:

   | % of cropland critically exposed | Action level |
   |---|---|
   | ≥ 60 % | CRITICAL — activate now |
   | 30–60 % | HIGH — prepare activation |
   | 10–30 % | MEDIUM — enhanced monitoring |
   | < 10 % | LOW — routine monitoring |

6. **Charts:** a stacked bar of the 8 classes as % of each sub-county's cropland, and critical dry and
   wet exposure charts showing the critical share used for the action level. In the critical charts the
   bar colour is the sub-county's action level, and the dashed lines mark the 60 / 30 / 10 % cut-offs.
   All three use the same cropland values as the action levels, profiles and maps, and show N
   (sub-counties).
7. Sub-county profiles, maps, readiness tables and recommended dry and wet actions.

**Outputs:** `spi_hazard_classes.tif`, stacked class charts, critical dry and wet exposure charts, the
regional summary, sub-county profiles, cropland % maps, and
`pipeline_outputs/<county>_cropland_SPI_exposure.csv`.

---

## 03 · Seasonal yield forecast

*What bean yield (t/ha) is expected in each sub-county this season?*

**Two options** (`yield_forecast.prediction_source` in `config.yaml`):

- **ML** (default): the tuned machine-learning model chosen with `yield_forecast.model`: `rf_tuned`
  (random forest), `xgb_tuned` (XGBoost) or `gb_tuned` (gradient boosting), read from
  `data/models/<model>.pkl` (trained outside this repository), predicts a seasonal yield from each forecast day's weather at the sub-county centroid. The
  mean over the season's days is the forecast. The SD, minimum and maximum show how stable the estimate
  is. The features are taken from the model itself, so column order cannot be mixed up. Titles and file
  names carry the model's label (e.g. `XGB_tuned`).
- **STATISTICAL:** takes the forecast-scenario yield from Part 2 of the statistical model, with the dry
  and wet scenarios as the low–high range.

Both give the same table: `Sub_County, GB_Predictions, pred_sd, pred_min, pred_max, n_days`.

**Outputs:** forecast distribution figure, forecast map, and `pipeline_outputs/<county>_seasonal_forecast.csv`.

---

## 04 · Yield impact assessment

*How different is the forecast from a normal year, where is the cropland affected, and what should be
done?*

**Method**
1. **Normal yield** = mean observed short-rains bean yield per sub-county, **2010–2023**.
2. **% yield change** = (forecast − normal) / normal × 100.
3. **Yield-change category** with sub-county bands. A loss smaller than the Slight band still counts as
   Slight Loss; a gain smaller than it is Near Normal.

   | Sub-county | Slight | Moderate | High |
   |---|---|---|---|
   | Machakos sub-counties (all 8) | 5–25 % | 25–50 % | ≥ 50 % |
   | Kibwezi East, Kibwezi West | 0–30 % | 30–50 % | ≥ 50 % |
   | Makueni, Kilome, Kaiti, Mbooni | 0–25 % | 25–50 % | ≥ 50 % |

4. **Cropland affected:** sub-county yield change clipped to the cropland polygons; area (ha) per
   category in a projected CRS.
5. **Impact matrix:** severity × exposure.

   | Category | Severity score |
   |---|---|
   | High Loss | 4 |
   | Moderate Loss | 3 |
   | Slight Loss | 2 |
   | Slight Gain | 1 |
   | Moderate Gain, High Gain, Near Normal | 0 |

   **Impact score** = severity × cropland area (ha), as a % of a fixed maximum: High Loss (4) on the
   largest sub-county cropland area in Machakos and Makueni (both counties are always used, whatever
   county is selected).

   Impact score = severity × cropland area ÷ (4 × largest sub-county cropland area) × 100

   The maximum does not depend on the forecast or on the county selected, so a score means the same in
   every run, and comparing seasons is valid. A sub-county reaches 100 only with a High Loss on the
   largest cropland area. A Slight Gain can reach at most 25, and only in the sub-county with the largest
   cropland. The notebook prints the reference sub-county and area, and checks that the run's cropland
   areas match the reference areas.

   | Impact score | Level | Recommended actions (summary) |
   |---|---|---|
   | ≥ 75 | Extreme — immediate action | activate the anticipatory action protocol, cash transfers, drought-tolerant seed, inputs, community sensitisation |
   | 50–75 | Severe — activate action | pre-position resources, vulnerability assessment, engage local authorities, activate early warning, identify vulnerable households |
   | 25–50 | Moderate — be alert and ready | enhanced monitoring, update contingency plans, farmer advisories, climate-smart practices |
   | < 25 | Low — keep monitoring | routine monitoring, document good practice |

**Outputs:** mean yield chart, % change and category maps (all land and cropland only), impact table,
priority areas table, IBF summary, impact analysis panels, `<county>_IBF_action_table.csv` and its
visual, and `pipeline_outputs/<county>_yield_change_cropland.pkl` for 05.

---

## 05 · Population affected

*How many people live on the cropland where yields are expected to change?*

**Method**
1. Take the cropland yield-change layer from 04. Keep every yield-change category (High, Moderate and
   Slight Loss; Slight, Moderate and High Gain) except **Near Normal**, which means no significant change.
2. **Population density to people:** both population rasters hold density (people/km², ~1 km pixels).
   Each pixel is converted to a number of people: density × the pixel's area in km². For a geographic
   raster the area is computed for each row, since it changes with latitude (~0.86 km² here).
3. **People affected** = sum of rural people over that cropland, per sub-county and per category.
4. **Total population** = sum of people from the full population raster over the sub-county's cropland.
5. **% affected** = people affected ÷ total population × 100.

**Outputs:** population affected bar chart, stacked bar, category distribution, IBF dashboard.

---

## GeoTIFFs for the dashboard

Each map PNG has a GeoTIFF of its values in a `geotiff/` folder next to it, same name, one band per panel
(conventions and class codes: root `README.md`, "Dashboard layers"). 02: the cropland % maps per SPI class (each class, all 8 classes = 8 bands, manuscript panels a–e = 5 bands), % of sub-county cropland. 03: forecast yield (t/ha) per sub-county. 04: % yield change per sub-county; the two panels of `yield_change_panels` as `_a_pct_change` and `_b_category` (different value types); the cropland category map (codes 1 High Loss … 7 High Gain), cropland maps at 0.001°. 05 has charts only.

## Settings

| Item | Where |
|---|---|
| County | `study_area.county` in `config.yaml` (applied by 01) |
| SPI raster, cropland, population, WRF ML table, statistical prediction | `files.spi_continuous`, `cropland_shp`, `rural_population`, `population_clipped`, `wrf_ml_csv`, `statistical_prediction` — read from the producing modules |
| ML model, observed yields | `yield_forecast.model` (`rf_tuned` / `xgb_tuned` / `gb_tuned`) in `files.yield_model_dir`; `files.yields` |
| ML or statistical | `yield_forecast.prediction_source` |
| Class thresholds, action levels, severity scores, yield-change bands | in the notebooks |

Run: `./run_pipeline.sh yield`, or open 01 → 05 in order.

## Limitations and things to check

- 04 and Part 2 of the statistical model use slightly different yield-change bands for Makueni
  sub-counties (e.g. 25 % vs 26 %).
- The ML model predicts nearly the same value every day (SD ≈ 0 for several sub-counties), so the
  forecast mainly reflects location rather than the season's weather. Check the model's skill on
  held-out years.
- Mavoko appears twice in the shapefile, so its forecast averages two centroids over 184 rows.
- The normal yield uses 2010–2023, while the statistical model trains on the years in
  `statistical_model`.

## Changes on 10 November 2026 (results change)

| Notebook | Change | Effect on results |
|---|---|---|
| 02 | SPI classes now use the `Hazard_Information` thresholds (table above) | More cropland is classed as Severe and Extreme Drought (now SPI ≤ −0.84 rather than ≤ −1.50), so the critical dry share and dry action levels rise. Near Normal is narrower, and Moderately Wet starts at +0.43 |
| 02 | Critical dry and wet charts: bars show the cropland share used for the action level, coloured by that level, with lines at 60 / 30 / 10 % | Each bar's colour now matches the sub-county's action level. The wet chart now shows Moderately + Very + Extremely Wet, the share used for the wet action level (before: Very + Extremely Wet, on the whole sub-county area). The two charts now come after the action-level cell |
| 02 | Stacked bar chart of the 8 classes now uses % of cropland (before: % of the whole sub-county area, although the axis said cropland); moved after the action-level cell | The chart now agrees with the action levels, profiles and maps |
| 04 | Impact score on a fixed scale (see 04, step 5) | Scores are lower unless a sub-county has a large loss on a large cropland area. The top sub-county is no longer always 100 / Extreme |
| 05 | Moderate Gain counted as affected; Near Normal still not | Sub-counties with a Moderate Gain now appear in the tables and charts |
| 05 | Population density converted to people before summing | People affected and total population are about 14 % lower (pixels are ~0.86 km²). % affected is almost unchanged, since both are converted |

Re-run 02, then 04 and 05 (03 is unchanged) before using the outputs. The saved outputs in the notebooks
are from before these changes.

