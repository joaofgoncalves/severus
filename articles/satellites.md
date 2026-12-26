# Choose the satellite and the index

This guide helps to choose the satellite and the spectral index, and
shows how to use an index of your own. If you only want a good start:
Sentinel-2 (`S2MSI`) with `NBR`.

## Satellites

| If you need | Use |
|----|----|
| Detail, for fires since 2018 in Europe, and since about 2020 elsewhere | `S2MSI` |
| Fires since the 1980s | `LTH`: all Landsat satellites joined |
| The best chance of clear images, for example in the tropics | `HLS`: Landsat and Sentinel-2 joined |
| Very large areas and long series | `MOD` or `MYD`, and `VIIRS` for the years after |

![Years with images of each satellite, from Landsat 5 in 1984 to the
ones of today. The dates are in the table
below.](satellites_files/figure-html/sensors-1.png)

Years with images of each satellite, and pixel size. Arrows: still
working.

All the options, with their dates:

| Code | MODIS product | Name | Pixel (m) | From | To |
|:---|:---|:---|---:|:---|:---|
| S2MSI |  | Sentinel-2a/b/c/MSI | 20 | 2017-03-28 | now |
| L5TM |  | Landsat-5/TM | 30 | 1984-03-16 | 2012-05-05 |
| L7ETM |  | Landsat-7/ETM+ | 30 | 1999-05-28 | 2024-01-19 |
| L8OLI |  | Landsat-8/OLI | 30 | 2013-03-18 | now |
| L9OLI |  | Landsat-9/OLI | 30 | 2021-10-31 | now |
| LTH |  | Landsat Harmonized (LT-5,7,8,9) | 30 | 1984-03-16 | now |
| HLS |  | Harmonized Landsat Sentinel-2 (L30 and S30) | 30 | 2013-04-11 | now |
| HLSL30 |  | Landsat-8/9 of HLS | 30 | 2013-04-11 | now |
| HLSS30 |  | Sentinel-2 of HLS | 30 | 2015-11-28 | now |
| MOD | MOD09A1 | Terra/MODIS | 500 | 2000-02-18 | 2026-12-01 |
| MOD | MOD13Q1 | Terra/MODIS | 250 | 2000-02-18 | 2026-12-01 |
| MYD | MYD09A1 | Aqua/MODIS | 500 | 2002-07-04 | now |
| MYD | MYD13Q1 | Aqua/MODIS | 250 | 2002-07-04 | now |
| VIIRS |  | VIIRS of S-NPP and NOAA-21 | 500 | 2012-01-17 | now |
| VNP13A1 |  | S-NPP/VIIRS | 500 | 2012-01-17 | now |
| VJ213A1 |  | NOAA-21/VIIRS | 500 | 2023-02-10 | now |

Three things to know:

- **Do not mix satellites in one series.** Their bands and pixel sizes
  differ, so the values differ too. Use the same one for all years that
  you compare.
- **Small fires need small pixels.** A fire of 10 hectares has about 250
  pixels of Sentinel-2, 110 of Landsat and less than one of MODIS at 500
  m.
- **Terra stopped in December 2026**, and Aqua will follow. `VIIRS`
  continues the series, but starts in 2012: compare it with MODIS in the
  years that have both before you change.

`procLevel = "L1C"` uses reflectance without atmospheric correction. For
Sentinel-2 it starts in 2015, so it can be used for fires since 2016.

## More clear images

Where clouds are frequent, a window of 3 months can have few clear
images, or none. You can:

- use `HLS`, or `LTH` for older fires. In a fire of December 2019 in
  Australia, when smoke covered the region for weeks, the Sentinel-2
  part of HLS had data in 39% of the pixels, and both parts together in
  all;
- use longer windows, such as `preFireRef = 6`;
- save the number of clear images with
  `extraLayers = c("NPRE", "NPOST")`, and leave out pixels with too few.

> **In cold regions, use `maskSnow = TRUE`** and choose windows without
> snow. For a fire of June, those that end 3 and 15 months after it are
> in summer. Windows of winter will have no data. The fire in Canada, in
> [Follow a fire over
> time](https://joaogoncalves.cc/severus/articles/follow.html#four-fires-in-four-climates),
> shows what snow does.

## Spectral indices

| Code | Name | Formula |
|:---|:---|:---|
| NBR | Normalized Burn Ratio | `(NIR - SWIR2) / (NIR + SWIR2)` |
| NDVI | Normalized Difference Vegetation Index | `(NIR - Red) / (NIR + Red)` |
| EVI | Enhanced Vegetation Index | `2.5*((NIR - Red) / ((NIR + 6 * Red - 7.5 * Blue) + 1))` |
| NBRSWIR | Normalized Burn Ratio SWIR (Liu, et al 2020) | `-1*((SWIR2 - SWIR1 - 0.02) / (SWIR2 + SWIR1 + 0.1))` |
| MIRBI | Mid-Infrared Burn Index | `-1*(10 * SWIR2 - 9.8 * SWIR1 + 2)` |
| CSI | Char Soil Index | `NIR / SWIR2` |
| NBRP | Normalized Burn Ratio plus (Alcaras, 2022) | `-1*((SWIR2 - NIR - GREEN - BLUE) / (SWIR2 + NIR + GREEN + BLUE))` |
| BAI | Burned Area Index | `-1 / (pow(0.1 - RED,2) + pow(0.06 - NIR,2))` |
| NBR2 | Normalized Burn Ratio 2 | `(SWIR1 - SWIR2) / (SWIR1 + SWIR2)` |
| SAVI | Soil-Adjusted Vegetation Index | `(1 + L) * (NIR - RED) / (NIR + RED + L); L=0.5` |
| NDWI | Normalized Difference Water Index | `(NIR - SWIR1) / (NIR + SWIR1)` |

Also available: `GEMI`, `MSAVI` and tasselled cap (`TCTB`, `TCTG` and
`TCTW`: brightness, greenness and wetness).

NBR is the usual choice for burn severity. NDVI and EVI follow the green
vegetation, which often recovers sooner. NDWI and `TCTW` follow the
water in plants and soil; `TCTW` is for forest. `TCTB` (brightness) says
little about severity.

> **Sign.** Severity is the index before the fire minus the one after,
> and burned areas have positive values. Indices that rise after a fire,
> such as `BAI` and `MIRBI`, are multiplied by -1 for this.

> **Indicators.** Every index is calculated with `DELTA`. `RBR` and
> `RDT` are only for the burn ratios: `NBR`, `NBR2`, `NBRSWIR` and
> `NBRP`. See [which indicator with which
> index](https://joaogoncalves.cc/severus/articles/methods.html#from-images-to-severity).

## Your own index

Write a formula with the names of the bands:

``` r

index <- sev_index("NBRE", "(RE3 - SWIR2) / (RE3 + SWIR2)", "NBR with the red edge")

config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755,
                     indices  = index)

task <- function(satCode){
  sev_task_get(sev_task_generate(
    satCode = satCode, baseIndex = "NBRE", severityIndicator = "DELTA",
    burntAreaDataset = "MyFires", referenceYear = 2023, postFireRef = 6,
    config = config), taskID = 1)
}
```

The package checks if each satellite has the bands:

``` r

sev_task_check(task("S2MSI"), config)$ok
#> [1] TRUE
sev_task_check(task("L8OLI"), config)$problems
#> [1] "L8OLI does not have the bands for NBRE: RE3."
```

If your index rises after a fire, multiply it by -1. Your index is
calculated with `DELTA`: `RBR` and `RDT` were designed for NBR.

The formula is written to the metadata and kept in each job, so changing
it later does not alter products that are already planned.
