# Exposure information — cropland and rural population

In impact-based forecasting, **exposure** is what lies in the path of the hazard. Here that is the maize
and beans cropland, and the rural people who depend on it. These two notebooks prepare both layers
once; the yield and impact pipeline then overlays them with the forecast.

## Notebooks

### `Processing_Beans_Maize_Crop_Land_Information.ipynb` — where the crops are

**Method**
1. Start from the 2015 cropland classification raster (~30 m pixels, 0.00027°).
2. Set the classes that are not maize/beans cropland (codes **1, 6, 7, 8, 12**) to NoData. Class 4
   remains as maize & beans cropland.
3. Check that no removed class remains; report pixels, CRS and resolution.
4. Map the cropland inside the sub-county boundaries, with the pixel count and approximate area (km²).
5. Convert the cropland pixels to polygons (shapefile), for overlay with hazard and yield-change maps.

**Outputs** (in `outputs/Exposure_Information/`)

| File | Use |
|---|---|
| `Machakos_Makueni_crop_land_raster.tif` | cropland raster (maize & beans only) |
| `Machakos_Makueni_CropLand.shp` | cropland polygons. Read by `02` (cropland exposed to SPI classes) and `04` (cropland affected by yield change) |
| `Beans_Maize_Makueni_Machakos_Farmland_2015.png` / `.tif` | map |

### `Rural_Population_Density_Exposure_Information.ipynb` — who lives there

**Method**
1. Clip the gridded population density (people/km², ~1 km pixels) to the sub-county boundaries.
2. Look at the distribution, with a histogram and percentiles.
3. Classify each pixel by density: **Rural ≤ 300**, **Town/peri-urban 300–1,100**, **Urban > 1,100** people/km².
4. Keep only rural pixels. Farming households are assumed to live mainly in rural pixels.
5. Map the rural population density.

In the 2021 surface, about 87 % of pixels in Machakos and Makueni are rural.

**Outputs** (in `outputs/Exposure_Information/`)

| File | Use |
|---|---|
| `population_clipped.tif` | all population in the study area; `05` uses it for the total population per sub-county |
| `Machakos_Makueni_population_<pop_year>.tif` | rural pixels only; `05` uses it for people living on affected cropland |
| `Machakos_Makueni_Population_Density_Histogram.png`, `Machakos_Makueni_Rural_Population_<pop_year>.png` | figures |

## GeoTIFFs for the dashboard

Each map PNG has a GeoTIFF of its values in a `geotiff/` folder next to it, same name, one band per panel
(conventions and class codes: root `README.md`, "Dashboard layers"). Cropland map (code 1 = maize & beans cropland, on the 30 m cropland grid) and rural population density map (people/km², rural pixels only, on the population grid). Both keep their source raster's grid and CRS.

## Inputs and settings

| Item | Where |
|---|---|
| Cropland classification 2015 | `files.cropland_raster` in `config.yaml` |
| Population density raster | `files.population_density` |
| Sub-county shapefile | `files.subcounty_shp` |
| Population year (in the output file name) | `exposure.pop_year` |
| Removed cropland classes, density thresholds, map style | in the notebooks |

Run: `./run_pipeline.sh exposure`, or open each notebook. Run before `Yield_Forecasting_and_Impacts/02`.

## Limitations

- The cropland map is from 2015. Cropland has since expanded and shifted, and the class does not
  separate maize from beans.
- Area from a geographic raster is approximate (pixel size varies with latitude). The notebook uses the
  mean latitude.
- The rasters hold density (people/km²), not counts. `05` converts each pixel to people (density × the
  pixel's area in km², ~0.86 km² here) before summing. Pixels are ~1 km, so on small cropland patches
  the sum depends on which pixel centres fall inside the cropland.
- The 300 / 1,100 people/km² thresholds are a common rural/urban split. Check them against the census
  definition used locally.
