# Agricultural Impact-Based Forecasting (IBF) Prototype — Machakos & Makueni

Jupyter notebooks that turn a seasonal climate forecast (WRF downscaled, ECMWF SEAS5 hindcasts) into
impact-based information for beans and maize in Machakos and Makueni Counties, Kenya:
hazard maps, exposure, vulnerability, yield forecasts, crop water demand, pest/disease risk,
flash-flood conditions, and the people and cropland affected.

Developed at ICPAC (IGAD Climate Prediction and Applications Centre).

---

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
| `Hazard_Information/` | `Climate_Forecast_and_SPI_Information.ipynb` | Rainfall climatology, trends, seasonal anomaly, SPI forecast and drought classes |
| `Exposure_Information/` | `Processing_Beans_Maize_Crop_Land_Information.ipynb` | Maize & beans cropland raster, map and polygons |
| | `Rural_Population_Density_Exposure_Information.ipynb` | Rural population density (≤ 300 people/km²) |
| `Vulnerability_Indicators_Information/` | `Vulnerability_Indicators_Processing.ipynb` | KNBS 2019 census → sub-county vulnerability indicators (%) |
| `Crop_Water_Demand_Estimation/` | `Crop_Water_Demand_WRF_FAO56.ipynb` | **Impact estimation:** beans water availability (P − ETc, FAO-56) for two planting scenarios |
| `Pest_Risk_Occurrence/` | `Pest_Disease_Risk_Estimation.ipynb` | **Impact estimation:** weekly fall armyworm, aphid and aflatoxin risk with IBF actions |
| `Flash_Floods_Risks_Estimation/` | `Flash_Flood_conditions_Estimtations.ipynb` | **Impact estimation:** daily flood-prone conditions from rain, soil moisture and terrain |
| `Statistical_Bean_Forecasting_Socio-economic/` | `Yield_Forecasting_Part1_Data_Preparation_EDA.ipynb` | Builds the yield + climate + farm practice + socio-economic dataset; EDA |
| | `Yield_Forecasting_Part2_Model_and_Prediction.ipynb` | PCA regression model, OND yield forecast, scenarios, yield-change maps |
| `Yield_Forecasting_and_Impacts/` | `01_Study_Area_Setup.ipynb` → `05_Population_Affected.ipynb` | Main IBF pipeline: study area, SPI exposure, yield forecast, impact, population affected |

Each folder has its own `README.md` with inputs, outputs and settings.

## Run order

```
0  Data_Processing_Manipulation    Ensembling_WRF_Forecast_Data          (once per season; builds files.wrf)
1  Data_Processing_Manipulation    Convert_WRF_Ensembled_Forecast_data_to_sub-county_csv
                                   ECMWF_Data_Download → ECMWF_Daily_Hindcast_Data_Processing  (only to rebuild training data)
2  Hazard_Information              Climate_Forecast_and_SPI_Information
3  Exposure_Information            Processing_Beans_Maize_Crop_Land_Information
                                   Rural_Population_Density_Exposure_Information
4  Vulnerability_Indicators_Information
5  Impact estimations (independent; each needs only the WRF file + shapefile, and the DEM for floods)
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
git clone <this-repo-url> /home/forecast/OGELO/IBF_Pipeline/Impact_Based_Forecasting_Prototype_For_Agriculture
cd /home/forecast/OGELO/IBF_Pipeline/Impact_Based_Forecasting_Prototype_For_Agriculture
```

### 2. Settings — `config.yaml`

**`config.yaml` at the repo root is the only file to edit for a run.** It holds:

| Section | What |
|---|---|
| `paths` | project root (`/home/forecast/OGELO/IBF_Pipeline/Impact_Based_Forecasting_Prototype_For_Agriculture`), `data/` and `outputs/` folders |
| `season` | season name (OND/MAM/JJAS), forecast year, start and end of the forecast slice |
| `crop_calendar` | planting dates of scenarios 1 and 2, which scenarios to run |
| `climatology` | SPI / anomaly baseline period |
| `study_area` | county (`Machakos` / `Makueni` / `both`), per-notebook county overrides, census county codes for the vulnerability notebook |
| `hindcast`, `statistical_model`, `yield_forecast`, `exposure` | module settings (hindcast years, training period, ML vs statistical, population year) |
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

