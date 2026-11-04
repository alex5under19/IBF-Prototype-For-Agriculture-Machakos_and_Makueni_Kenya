# Input data

Notebooks read their inputs from `data/` under the project root (`paths.root` in `config.yaml`,
default `/home/forecast/OGELO/IBF_Pipeline/Impact_Based_Forecasting_Prototype_For_Agriculture`). Data files are not stored in git. Every path below is set in
`config.yaml` → `files:`; if you store a file elsewhere or under another name, change it there.

```
data/
├── shapefiles/
│   ├── Machakos_Makueni_Sub_Counties.shp (+ .shx .dbf .prj .cpg)   files.subcounty_shp  (name field NAME_2)
│   └── Machakos_Makueni shapefile.shp    (+ .shx .dbf .prj .cpg)   files.county_shp     (note the space)
├── wrf/
│   └── WRF_daily_ERA5names_SOND2026.nc        files.wrf — WRF daily ensemble-mean forecast; new file each season
├── ecmwf/                                     files.ecmwf_dir — written by ECMWF_Data_Download
│   ├── ecmwf_<variable>_hindcast.nc           daily single-level hindcasts
│   └── pressure_levels/
│       └── ecmwf_specific_humidity_hindcast.nc   monthly 850 hPa (kept apart from the daily files)
├── chirps/
│   └── chirps-v2.0.monthly.nc                 files.chirps — CHIRPS v2.0 monthly precipitation
├── dem/                                       files.dem_dir
│   ├── r_low_elevation.tif                    elevation (m)
│   ├── r_slope_geomorpho90m.tif               slope, used by default (SLOPE_SOURCE in the notebook)
│   ├── r_slope_srtm30m.tif                    slope, alternative
│   └── r_slope.tif                            slope, alternative
├── exposure/
│   ├── Machakos_Crop_land_2015.tif            files.cropland_raster
│   └── population_Density.tif                 files.population_density (people/km²)
├── census/                                    files.census_dir — KNBS 2019 census tables (*.csv, with system_total)
├── yields/
│   ├── Beans_Yields_2010_2024_capped.csv      files.yields — observed OND bean yields
│   └── Final_agricultural_binary_data_2010_2025.csv   files.farm_practices — farm practices (0/1)
├── models/
│   └── rf_tuned.pkl                           files.yield_model — tuned random forest (trained outside this repo)
├── climate/
│   └── Final_sub_county_daily_climate_data_2010_2025.csv   files.hindcast_climate_csv (see "Not linked yet")
└── vulnerability/
    └── Vulnerability Information_1.csv        files.vulnerability_csv (see "Not linked yet")
```

## Which notebook reads what

| `files:` key | Read by |
|---|---|
| `subcounty_shp` | almost every notebook |
| `county_shp` | ECMWF_Daily_Hindcast_Data_Processing |
| `wrf` | Convert_WRF…, Climate_Forecast_and_SPI, Crop_Water_Demand, Pest_Disease_Risk, Flash_Flood |
| `ecmwf_dir` | ECMWF_Daily_Hindcast_Data_Processing (every `.nc` directly in it, not sub-folders) |
| `chirps` | Climate_Forecast_and_SPI |
| `dem_dir` | Flash_Flood (when `USE_TERRAIN = True`) |
| `cropland_raster` | Processing_Beans_Maize_Crop_Land |
| `population_density` | Rural_Population_Density_Exposure |
| `census_dir` | Vulnerability_Indicators_Processing |
| `yields` | Yield_Forecasting_Part1, 04_Yield_Impact_Assessment |
| `farm_practices` | Yield_Forecasting_Part1 |
| `yield_model` | 03_Yield_Forecast |
| `hindcast_climate_csv` | Yield_Forecasting_Part1 |
| `vulnerability_csv` | Yield_Forecasting_Part1, Part2 |

## Files passed between notebooks (no copying needed)

These are read straight from the producer's output folder, under the producer's file name:

| `files:` key | Path | Written by | Read by |
|---|---|---|---|
| `cropland_shp` | `outputs/Exposure_Information/Machakos_Makueni_CropLand.shp` | Processing_Beans_Maize_Crop_Land | 02, 04 |
| `population_clipped` | `outputs/Exposure_Information/population_clipped.tif` | Rural_Population_Density_Exposure | 05 |
| `rural_population` | `outputs/Exposure_Information/Machakos_Makueni_population_{pop_year}.tif` | Rural_Population_Density_Exposure | 05 |
| `spi_continuous` | `outputs/Hazard_Information/SPI/{tag}_SPI3_{season}_{year}_continuous.tif` | Climate_Forecast_and_SPI | 02 |
| `wrf_ml_csv` | `outputs/Data_Processing_Manipulation/WRF_daily_data_ML.csv` | Convert_WRF… | 03 |
| `wrf_statistical_csv` | `outputs/Data_Processing_Manipulation/WRF_daily_data_statistical.csv` | Convert_WRF… | Yield_Forecasting_Part2 |
| `statistical_prediction` | `outputs/Statistical_Bean_Forecasting_Socio-economic/prediction_{year}_vs_historical.csv` | Yield_Forecasting_Part2 | 03 (STATISTICAL) |

`{tag}`, `{season}`, `{year}` and `{pop_year}` are filled from `config.yaml`, so the names follow the
season and county. `{tag}` comes from `study_area.county`: run the hazard notebook with the same county.

## Not linked yet

`hindcast_climate_csv` and `vulnerability_csv` still read the files in `data/` listed above. Their
producers (ECMWF_Daily_Hindcast_Data_Processing, Vulnerability_Indicators_Processing) do not yet write
output that fits Part 1. See the main README, "Handoffs to finish". The producer path is ready as a
commented line in `config.yaml`.

## Sources

| Data | Source |
|---|---|
| WRF seasonal forecast | ICPAC GHACOF WRF downscaling (lagged ensemble, daily, ERA5 variable names) |
| ECMWF SEAS5 hindcasts | Copernicus Climate Data Store, `seasonal-original-single-levels`, `seasonal-monthly-pressure-levels` |
| CHIRPS | Climate Hazards Center, UC Santa Barbara — CHIRPS v2.0 monthly |
| Census indicators | Kenya National Bureau of Statistics, 2019 Kenya Population and Housing Census |
| Bean yields, farm practices | Sub-county agricultural records, Machakos and Makueni |
| Cropland | 2015 cropland classification |
| DEM / slope | Geomorpho90m, SRTM 30 m |
