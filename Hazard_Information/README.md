# Hazard information :rainfall and SPI

**Notebook:** `Climate_Forecast_and_SPI_Information.ipynb`

## What it answers

1. **What is normal here?** Long-term annual and seasonal rainfall from CHIRPS observations.
2. **Is it changing?** Rainfall trends per decade for the MAM and OND seasons, and where they are
   statistically significant.
3. **What does the forecast say?** Total forecast rainfall for the season, and the **Standardized
   Precipitation Index (SPI)**, which says how dry or wet the forecast season is compared with the
   1981–2020 climate.

The SPI raster from this notebook is the hazard layer for the yield and exposure pipeline (`02`).

## Method

| Step | What is done |
|---|---|
| Climatology | CHIRPS v2.0 monthly rainfall clipped to the study area. Annual totals and their long-term mean |
| Trends | Seasonal totals for MAM (Mar–May) and OND (Oct–Dec) each year. Per-pixel Mann–Kendall test with Sen's slope, reported in mm per decade. Pixels with p < 0.05 are marked significant |
| Forecast rainfall | WRF daily rainfall summed to monthly and seasonal totals for the selected season and year |
| SPI | (1) monthly totals; (2) 3-month running sums (SPI-3; SPI-4 for JJAS); (3) a gamma distribution fitted per calendar month to CHIRPS 1981–2020, with the share of zero-rain months handled separately; (4) forecast running sums converted to a cumulative probability on that distribution, then to a standard normal value; (5) the monthly SPI values averaged over the season months |
| Classes | ICPAC localised SPI thresholds (below), mapped and saved as rasters |

Because SPI is standardised against the local climate, 0 means a normal season for that place.
A value of −1 is drier than about 84 % of past seasons; +1 is wetter than about 84 %.

## How to read the outputs

**SPI classes (ICPAC localised thresholds).** Eleven classes are computed and shown as eight on the maps:

| SPI | Class | Map class |
|---|---|---|
| > 2.00 | Extremely Wet | Extremely Wet |
| 1.50 to 2.00 | Very Wet | Very Wet |
| 0.84 to 1.50 | Moderately Wet | Moderately Wet |
| 0.43 to 0.84 | Slightly Wet | Moderately Wet |
| 0.09 to 0.43 | Near Normal Wet | Near Normal |
| −0.09 to 0.09 | Near Normal | Near Normal |
| −0.43 to −0.09 | Mild Drought | Mild Drought |
| −0.84 to −0.43 | Moderate Drought | Moderate Drought |
| −1.50 to −0.84 | Severe Drought | Severe Drought |
| −2.00 to −1.50 | Extreme Drought | Extreme Drought |
| ≤ −2.00 | Exceptional Drought | Extreme Drought |

Each class includes its upper bound: SPI −0.84 is Severe Drought, SPI +2.00 is Very Wet.

`Yield_Forecasting_and_Impacts/02_Hazard_Exposure_SPI` uses the same thresholds and the same 8 map classes
(since 10 November 2026), so a pixel gets the same class in both notebooks.

**Trend maps:** colour shows mm per decade. A separate raster (`_Significant_Trends_p005.tif`) keeps only
pixels where the trend is significant (p < 0.05).

## Outputs

In `outputs/Hazard_Information/`:

| Folder | Contents |
|---|---|
| `Drought Severity/` | annual mean rainfall map and rasters (`<county>_Annual_Mean_Precip_*`, `_Annual_Rainfall_Climatology_*`); MAM/OND decadal trend figure and rasters (`_Rainfall_Trend_mm_per_decade.tif`, `_MK_pvalues.tif`, `_Significant_Trends_p005.tif`); forecast seasonal total rainfall map |
| `SPI/` | `<county>_SPI3_<season>_<year>_continuous.tif` (used by `02`) and `.png`; `<county>_SPI3_<season>_<year>_classification.tif` and `.png`; `<county>_SPI3_<season>_<year>.tif` |
| `Seasonal_Rainfall/` | created but not used at present |

## GeoTIFFs for the dashboard

Each map PNG has a GeoTIFF of its values in a `geotiff/` folder next to it, same name, one band per panel
(conventions and class codes: root `README.md`, "Dashboard layers"). Annual rainfall climatology, MAM and OND decadal trend (4 bands: MAM and OND trend in mm/decade, MAM and OND Mann–Kendall p-value), seasonal forecast rainfall, SPI-3 continuous, and SPI-3 classes (codes 1 Extreme Drought … 8 Extremely Wet, study area only).

**Use the `geotiff/` files for the dashboard.** Two older outputs of this notebook are kept as they were but should not be used as layers: `*_Annual_Rainfall_Climatology_*.tif` and `*_Annual_Mean_Precip_1_*.tif` are georeferenced on cell centres (shifted by half a cell) with no NoData; `*_SPI3_*_classification.tif` holds −3 (Extreme Drought) outside the study area. The `.tif` files saved next to the PNGs with `format='tiff'` are pictures, not GeoTIFFs.

## Inputs and settings

| Item | Where |
|---|---|
| WRF daily forecast (`tp`) | `files.wrf` in `config.yaml` |
| CHIRPS v2.0 monthly | `files.chirps` |
| Sub-county shapefile | `files.subcounty_shp` |
| County, season (MAM / JJAS / OND), year | `study_area.county`, `season.name`, `season.year` |
| SPI baseline period | `climatology.start`, `climatology.end` (1981–2020) |
| Grid resolution, buffer, SPI thresholds | in the notebook |

Run: `./run_pipeline.sh hazard`, or open the notebook. Run it before `Yield_Forecasting_and_Impacts/02`.

## Limitations

- **WRF is compared with a CHIRPS climatology.** Any systematic wet or dry bias in WRF shows up directly
  as SPI. A WRF hindcast climatology, or bias correction against CHIRPS, would remove this.
- SPI-3 for October also uses the August and September forecast, so the forecast file must start at least
  two months before the season. If it starts part-way through a month (the 2026 file starts in early
  August), that month's total is short, which pulls the first SPI-3 value towards dry.
- The SPI cut-off between "normal" and "mild drought" is narrow (±0.09–0.43). Small forecast differences
  can change the class.
- Trends use 1981 onwards. A significant trend at one pixel is not, on its own, evidence of a regional
  change.

## References

- McKee T.B., Doesken N.J., Kleist J. (1993). The relationship of drought frequency and duration to time scales. *8th Conference on Applied Climatology*.
- Funk C. et al. (2015). The climate hazards infrared precipitation with stations (CHIRPS). *Scientific Data* 2.
- Mann H.B. (1945); Kendall M.G. (1975); Sen P.K. (1968) — trend test and slope estimator.
