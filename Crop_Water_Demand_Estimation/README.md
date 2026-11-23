# Crop water demand estimation: beans

**Notebook:** `Crop_Water_Demand_WRF_FAO56.ipynb`

**Place in the IBF chain:** impact estimation. It translates the forecast weather (hazard/water availability) into a
likely impact on crops or land, expressed as IBF levels.

## What it answers

*Will the forecast rainfall meet the water needs of a bean crop planted on a given date, stage by stage
and week by week?* The result is an IBF colour (green / yellow / orange / red) for every ~1 km grid cell,
crop stage and week, for two planting dates. Agro-met advisories can use it to advise on planting
dates, supplementary irrigation and water harvesting.

## Method

The method follows FAO Irrigation and Drainage Paper 56 (Allen et al., 1998), applied to the WRF daily
seasonal forecast.

| Step | Calculation | Source |
|---|---|---|
| 1. Extraterrestrial radiation | Ra from latitude and day of year, converted to mm/day (× 0.408) | FAO-56 Eq. 20–25 |
| 2. Reference evapotranspiration | ET₀ = 0.0023 · (T_mean + 17.8) · (T_max − T_min)^0.5 · Ra | FAO-56 Eq. 52 (Hargreaves–Samani, 1985) |
| 3. Growth stages (dry beans) | Initial 15 d · Development 25 d · Mid-season 35 d · Late 20 d (95 days) | FAO-56 Table 11 |
| 4. Crop coefficient | Kc ini 0.40 → Kc mid 1.15 → Kc end 0.35; constant in initial and mid stages, linear in between | FAO-56 Table 12, Eq. 66 |
| 5. Crop water demand | ETc = Kc · ET₀ | FAO-56 Eq. 56 |
| 6. Effective rainfall | PE = 0.8 · rainfall | fixed-percentage method |
| 7. Water availability | WA = PE − ETc (mm/day; negative = deficit) | — |
| 8. Relative deficit | D = −WA / ETc, limited to 0–1 (share of crop need not met) | FAO-33 yield-response basis |

Days are counted from the planting date (days after planting, DAP). WA and ETc are averaged over each
crop stage, each 7-day week from planting, and the whole season, then classified.

**This project uses relative deficit and not mm/day:** This is because bean water demand roughly triples between the initial and
mid-season stages. A fixed mm/day threshold would under-warn early and over-warn at flowering, so
the class is set by the share of the crop's demand that is not met.

**Processing:** the WRF forecast is cut to the study area, interpolated from ~0.25° to 0.01° (linear),
and clipped to the sub-county boundaries. Interpolation smooths the maps but adds no information.

## IBF levels: return periods or fixed thresholds

Set with `crop_water_demand.level_source` in `config.yaml`.

**`return_periods` (default).** The levels come from
`Data_Processing_Manipulation/Crop_Water_Demand_Return_Periods.ipynb`, which runs the same FAO-56 model
on the 1981–2025 hindcast. For every scenario, window (each week, each stage, the season) and grid cell
it fits the window-mean WA of all seasons (generalized logistic, L-moments; a trend where significant)
and gives the WA reached or undercut once in 2, 5 and 20 seasons. A window of the forecast is compared
only with the same window in past seasons, so a negative WA in mid-season (normal at flowering) is not
an alarm by itself.

| Colour | Window-mean WA of the forecast |
|---|---|
| 🟩 Green: Normal | above the 1-in-2 dry level |
| 🟨 Yellow: Be Aware | at or below the 1-in-2 dry level (the median: half of past seasons) |
| 🟧 Orange: High | at or below the 1-in-5 dry level |
| 🟥 Red: Extreme | at or below the 1-in-20 dry level |

- Each forecast grid cell is compared with its own levels (nearest threshold cell on the 0.01° grid).
- The CSVs get `wet_flag`: 1 when WA is at or above the 1-in-5 **wet** level, 2 at 1-in-20 (possible
  waterlogging); 0 otherwise.
- Windows without levels keep the fixed thresholds below, and the notebook prints a note: stages with
  fewer than 7 days inside the season (e.g. the late stage for a 15 Oct planting), or a week that ends
  on 31 Dec (the hindcast ends on 30 Dec).
- The notebook **stops** if the levels file is missing or was fitted for another `season.year` or other
  planting dates. Re-run `Crop_Water_Demand_Return_Periods` (or set `level_source: fixed`).
- Output folders end in `_FAO56_RP`, so fixed and return-period results can sit side by side.

**`fixed`.** The relative-deficit thresholds below, as before.

## How to read the outputs (fixed thresholds)

| Colour | Meaning | Relative deficit D (share of demand not met) |
|---|---|---|
| 🟩 Green: Well watered | crop needs essentially met | D ≤ yellow cut-off |
| 🟨 Yellow: Mild stress | small shortfall | yellow < D ≤ orange |
| 🟧 Orange: Moderate deficit | yield likely reduced | orange < D ≤ red |
| 🟥 Red: Severe deficit | large yield loss likely | D > red cut-off |

