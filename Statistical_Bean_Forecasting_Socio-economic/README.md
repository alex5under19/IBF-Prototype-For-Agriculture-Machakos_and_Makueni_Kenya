# Statistical bean yield forecasting with socio-economic data

**Notebooks:** `Yield_Forecasting_Part1_Data_Preparation_EDA.ipynb` → `Yield_Forecasting_Part2_Model_and_Prediction.ipynb`

## What it answers

*How much beans per hectare can each sub-county expect this short-rains (OND) season, compared with
its usual yield? How would that change in a drier or wetter season, or with better or poorer farm
management?*

This is a transparent regression model: every coefficient can be read and checked. It is the
**statistical** alternative to the machine-learning forecast in `Yield_Forecasting_and_Impacts/03`.

## Part 1 — Data preparation and exploratory analysis

**Builds one table: sub-county × year**

| Block | Variables | Source |
|---|---|---|
| Yield (target) | observed OND bean yield (t/ha) | `files.yields` |
| Weather (OND season) | total rainfall, mean soil moisture, number of dry days (< 1 mm), mean T max, T min, dewpoint, soil temperature, mean radiation | daily hindcast table (`files.hindcast_climate_csv`) |
| Farm practices (0/1) | fertilizer, irrigation, pest management, early planting | `files.farm_practices` |
| Socio-economic (census) | % female-headed crop-farming households, % households irrigating, % secondary and % tertiary education, % women with disability | `files.vulnerability_csv` |
| Trend | years since the first year | computed |

Steps: standardise column names → keep the sub-counties present in all four sources → keep Oct–Dec
and the years in `statistical_model` → convert units → sum or average the daily weather to the season
→ merge.

**Exploratory figures 1–7:** yield distribution; yield trend over time; yield by sub-county (with the
share of variance between and within sub-counties); yield against each weather variable (Pearson r);
yield with and without each farm practice (t-test); yield against socio-economic variables; the
correlation matrix. Variance inflation factors (VIF) flag predictors that overlap strongly.

**Output:** `Final_combined_dataset.csv` (input to Part 2) and `<county>_Fig1…Fig7_*.png`.

## Part 2 — Model and prediction

### Model

1. **Weather PCA:** the 8 weather variables are standardised and combined into principal components,
   keeping enough to explain ≥ 85 % of their variance. Each component's sign is set so that positive
   means higher yield. This removes the strong overlap between, for example, T max and soil temperature.
2. **Mundlak within–between split:** each weather component is split into the sub-county's long-run
   mean (*between*: what its climate is usually like) and that year's departure from it (*within*: how
   this season differs).
3. **Pooled OLS regression** of yield on within + between weather components, the 4 farm practices, the
   5 socio-economic variables and the year trend. Standard errors are heteroscedasticity-robust (HC3).
4. **Checks:** R², RMSE, 5-fold cross-validation, VIF after PCA, coefficient signs against expectation,
   diagnostic plots (Fig 8), fitted vs observed per sub-county (Fig 9), and residual RMSE per
   sub-county (used for the forecast intervals).

### Forecast

1. The forecast daily weather (`WRF_daily_data_statistical.csv`) is aggregated to OND, passed through
   the **same** scaling, PCA and Mundlak split as in training, and fed to the model.
2. **Weather scenarios.** Only the first weather component is shifted, using each sub-county's own
   historical distribution:

   | Scenario | First weather component set to |
   |---|---|
   | Forecast | the forecast value (no shift) |
   | Dry | 20th percentile of that sub-county's history |
   | Wet | 80th percentile |
   | Extreme dry | 15th percentile |

3. **Management scenarios:** *Business as usual*, with farm practices at their historical average;
   *Optimal*, with all four practices adopted; *Poor*, with none. The difference shows the yield gain
   that advisories on practices could unlock.
4. **95 % interval** for each prediction, from the sub-county's residual RMSE on a log scale, so the
   interval cannot go below zero.
5. **Comparison with history:** % change = (forecast − historical mean) / historical mean × 100, under
   business-as-usual management.
6. **Yield-change category** per sub-county and scenario (maps below).

### How to read the outputs

**Yield-change categories.** Bands are specific to each sub-county, applied to the absolute % change,
with the direction setting Loss or Gain:

