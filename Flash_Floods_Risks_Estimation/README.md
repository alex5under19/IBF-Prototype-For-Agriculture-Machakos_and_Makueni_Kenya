# Flash-flood conditions

**Notebook:** `Flash_Flood_conditions_Estimtations.ipynb`

**Place in the IBF chain:** impact estimation. It translates the forecast weather (hazard/rainfall events) into a
likely impact on crops or land, expressed as IBF levels.

## What it answers

*On which days, and where, does the forecast bring enough rain onto already-wet ground for flooding to
be likely, and where does the terrain make it worse (water collects and arrives fast) or better (water
is shed)?*

Every ~1 km grid cell and day is flagged **Low / Moderate / High**. The flags are then summarised for
the season, by month and by week.

## Method

### 1. Rain and soil wetness (every cell, every day)

- **3-day rain:** rainfall total over the flagged day and the 2 days before.
- **Relative wetness W:** where the top-layer soil moisture (0–10 cm) sits between its driest and
  wettest value over the forecast period, per cell. W = (swvl − min) / (max − min); 0 = driest,
  1 = wettest. W is not computed where soil moisture varies by less than 2 percentage points over the
  period.

| Level | Condition |
|---|---|
| **High** | 3-day rain ≥ 50 mm **and** W ≥ 0.8 |
| **Moderate** | 3-day rain ≥ 30 mm **and** W ≥ 0.6, **or** one-day rain ≥ 40 mm (any soil wetness) |
| **Low** | otherwise |

### 2. Terrain adjustment (when `USE_TERRAIN = True`, default)

Terrain only moves a level that rain and soil moisture have already raised. With no rain trigger,
nothing floods, whatever the terrain.

Default method (`TERRAIN_METHOD = "twi"`):

- **Topographic Wetness Index** (Beven & Kirkby, 1979): TWI = ln(a / tan β), where *a* is the upslope
  area draining to the cell and β the slope. A high TWI marks a flat valley with a big catchment above,
  where water collects.
- **Time of concentration** (Kirpich, 1940): tc = 0.0195 · L^0.77 · S^−0.385. This estimates how fast
  water from the whole catchment reaches the cell. A flash flood starts within **6 hours** of the rain
  (US National Weather Service definition).
- **Flow routing:** depressions filled (Priority-Flood, Barnes et al. 2014), then D8 steepest-descent
  flow (O'Callaghan & Mark, 1984). The DEM is read 1° beyond the study area, so rivers flowing in from
  outside (Athi from Nairobi, Tana from the Aberdares) keep their full catchment.

| Terrain class | Rule | Effect on the level |
|---|---|---|
| Collects water, fast | TWI in the top third **and** tc ≤ 6 h | Moderate → High (Low stays Low unless `upgrade_low = True`) |
| Sheds water | TWI in the bottom third | High → Moderate, Moderate → Low |
| Neutral | otherwise, including valleys with slow (> 6 h) river response | unchanged |

An older TPI-based rule (Topographic Position Index + slope) is kept as `TERRAIN_METHOD = "tpi"` for
comparison.

### Processing

The WRF forecast is cut to a box around the study area, interpolated from ~0.25° (~28 km) to 0.01°, and
masked to the sub-counties. Every map states **N_NATIVE**, the number of independent forecast cells
over the study area (about two dozen). The fine grid follows the boundaries but carries no more
information than those cells.

## How to read the outputs

| Colour | Level | Meaning |
|---|---|---|
| ⬜ grey | Low | rain and soil wetness below the flood thresholds |
| 🟧 orange | Moderate | heavy rain on moist ground, or a single very wet day; watch low-lying areas |
| 🟥 red | High | very heavy multi-day rain on saturated ground; flooding likely where water collects |

Maps show **the number of days** each cell spends at each level: over the season, per month and per
week. Single-day maps show the day with the most High cells (or `PLOT_DATE`). Terrain maps show where
water collects or is shed and how the terrain changed the levels.

## Outputs

In `outputs/Flash_Floods_Risks_Estimation/<county>_flood_conditions/`:

- `01_seasonal_summary.png`: days at Low / Moderate / High over the forecast period
- `03_season_*`, `03_month_*`, `03_week_*`: rain, wetness and level maps per period
- monthly and weekly "days at level" maps, daily counts of cells per level, single-day maps
- terrain class maps and the effect of terrain on the levels

## GeoTIFFs for the dashboard

Each map PNG has a GeoTIFF of its values in a `geotiff/` folder next to it, same name, one band per panel
(conventions and class codes: root `README.md`, "Dashboard layers"). `01_seasonal_summary.tif` (3 bands: days at Low, High, Moderate, in panel order) and every `monthly_level_days_*` / `weekly_level_days_*` map (3 bands: days at Low, Moderate, High), on land cells. The WRF grid has uneven latitude spacing, so these are resampled to a regular grid by nearest neighbour (`RESAMPLED` tag).

## Inputs and settings

| Item | Where |
|---|---|
| WRF daily forecast (`tp`, `swvl` top layer) | `files.wrf` in `config.yaml` |
| Sub-county shapefile | `files.subcounty_shp` |
| DEM layers: `r_low_elevation.tif`, `r_slope_geomorpho90m.tif` (default), `r_slope_srtm30m.tif`, `r_slope.tif` | `files.dem_dir` |
| County | `study_area.county` |
| Rain/wetness thresholds, terrain method and settings, `TARGET_RES`, `PLOT_DATE` | in the notebook (method parameters) |

Run: `./run_pipeline.sh floods`, or open the notebook. Needs the WRF file, the shapefile and, for the
terrain step, the DEM folder.

## Limitations

- **The thresholds are starting values, not calibrated against observed floods.** This applies to the
  rain and wetness cut-offs, the terrain terciles and the one-step terrain shift.
- **The analysis covers the whole WRF file period**, not only `season.start`–`season.end`. W is relative
  to the driest and wettest days in that period.
- There is no cropland mask and no soil type yet.
- The DEM is 0.025° (~2.8 km). TWI is normally computed at 30–90 m, so here it describes valleys, not
  individual gullies. Kirpich was derived for small agricultural catchments and is used as a relative
  ranking of response time. MERIT Hydro (90 m) would improve both.
- The result inherits the skill of the WRF daily rainfall, which is low for individual days at
  seasonal lead times. Read the products as periods of elevated flood potential, not day-specific
  warnings.

## References

- Beven K.J., Kirkby M.J. (1979). A physically based, variable contributing area model of basin hydrology. *Hydrological Sciences Bulletin* 24(1).
- Kirpich Z.P. (1940). Time of concentration of small agricultural watersheds. *Civil Engineering* 10(6).
- Barnes R., Lehman C., Mulla D. (2014). Priority-flood: an optimal depression-filling and watershed-labeling algorithm. *Computers & Geosciences* 62.
- O'Callaghan J.F., Mark D.M. (1984). The extraction of drainage networks from digital elevation data. *Computer Vision, Graphics and Image Processing* 28.