Cut-offs by stage. They are tighter at flowering/pod-fill, the most sensitive stage, and looser at
ripening:

| Stage | Yellow | Orange | Red |
|---|---|---|---|
| Initial | 0.10 | 0.30 | 0.55 |
| Development | 0.10 | 0.25 | 0.50 |
| Mid-season (flowering, pod fill) | 0.10 | 0.20 | 0.35 |
| Late (ripening) | 0.15 | 0.35 | 0.60 |
| Whole season | 0.10 | 0.25 | 0.50 |

These are based on FAO-56 (beans are shallow-rooted, depletion fraction p ≈ 0.45) and FAO-33 (yield
response factor Ky ≈ 1.15). They are literature-based starting points, not calibrated triggers.
`CLASSIFICATION_MODE = "absolute"` in the notebook switches back to the earlier mm/day thresholds.

## Outputs

In `outputs/Crop_Water_Demand_Estimation/<county>_IBF_Beans_water_demand_scenario_<1|2>_FAO56/` (`..._FAO56_RP/`
with return-period levels):

| Folder | Contents |
|---|---|
| `seasonal/` | season-mean WA map, IBF map, `seasonal_ibf.csv` |
| `stage_products/` | WA and IBF maps per crop stage, 4-panel maps for all stages, CSV per stage |
| `weekly_stage_fixed/` | WA and IBF map for each 7-day week from planting, labelled with its crop stage, and CSVs |

Scenario 1 also produces WA time series.

## GeoTIFFs for the dashboard

Each map PNG has a GeoTIFF of its values in a `geotiff/` folder next to it, same name, one band per panel
(conventions and class codes: root `README.md`, "Dashboard layers"). Seasonal, stage (each stage and the 4-panel `*_all_stages`, 4 bands) and weekly maps: `seasonal_wa` and `wa_*` files hold water availability (mm/day), `seasonal_ibf` and `ibf_*` files the class codes 1 Red … 4 Green with the colour table. `wet_flag` stays in the CSVs.

## Inputs and settings

| Item | Where |
|---|---|
| WRF daily forecast (`t2m`, `mx2t24`, `mn2t24`, `tp`) | `files.wrf` in `config.yaml` |
| Sub-county shapefile | `files.subcounty_shp` |
| County, season year, season start/end | `study_area.county`, `season` |
| Planting dates, scenarios to run | `crop_calendar.planting_s1`, `planting_s2`, `run_scenario` |
| IBF levels: return periods or fixed | `crop_water_demand.level_source` |
| Return-period WA levels per scenario, window and grid cell | `files.cwd_levels_grid`, written by `Data_Processing_Manipulation/Crop_Water_Demand_Return_Periods` |
| Stage lengths, Kc, deficit cut-offs, PE fraction | in the notebook (method parameters) |

Run: `./run_pipeline.sh water_thresholds water`, or open `Crop_Water_Demand_Return_Periods` then this
notebook. With `level_source: fixed` only the WRF file and the shapefile are needed (`./run_pipeline.sh water`).

## Limitations

- **The season is cut at the end of the forecast** (`season.end`, 31 Dec). A crop planted on 15 Oct
  reaches about day 78 of 95, so the late stage is barely covered. A crop planted on 28 Oct reaches
  about day 65, so mid-season is only partly covered and late stage not at all.
- The rainfall, temperature and water balance inherit the skill of the WRF seasonal forecast.
- There is no soil-water store: each day stands alone, so rain stored in the soil from earlier days is
  not carried forward.
- Hargreaves ET₀ uses temperature only. It can overestimate in humid conditions and underestimate under
  strong wind.
- Effective rainfall of 80 % is a simplification. Heavy storms lose more to runoff.
- **Return-period levels are fitted on the ECMWF SEAS5 hindcast and applied to the WRF forecast**
  (interim, until a WRF hindcast is available). WRF keeps more rainfall extremes than a smoothed 1°
  ensemble mean, so WRF windows may reach the dry and wet levels more often than once in T seasons.
- The **season window** of the levels is one day shorter than the forecast's (hindcast ends 30 Dec).
- **The FAO-56 model is copied** in `Crop_Water_Demand_Return_Periods`. If stage lengths, Kc or the water
  balance change here, change them there too and re-run it.
- Validate the deficit cut-offs and the return-period levels against observed sub-county bean yields
  before using them as triggers.

## References

- Allen R.G., Pereira L.S., Raes D., Smith M. (1998). *Crop evapotranspiration*. FAO Irrigation and Drainage Paper 56.
- Doorenbos J., Kassam A.H. (1979). *Yield response to water*. FAO Irrigation and Drainage Paper 33.
- Hargreaves G.H., Samani Z.A. (1985). Reference crop evapotranspiration from temperature. *Applied Engineering in Agriculture* 1(2).