| Sub-county | Slight | Moderate | High |
|---|---|---|---|
| Machakos sub-counties (all 8) | 5–25 % | 25–50 % | ≥ 50 % |
| Kibwezi East, Kibwezi West | 0–31 % | 31–51 % | ≥ 51 % |
| Makueni, Mbooni | 0–26 % | 26–51 % | ≥ 51 % |
| Kaiti | 3–26 % | 26–51 % | ≥ 51 % |
| Kilome | 0–26 % | 26–51 % (loss), 26–50 % (gain) | ≥ 51 % (loss), ≥ 50 % (gain) |

Changes below the Slight band are "No Change". Colours run from dark red (High Loss) through yellow to
dark green (High Gain).

**Main outputs** (in `outputs/Statistical_Bean_Forecasting_Socio-economic/`)

| File | Contents |
|---|---|
| `prediction_<year>_vs_historical.csv` | per sub-county: historical mean, SD, min, max; forecast, dry and wet predictions; difference and % change; county and all-county means. Used by `03` when `prediction_source: STATISTICAL` |
| `prediction_<year>_OND.csv`, `_all_scenarios.csv`, `_pivot_bau.csv`, `_county_summary.csv` | predictions with 95 % intervals by scenario and management |
| `prediction_<year>_management_uplift.csv` | Optimal / BAU / Poor yields and the uplift between them |
| `sc_tercile_shifts_<year>.csv`, `weather_<year>_OND_aggregated.csv` | scenario shifts and forecast weather used |
| `model_betas.json`, `model_metadata.json`, `model_coefficients.csv`, `pca_joint_metadata.csv`, `sub-county_baselines.csv`, `se_data.csv`, `sc_residual_rmse.csv`, `master_dataset_with_pca.csv` | the fitted model, so a new forecast can be made without refitting |
| `<county>_Fig8…fig19_*.png` | diagnostics, predictions, scenarios, management, intervals |
| `<county>_maps_output_pct_yield_change/`, `<county>_maps_output_yield_change_categories/` | % change and category maps per scenario |

## GeoTIFFs for the dashboard

Each map PNG has a GeoTIFF of its values in a `geotiff/` folder next to it, same name, one band per panel
(conventions and class codes: root `README.md`, "Dashboard layers"). Part 2: the 3-panel prediction maps (predicted yield, difference and % change vs historical; bands = Forecast, Dry, Wet scenario) and the yield-change category maps (codes 1 High Loss … 7 High Gain; the combined figure has one band per scenario). Part 1 has charts only.

## Inputs and settings

| Item | Where |
|---|---|
| Yields, farm practices, hindcast weather, vulnerability | `files.yields`, `files.farm_practices`, `files.hindcast_climate_csv`, `files.vulnerability_csv` in `config.yaml` |
| Forecast weather | `files.wrf_statistical_csv` (from Data_Processing_Manipulation) |
| Training years | `statistical_model.year_min`, `year_max` |
| Forecast year | `season.year` |
| County shown in figures | `county_overrides` (currently Makueni). The model always uses all 14 sub-counties |
| PCA variance target, scenario percentiles, category bands | in the notebooks |

Run: `./run_pipeline.sh statistical` (Part 1 then Part 2). Part 2 needs the WRF conversion in
`Data_Processing_Manipulation` first.

## Limitations and things to check

- **Scenario percentiles:** the code uses the 20th / 80th / 15th percentiles, but the printed messages
  and header text describe the dry and wet scenarios as the 33rd / 67th. Check which is intended.
- **Units:** Part 1 and Part 2 divide `tp`, `ssrd` and `vsw` by 100. Check this against the units in the
  climate tables (see `Data_Processing_Manipulation/README.md`, "Things to check"). The same division is
  applied in training and forecasting, so it must match both sources.
- **Training weather is ECMWF hindcast; forecast weather is WRF.** Differences in bias between the two
  models pass straight into the forecast.
- Yields are sub-county statistics. Year-to-year errors in them limit what the model can explain.
- Census socio-economic values are constant over time, so they explain differences between
  sub-counties, not between years.
- The hindcast climate and vulnerability inputs are not yet linked to their producer notebooks (see the
  main README, "Handoffs to finish").