### 3. Data

Put the input files in `data/` as described in **[data/README.md](data/README.md)**. Data files are not
stored in git (see `.gitignore`). For a new season, update the file names under `files:` in
`config.yaml` (e.g. `wrf`).

### 4. Python environment

```bash
conda env create -f environment.yml
conda activate ibf
python -m ipykernel install --user --name ibf --display-name "Python (ibf)"
```

The notebooks were last run with Python 3.10 (cluster) and 3.13 (laptop).
`03_Yield_Forecast.ipynb` loads a pickled scikit-learn model (`rf_tuned.pkl`): use the same
scikit-learn version that trained it, or the model may fail to load or predict differently.

### 5. ECMWF download only — CDS API key

`ECMWF_Data_Download.ipynb` needs a Copernicus CDS account and `~/.cdsapirc`:

```
url: https://cds.climate.copernicus.eu/api
key: <your-personal-access-token>
```

Never commit this file.

---

## Running

**Interactively:** open JupyterLab on the cluster, select the `ibf` kernel, run the notebooks in the order above.

**Headless (batch job):**

```bash
./run_pipeline.sh                 # everything except the ECMWF download, in order
./run_pipeline.sh yield           # only 01–05
./run_pipeline.sh --list          # show the stages
```

Executed copies (with all cell outputs) are written to `outputs/executed_notebooks/`; the notebooks in
the repo are not modified. Another season: `IBF_CONFIG=configs/MAM2027.yaml ./run_pipeline.sh`. For a scheduler, wrap the call, e.g. SLURM:

```bash
sbatch --job-name=ibf --time=06:00:00 --mem=64G --wrap="cd /home/forecast/OGELO/IBF_Pipeline/Impact_Based_Forecasting_Prototype_For_Agriculture && ./run_pipeline.sh"
```

---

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
| `hindcast_climate_csv` | ECMWF_Daily_Hindcast_Data_Processing | Yield_Forecasting_Part1 — *not linked yet, see below* |
| `vulnerability_csv` | Vulnerability_Indicators_Processing | Yield_Forecasting_Part1, Part2 — *not linked yet, see below* |

So run producers before consumers (see Run order).

### Handoffs to finish

Two links still read the existing file in `data/`, because the producer's current output does not fit
the consumer. Linking them now would stop Part 1 or change its results. The producer path is ready
in `config.yaml` as a commented line.

1. **`vulnerability_csv`.** Part 1 and Part 2 expect Machakos/Makueni sub-counties and rename the column
   `'% of HH headed by Female in Crop Farming '` (with a trailing space). The vulnerability notebook
   writes the label without that space, so the rename misses and Part 1 stops on `Pct_Female_HH`.
   To link: set `census_counties: [16, 17]`, enable the Machakos/Makueni block in `COUNTY_RULES`, and
   align the column name.
2. **`hindcast_climate_csv`.** Part 1 needs daily OND weather for 1992–2024. The hindcast notebook is set
   to 2021–2022, and Part 1 divides `tp`, `ssrd` and `vsw` by 100, which needs checking against the
   units the hindcast notebook writes (mm, MJ/m², %). To link: set `hindcast.year_start/year_end`,
   confirm the units, then switch the path.

## Known issues (left as they are — fixing them would change results)

- **Mavoko appears twice in the sub-county shapefile** (15 polygons, 14 names). In the WRF→CSV
  conversion the centroid merge doubles Mavoko's rows (1,288 → 1,380 rows), and in `03_Yield_Forecast`
  Mavoko's seasonal value is averaged over 184 rows from two centroids.
- **PROJ warnings** (`proj.db contains DATABASE.LAYOUT.VERSION.MINOR = 2`) in `pycpt_env2` come from two
  PROJ installations in one environment. They do not stop the run; a clean `ibf` environment from
  `environment.yml` avoids them.

See [CHANGELOG.md](CHANGELOG.md) for what was changed for the cluster version.
