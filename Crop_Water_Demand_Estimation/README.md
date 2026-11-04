# Crop water demand estimation — beans

**Notebook:** `Crop_Water_Demand_WRF_FAO56.ipynb`

**Place in the IBF chain:** impact estimation. It translates the forecast weather (hazard) into a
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

**Why relative deficit and not mm/day:** bean water demand roughly triples between the initial and
mid-season stages. A fixed mm/day threshold would under-warn early and over-warn at flowering, so
the class is set by the share of the crop's demand that is not met.

**Processing:** the WRF forecast is cut to the study area, interpolated from ~0.25° to 0.01° (linear),
and clipped to the sub-county boundaries. Interpolation smooths the maps but adds no information.

## How to read the outputs

| Colour | Meaning | Relative deficit D (share of demand not met) |
|---|---|---|
| 🟩 Green — Well watered | crop needs essentially met | D ≤ yellow cut-off |
| 🟨 Yellow — Mild stress | small shortfall | yellow < D ≤ orange |
| 🟧 Orange — Moderate deficit | yield likely reduced | orange < D ≤ red |
| 🟥 Red — Severe deficit | large yield loss likely | D > red cut-off |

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

In `outputs/Crop_Water_Demand_Estimation/<county>_IBF_Beans_water_demand_scenario_<1|2>_FAO56/`:

| Folder | Contents |
|---|---|
| `seasonal/` | season-mean WA map, IBF map, `seasonal_ibf.csv` |
| `stage_products/` | WA and IBF maps per crop stage, 4-panel maps for all stages, CSV per stage |
| `weekly_stage_fixed/` | WA and IBF map for each 7-day week from planting, labelled with its crop stage, and CSVs |

Scenario 1 also produces WA time series.

## Inputs and settings

| Item | Where |
|---|---|
| WRF daily forecast (`t2m`, `mx2t24`, `mn2t24`, `tp`) | `files.wrf` in `config.yaml` |
| Sub-county shapefile | `files.subcounty_shp` |
| County, season year, season start/end | `study_area.county`, `season` |
| Planting dates, scenarios to run | `crop_calendar.planting_s1`, `planting_s2`, `run_scenario` |
| Stage lengths, Kc, deficit cut-offs, PE fraction | in the notebook (method parameters) |

Run: `./run_pipeline.sh water`, or open the notebook and run all cells. Needs only the WRF file and the
shapefile.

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
- Validate the deficit cut-offs against observed sub-county bean yields before using them as triggers.

## References

- Allen R.G., Pereira L.S., Raes D., Smith M. (1998). *Crop evapotranspiration*. FAO Irrigation and Drainage Paper 56.
- Doorenbos J., Kassam A.H. (1979). *Yield response to water*. FAO Irrigation and Drainage Paper 33.
- Hargreaves G.H., Samani Z.A. (1985). Reference crop evapotranspiration from temperature. *Applied Engineering in Agriculture* 1(2).
