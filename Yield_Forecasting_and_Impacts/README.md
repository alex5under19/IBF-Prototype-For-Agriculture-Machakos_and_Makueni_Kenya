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
1. Classify the continuous SPI forecast raster into 8 classes:

   | Class | SPI range |
   |---|---|
   | 5 Extreme Drought | ≤ −2.00 |
   | 4 Severe Drought | −2.00 to −1.50 |
   | 3 Moderate Drought | −1.50 to −0.84 |
   | 2 Mild Drought | −0.84 to −0.43 |
   | 1 Near Normal | −0.43 to +0.84 |
   | 6 Moderately Wet | +0.84 to +1.50 |
   | 7 Very Wet | +1.50 to +2.00 |
   | 8 Extremely Wet | ≥ +2.00 |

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

6. Sub-county profiles, maps, readiness tables and recommended dry and wet actions.

**Outputs:** `spi_hazard_classes.tif`, stacked class charts, critical dry and wet exposure charts, the
regional summary, sub-county profiles, cropland % maps, and
`pipeline_outputs/<county>_cropland_SPI_exposure.csv`.

---

## 03 · Seasonal yield forecast

*What bean yield (t/ha) is expected in each sub-county this season?*

**Two options** (`yield_forecast.prediction_source` in `config.yaml`):

- **ML** (default): the tuned machine-learning model (`rf_tuned.pkl`, random forest; trained outside this
  repository) predicts a seasonal yield from each forecast day's weather at the sub-county centroid. The
  mean over the season's days is the forecast. The SD, minimum and maximum show how stable the estimate
  is. The features are taken from the model itself, so column order cannot be mixed up.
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

   Impact score = severity × cropland area (ha), rescaled so the highest sub-county = 100.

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
1. Take the cropland yield-change layer from 04. Keep the categories High Loss, Moderate Loss, Slight
   Loss, Slight Gain and High Gain.
2. **People affected** = sum of the rural population raster over that cropland, per sub-county and per
   category.
3. **Total population** = sum of the full population raster over the sub-county's cropland.
4. **% affected** = people affected ÷ total population × 100.

**Outputs:** population affected bar chart, stacked bar, category distribution, IBF dashboard.

---

## Settings

| Item | Where |
|---|---|
| County | `study_area.county` in `config.yaml` (applied by 01) |
| SPI raster, cropland, population, WRF ML table, statistical prediction | `files.spi_continuous`, `cropland_shp`, `rural_population`, `population_clipped`, `wrf_ml_csv`, `statistical_prediction` — read from the producing modules |
| ML model, observed yields | `files.yield_model`, `files.yields` |
| ML or statistical | `yield_forecast.prediction_source` |
| Class thresholds, action levels, severity scores, yield-change bands | in the notebooks |

Run: `./run_pipeline.sh yield`, or open 01 → 05 in order.

## Limitations and things to check

- **SPI class names differ from the hazard notebook.** The same SPI value can carry a different name in
  02 and in `Hazard_Information`. For example, SPI −1.0 is "Moderate Drought" here but "Severe Drought"
  there, and −1.7 is "Severe" here but "Extreme" there. Align the two before both appear in one bulletin.
- In 02, the bar-chart colours use 75 / 50 / 25 % cut-offs while the action levels use 60 / 30 / 10 %.
- **The impact score is relative to the worst sub-county in the run.** The top sub-county always scores
  100 and is labelled "Extreme", even if its change is only a Slight Gain or Slight Loss. Read the level
  together with the yield-change category.
- 04 and Part 2 of the statistical model use slightly different yield-change bands for Makueni
  sub-counties (e.g. 25 % vs 26 %).
- 05 counts Slight and High Gain areas as "affected" but not Moderate Gain or Near Normal.
- 05 sums population density values; with ~1 km pixels this approximates people (see
  `Exposure_Information/README.md`).
- The ML model predicts nearly the same value every day (SD ≈ 0 for several sub-counties), so the
  forecast mainly reflects location rather than the season's weather. Check the model's skill on
  held-out years.
- Mavoko appears twice in the shapefile, so its forecast averages two centroids over 184 rows.
- The normal yield uses 2010–2023, while the statistical model trains on the years in
  `statistical_model`.
