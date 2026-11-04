# Pest and disease risk

**Notebook:** `Pest_Disease_Risk_Estimation.ipynb`

**Place in the IBF chain:** impact estimation. It translates the forecast weather (hazard) into a
likely impact on crops or land, expressed as IBF levels.

## What it answers

*In which weeks of the season, and in which sub-counties, does the forecast weather favour fall
armyworm on maize, aphids on beans, and aflatoxin in maize, given the stage the crop will be at?*

Results are given in four IBF risk levels per week, by map and by sub-county. Aphids also get
stage-specific actions for extension messages.

## Method

For every day and ~1 km grid cell from the planting date:

```
risk = crop-stage vulnerability × Σ (weight × climate suitability)        (0 to 1)
```

- **Crop-stage vulnerability (0–1):** how susceptible the crop is at its current stage.
- **Climate suitability (0–1 per factor):** how favourable each weather factor is for the pest or fungus.
- **Weekly risk:** mean of the daily risk over each 7-day week. Week 1 starts on the planting date.

The WRF forecast is cut to the study area, interpolated to 0.01° and clipped to the sub-counties. Soil
moisture uses the top soil layer (0–10 cm). Relative humidity and vapour pressure deficit (VPD) are
computed from 2 m temperature and dewpoint.

### Crop calendars (FAO-56 Table 11)

| Crop | Initial | Development | Mid-season | Late | Total |
|---|---|---|---|---|---|
| Maize | 20 d | 35 d | 40 d | 30 d | 125 d |
| Beans | 15 d | 25 d | 35 d | 20 d | 95 d |

### The three models

| | Fall armyworm (maize) | Aphids (beans) | Aflatoxin (maize) |
|---|---|---|---|
| **Most vulnerable stage** | Development / whorl (1.0); silking 0.9 | Seedling to early development (1.0), virus-transmission window | Silking (1.0) to dough (0.95); none before silking |
| **Temperature** (weight) | 0.40 — develops above 12.6 °C, optimum 26–30 °C, declines above 30 °C | 0.35 — optimum 20–25 °C, heat stress above 30 °C | T max 0.25 — optimum 30–36 °C |
| **Humidity** | 0.25 — optimum 70–85 % RH | 0.25 — low RH (< 50 %) favours outbreaks, > 80 % unfavourable | VPD 0.25 — high VPD (drought stress) favours toxin, optimum 2.5–4 kPa |
| **Rainfall** | 0.15 — light rain helps, > 20 mm/day kills larvae | 0.15 — > 10 mm/day dislodges colonies | 0.15 — low rain = higher risk |
| **Soil moisture** | 0.15 — pupation optimum 15–25 % | 0.20 — dry soil stresses plants, favours aphids | 0.25 — < 15 % = high risk |
| **Other** | Wind 0.05 (2–5 m/s favours flight) | Wind 0.05 (2–5 m/s dispersal) | Solar 0.05, wind 0.05 |
| **Main sources** | du Plessis et al. 2020; De Groote et al. 2020 | Satar et al. 2021; Kolda et al. 2022 | Hell et al. 2008; Mahuku et al. 2019 |

Full vulnerability rules and suitability curves are in the notebook's model cells.

## How to read the outputs

| Level | Weekly risk | Colour | Meaning (aphid action matrix summary) |
|---|---|---|---|
| **No Risk** | ≤ 0.20 | 🟩 green | conditions unfavourable for an outbreak; continue monitoring |
| **Be Aware** | 0.20–0.50 | 🟨 yellow | conditions becoming favourable; increase monitoring frequency |
| **High Risk** | 0.50–0.70 | 🟧 orange | high outbreak probability; immediate preventive action |
| **Extreme Risk** | > 0.70 | 🟥 red | severe outbreak imminent; emergency response |

- **Grey "not susceptible"** on aflatoxin products: the maize has not reached silking that week. The risk
  is not assessed, which is not the same as "No Risk".
- **Sub-county summary CSV:** one row per sub-county and week, plus a `STUDY AREA` row. Columns give
  mean and maximum risk, the IBF level, % of the sub-county in each level, N grid cells, crop stage and
  days after planting. Use this for bulletins and targeting.
- **Heatmap:** the same table at a glance, sub-counties × weeks, coloured by level.
- **Aphid actions** (Scenario 1): for each week, the study-area level and crop stage select a set of
  actions (scouting, natural enemies, seed treatment, spraying thresholds…). Sub-counties above No Risk
  are listed for targeting.

## Outputs

In `outputs/Pest_Risk_Occurrence/`. Folder names end in `_v2`, set by `OUTPUT_SUFFIX` in the notebook.

| Folder | Contents |
|---|---|
| `<county>_IBF_Fall_ArmyWorm_Risks_Scenario_<n>_v2/` | weekly maps, sub-county weekly CSV, heatmap |
| `<county>_IBF_Aphids_Risk_scenario_<n>_v2/` | weekly maps, sub-county weekly CSV, heatmap |
| `<county>_IBF_Aphids_Actions_v2/` | weekly action maps, `IBF_Aphids_Actions_Summary.csv`, action table |
| `<county>_IBF_Aflatoxin_Weekly_Risk_scenario_<n>_v2/` | weekly maps, sub-county weekly CSV, heatmap |

## Inputs and settings

| Item | Where |
|---|---|
| WRF daily forecast (`t2m`, `mx2t24`, `d2m`, `tp`, `swvl`, `u10`, `v10`, `ssrd`) | `files.wrf` in `config.yaml` |
| Sub-county shapefile | `files.subcounty_shp` |
| County, season year, season start/end | `study_area.county`, `season` |
| Planting dates (same dates used for maize and beans), scenarios | `crop_calendar` |
| Crop calendars, weights, suitability curves, risk cut-offs, action matrix | in the notebook (method parameters) |

Run: `./run_pipeline.sh pests`, or open the notebook. Needs only the WRF file and the shapefile.

## Limitations

- **The weights and the IBF cut-offs are expert choices, not calibrated values.** Validate them
  against pest and aflatoxin surveillance (e.g. FAMEWS for fall armyworm) before using them as triggers.
- **The season stops at `season.end` (31 Dec).** A 125-day maize crop planted mid-October does not
  reach grain fill or harvest within the forecast, so aflatoxin risk is assessed only for the first
  weeks after silking.
- Risk inherits the skill of the WRF seasonal forecast. Treat later weeks with more caution.
- Crop calendars should match the varieties grown. Change `MAIZE_STAGE_LENGTHS` / `BEAN_STAGE_LENGTHS`
  in the notebook.
- Check the pesticide products, doses and varieties in the aphid action matrix against current PCPB
  registrations and KALRO / county extension guidance before issuing them.
