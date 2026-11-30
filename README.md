# Agricultural Impact-Based Forecasting (IBF) Prototype: Machakos & Makueni

Jupyter notebooks that turn a seasonal climate forecast (WRF downscaled, ECMWF SEAS5 hindcasts) into
impact-based information and forecasts for beans and maize in Machakos and Makueni Counties, Kenya:
hazard maps, exposure, vulnerability, yield forecasts, crop water demand, pest/disease risk,
flash-flood conditions, and the people and cropland affected.

---

> **New here?** Clone the repo, then set your own folders in `env.sh` — see
> [Setup → step 2](#2-tell-the-pipeline-where-your-folders-are-envsh--every-new-machine-or-person).

## Impact chain

```
 HAZARD                    EXPOSURE                   VULNERABILITY            IMPACT ESTIMATIONS
 ──────                    ────────                   ─────────────            ──────────────────
 WRF forecast  ┐           Cropland (maize/beans) ┐   Census 2019        ┐     Crop water demand (beans water stress)
 CHIRPS        ├► SPI ───► Rural population       ├─► indicators         ├───► Pest & disease risk (FAW, aphids, aflatoxin)
 ECMWF hindcast┘                                  ┘                      ┘     Flash-flood conditions
                                                                               Yield forecast & yield change
                                                                               Cropland and people affected → action levels
```

- **Hazard:** what the forecast says about rainfall (seasonal totals, SPI drought/wet classes).
- **Exposure:** what lies in the path of the hazard (maize & beans cropland, rural population).
- **Vulnerability:** how well households can cope (census indicators).
- **Impact estimations:** what the forecast weather means for crops and people: crop water stress, pest
  and disease risk, flood-prone conditions, yield change, and the cropland and people affected, each
  turned into IBF levels and actions.

## Repository layout

| Folder | Notebook(s) | What it does |
|---|---|---|
| `Data_Processing_Manipulation/` | `Ensembling_WRF_Forecast_Data.ipynb` | Raw 6-hourly WRF runs (lagged members) → daily ensemble-mean forecast with ERA5 names: the WRF file every forecast notebook reads |
| | `ECMWF_Data_Download.ipynb` | Downloads ECMWF SEAS5 (system 51) daily hindcasts from the Copernicus CDS |
| | `ECMWF_Daily_Hindcast_Data_Processing.ipynb` | Ensemble mean → daily table per sub-county (hindcast weather for model training) |
| | `Convert_WRF_Ensembled_Forecast_data_to_sub-county_csv.ipynb` | WRF forecast → daily table per sub-county (statistical and ML input CSVs) |
| | `Pest_Risk_Return_Periods.ipynb` | Pest models run on the 1981–2025 hindcast → return periods and IBF thresholds (2-, 5-, 20-season levels) per sub-county and per grid cell, used by the pest notebook |
| | `Crop_Water_Demand_Return_Periods.ipynb` | FAO-56 bean water model run on the hindcast → dry (1-in-2, 5, 20) and wet levels of water availability per week, stage, season and grid cell, used by the crop water demand notebook |
| `Hazard_Information/` | `Climate_Forecast_and_SPI_Information.ipynb` | Rainfall climatology, trends, seasonal anomaly, SPI forecast and drought classes |
| `Exposure_Information/` | `Processing_Beans_Maize_Crop_Land_Information.ipynb` | Maize & beans cropland raster, map and polygons |
| | `Rural_Population_Density_Exposure_Information.ipynb` | Rural population density (≤ 300 people/km²) |
| `Vulnerability_Indicators_Information/` | `Vulnerability_Indicators_Processing.ipynb` | KNBS 2019 census → sub-county vulnerability indicators (%) |
| `Crop_Water_Demand_Estimation/` | `Crop_Water_Demand_WRF_FAO56.ipynb` | **Impact estimation:** beans water availability (P − ETc, FAO-56) for two planting scenarios; levels from the return-period WA levels or fixed deficit thresholds |
| `Pest_Risk_Occurrence/` | `Pest_Disease_Risk_Estimation.ipynb` | **Impact estimation:** weekly fall armyworm, aphid and aflatoxin risk with IBF actions; levels from the return-period thresholds or fixed cut-offs |
| `Flash_Floods_Risks_Estimation/` | `Flash_Flood_conditions_Estimtations.ipynb` | **Impact estimation:** daily flood-prone conditions from rain, soil moisture and terrain |
| `Statistical_Bean_Forecasting_Socio-economic/` | `Yield_Forecasting_Part1_Data_Preparation_EDA.ipynb` | Builds the yield + climate + farm practice + socio-economic dataset; EDA |
| | `Yield_Forecasting_Part2_Model_and_Prediction.ipynb` | PCA regression model, OND yield forecast, scenarios, yield-change maps |
| `Yield_Forecasting_and_Impacts/` | `01_Study_Area_Setup.ipynb` → `05_Population_Affected.ipynb` | Main IBF pipeline: study area, SPI exposure, yield forecast, impact, population affected |

Root files: `config.yaml` (run settings, shared), `env.example.sh` (template for your own folders → copy to
`env.sh`), `run_pipeline.sh` (runs the notebooks in order), `environment.yml` (Python environment).

Each folder has its own `README.md` with inputs, outputs and settings.

## Run order

```
0  Data_Processing_Manipulation    Ensembling_WRF_Forecast_Data          (once per season; builds files.wrf)
1  Data_Processing_Manipulation    Convert_WRF_Ensembled_Forecast_data_to_sub-county_csv
                                   ECMWF_Data_Download → ECMWF_Daily_Hindcast_Data_Processing  (training data and the daily hindcast file)
                                   Pest_Risk_Return_Periods             (once per season; pest IBF thresholds, ~10–20 min)
                                   Crop_Water_Demand_Return_Periods     (once per season; crop water demand IBF levels)
2  Hazard_Information              Climate_Forecast_and_SPI_Information
3  Exposure_Information            Processing_Beans_Maize_Crop_Land_Information
                                   Rural_Population_Density_Exposure_Information
4  Vulnerability_Indicators_Information
5  Impact estimations (independent; each needs the WRF file + shapefile, the DEM for floods,
   and the return-period levels when pest_risk / crop_water_demand level_source = return_periods)
     Crop_Water_Demand_Estimation
     Pest_Risk_Occurrence
     Flash_Floods_Risks_Estimation
6  Statistical_Bean_Forecasting_Socio-economic   Part1 → Part2
7  Yield_Forecasting_and_Impacts                 01 → 02 → 03 → 04 → 05
```

Notebooks 01–05 hand results to each other through `outputs/Yield_Forecasting_and_Impacts/pipeline_outputs/`
(`run_config.json`, the sub-county GeoPackage, the seasonal forecast CSV and the yield-change layer),
so run them in order. Their county comes from `config.yaml` through `01_Study_Area_Setup.ipynb`.

---

## Setup on the cluster

### 1. Get the code

```bash
git clone <this-repo-url> IBF_Pipeline/Impact_Based_Forecasting_Prototype_For_Agriculture
cd IBF_Pipeline/Impact_Based_Forecasting_Prototype_For_Agriculture
```

### 2. Tell the pipeline where your folders are: `env.sh`  (every new machine or person)

The code in this repo contains **no folder names from any one computer**. Data, outputs and the raw WRF
runs live in different places for each person, so each person sets their own folders once, in a file
called `env.sh` that stays on their machine (it is in `.gitignore`, so it never goes to GitHub).

```bash
cp env.example.sh env.sh      # 1. make your own copy of the template
nano env.sh                   # 2. replace /path/to/... with your folders, save (Ctrl+O, Enter, Ctrl+X)
source env.sh                 # 3. load it into this terminal
echo $IBF_ROOT                # 4. check: prints your project folder
```

| Variable | What it points to | Needed for |
|---|---|---|
| `IBF_ROOT` | the folder holding `data/` and `outputs/` (leave unset if they are inside the repo) | every notebook |
| `IBF_WRF_RAW` | the folder holding the raw WRF runs (`GHACOF/<COF>/...`) | the WRF ensembling stage only |
| `IBF_PROJ_DATA` | a PROJ database to prefer (optional) | only if map projections fail |

- `./run_pipeline.sh` loads `env.sh` by itself.
- For Jupyter, load it **before** starting Jupyter: `source env.sh && jupyter lab`. If Jupyter is already
  running, restart it after changing `env.sh`.
- To load it in every terminal automatically, add `source /full/path/to/env.sh` to the end of `~/.bashrc`.
- If `IBF_WRF_RAW` is missing, the ensembling notebook stops with a message saying so.

### 3. Settings: `config.yaml`

**`config.yaml` at the repo root is the only file to edit for a run.** It holds:

| Section | What |
|---|---|
| `paths` | project root (default: the repo folder), `data/` and `outputs/` folders, raw WRF folder (`wrf_raw`) |
| `season` | season name (OND/MAM/JJAS), forecast year, start and end of the forecast slice |
| `crop_calendar` | planting dates of scenarios 1 and 2, which scenarios to run |
| `climatology` | SPI / anomaly baseline period |
| `study_area` | county (`Machakos` / `Makueni` / `both`), per-notebook county overrides, census county codes for the vulnerability notebook |
| `hindcast`, `statistical_model`, `yield_forecast`, `exposure` | module settings (hindcast years, training period, ML vs statistical and which ML model — `rf_tuned` / `xgb_tuned` / `gb_tuned`, population year) |
| `pest_risk`, `crop_water_demand`, `return_periods` | pest and crop water demand IBF levels from return periods or fixed thresholds; name of the hindcast the levels come from |
| `files` | every input file, and every file one notebook passes to another |

Each notebook's first cell (**SETTINGS**) reads `config.yaml`, prints the config file, root, season
and county it is using, and runs the notebook from its output folder `outputs/<module>/`.
Method parameters (risk thresholds, flood rules, SPI classes, crop coefficients) stay in the
notebooks on purpose.

**County selection.** `study_area.county` applies to every notebook. To run one notebook for a
different county, add it under `county_overrides` (file name without `.ipynb`). In the
`Yield_Forecasting_and_Impacts` pipeline, 02–05 take the county from `01_Study_Area_Setup`.

**Several seasons.** Keep one config per season and point the notebooks at it:

```bash
mkdir -p configs
cp config.yaml configs/MAM2027.yaml        # edit season, year, dates, WRF file
export IBF_CONFIG=$PWD/configs/MAM2027.yaml
```

`IBF_ROOT` in the environment overrides `paths.root`.

Your own folders (`IBF_ROOT`, `IBF_WRF_RAW`) are not set here — see step 2, `env.sh`.

### 4. Data

Put the input files in `data/` as described in **[data/README.md](data/README.md)**. Data files are not
stored in git (see `.gitignore`). For a new season, update the file names under `files:` in
`config.yaml` (e.g. `wrf`).

### 5. Python environment

```bash
conda env create -f environment.yml
conda activate ibf
python -m ipykernel install --user --name ibf --display-name "Python (ibf)"
```

**On the cluster, create the environment with micromamba.** Conda is installed in a shared location
(`/model/conda-base/miniconda3`) that users can't write to, and the classic conda solver runs out of
memory on this environment (`Solving environment: Killed`). Instead:

```bash
conda config --add pkgs_dirs ~/.conda/pkgs          # once per user
conda config --add envs_dirs ~/.conda/envs
cd ~ && curl -Ls https://micro.mamba.pm/api/micromamba/linux-64/latest | tar -xvj bin/micromamba && cd -
~/bin/micromamba create -f environment.yml -p ~/.conda/envs/ibf -y
conda activate ibf
python -m ipykernel install --user --name ibf --display-name "Python (ibf)"
```

**Make the kernel ignore `~/.local` packages.** Packages installed with `pip install --user` (geopandas,
pyogrio, rasterio, fiona, rioxarray, cartopy) are shared by every Python 3.10 environment and clash with
the `ibf` environment's own copies. Add `-s` to the kernel's start command so the `ibf` kernel skips them
(other environments such as `pycpt_env2` keep using them):

```bash
sed -i 's|"-m",|"-s",\n  "-m",|' ~/.local/share/jupyter/kernels/ibf/kernel.json
```

### 6. ECMWF download only — CDS API key

`ECMWF_Data_Download.ipynb` needs a Copernicus CDS account and `~/.cdsapirc`:

```
url: https://cds.climate.copernicus.eu/api
key: <your-personal-access-token>
```

Never commit this file.

---

## Running

**Interactively:** open JupyterLab on the cluster, select the `ibf` kernel, run the notebooks in the order above.

**Headless (batch job):** start from a clean shell (`conda deactivate` until no environment is active,
then `conda activate ibf`; don't stack `ibf` on top of `pycpt_env2`).

```bash
./run_pipeline.sh                 # everything except the ECMWF download, in order
./run_pipeline.sh yield           # only 01–05
./run_pipeline.sh pest_thresholds pests   # pest IBF thresholds from the hindcast, then the pest forecast
./run_pipeline.sh water_thresholds water  # crop water demand IBF levels from the hindcast, then the water forecast
./run_pipeline.sh --list          # show the stages
nohup ./run_pipeline.sh > pipeline.log 2>&1 &   # keep running after logout; follow with: tail -f pipeline.log
```

Executed copies (with all cell outputs) are written to `outputs/executed_notebooks/`; the notebooks in
the repo are not modified. Another season: `IBF_CONFIG=configs/MAM2027.yaml ./run_pipeline.sh`. For a scheduler, wrap the call, e.g. SLURM:

```bash
sbatch --job-name=ibf --time=06:00:00 --mem=64G --wrap="cd /path/to/repo && ./run_pipeline.sh"
```

---

## Dashboard layers (GeoTIFF)

Every **map** the notebooks save as PNG is also written as a **GeoTIFF of the values it shows** (data, not a
picture), ready to load into a dashboard, QGIS or Python. Charts and tables (bars, heatmaps, return-period
curves, action tables) stay PNG only.

**Conventions (same in every module)**

| | |
|---|---|
| Where | a `geotiff/` folder next to the PNGs, **same file name** as the map PNG (`.tif`) |
| Bands | one band per map panel, named after the panel (band description and `NAME` tag); a single map = one band |
| Grid and CRS | EPSG:4326, north-up, georeferenced on cell edges. Exposure layers keep their source raster's grid and CRS. An irregular grid (WRF latitudes, flash floods) is resampled to a regular one by nearest neighbour (`RESAMPLED` tag) |
| Continuous values | float32, NoData −9999, units in the `UNITS` tag (mm, mm/day, t/ha, %, days, people/km², risk 0–1) |
| Class maps | uint8 class codes, NoData 255, with the map's colour table embedded (renders as on the PNG in QGIS). The `CLASSES` tag holds `{code: label}` and `COLORS` `{code: hex}` |
| Sub-county maps | polygons rasterised at 0.01° (cropland-only maps at 0.001°, ~110 m); a cell takes the value of the polygon containing its centre |
| Metadata | `PRODUCT`, `NOTEBOOK`, `SEASON`, `STUDY_AREA`, plus product tags such as `WEEK`, `WINDOW`, `DAP`, `STAGE`, `SCENARIO`, `LEVEL_SOURCE` |
| Format | DEFLATE-compressed, tiled when larger than 256 × 256 |

**Class codes**

| Product | Codes |
|---|---|
| Pest weekly maps and aphid action maps | 0 No Risk · 1 Be Aware · 2 High Risk · 3 Extreme Risk · 4 Not susceptible stage; each also has a `_risk.tif` with the weekly risk (0–1) |
| Crop water demand IBF maps | 1 Red · 2 Orange · 3 Yellow · 4 Green (labels follow `crop_water_demand.level_source`) |
| Hazard SPI classification | 1 Extreme Drought … 5 Near Normal … 8 Extremely Wet (driest to wettest; = Hazard map codes −3…4, + 4) |
| Yield change category (04, cropland) | 1 High Loss · 2 Moderate Loss · 3 Slight Loss · 4 Near Normal · 5 Slight Gain · 6 Moderate Gain · 7 High Gain |
| Statistical Part 2 category maps | 1 High Loss · 2 Moderate Loss · 3 Slight Loss · 4 No Change · 5 Slight Gain · 6 Moderate Gain · 7 High Gain |
| Return-period example maps | pests 0–3 as above; crop water demand 1–4 as above |

**Reading labels in Python**

```python
import json, rasterio
with rasterio.open("geotiff/ibf_week03_mid_20261029_20261104.tif") as src:
    codes = src.read(1, masked=True)
    labels = json.loads(src.tags()["CLASSES"])      # {"1": "Extreme ...", ...}
    print(src.descriptions, src.tags()["UNITS"], labels)
```

The helper that writes them is the `GEOTIFF EXPORT` cell near the top of each mapping notebook
(`save_geotiff`, `save_da_geotiff`, `save_rio_geotiff`, `save_polygon_geotiff`).

## Linked notebooks

Some notebooks use another notebook's output. These links are set in `config.yaml` → `files`, so the
consumer reads the file straight from the producer's output folder:

| File (`files:` key) | Written by | Read by |
|---|---|---|
| `wrf` (and `wrf_ensemble_mean`, `wrf_daily_members_dir`) | Ensembling_WRF_Forecast_Data | Convert_WRF…, Climate_Forecast_and_SPI, Crop_Water_Demand, Pest_Disease_Risk, Flash_Flood |
| `cropland_shp` | Processing_Beans_Maize_Crop_Land_Information | 02, 04 |
| `population_clipped`, `rural_population` | Rural_Population_Density_Exposure_Information | 05 |
| `spi_continuous` | Climate_Forecast_and_SPI_Information | 02 |
| `wrf_ml_csv` | Convert_WRF_Ensembled_Forecast_data_to_sub-county_csv | 03 |
| `wrf_statistical_csv` | Convert_WRF_Ensembled_Forecast_data_to_sub-county_csv | Yield_Forecasting_Part2 |
| `statistical_prediction` | Yield_Forecasting_Part2 | 03 (when `prediction_source: STATISTICAL`) |
| `ecmwf_dir` | ECMWF_Data_Download | ECMWF_Daily_Hindcast_Data_Processing |
| `hindcast_daily_nc` | ECMWF_Daily_Hindcast_Data_Processing | Pest_Risk_Return_Periods, Crop_Water_Demand_Return_Periods |
| `pest_thresholds_csv`, `pest_thresholds_grid` | Pest_Risk_Return_Periods | Pest_Disease_Risk (`pest_risk.level_source: return_periods`) |
| `cwd_levels_grid` | Crop_Water_Demand_Return_Periods | Crop_Water_Demand_WRF_FAO56 (`crop_water_demand.level_source: return_periods`) |
| `hindcast_climate_csv` | ECMWF_Daily_Hindcast_Data_Processing | Yield_Forecasting_Part1 — *not linked yet, see below* |
| `vulnerability_csv` | Vulnerability_Indicators_Processing | Yield_Forecasting_Part1, Part2 — *not linked yet, see below* |

So run producers before consumers (see Run order).
