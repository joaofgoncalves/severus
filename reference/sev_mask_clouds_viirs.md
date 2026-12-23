# Masks clouds in VIIRS vegetation products

Keeps the pixels that the band `pixel_reliability` rates from 0
(excellent) to 3 (marginal). Clouds, cloud shadows and snow are removed.

## Usage

``` r
sev_mask_clouds_viirs(img, dilated = TRUE, snow = FALSE)
```

## Arguments

- img:

  An Earth Engine image from
  [`sev_gee_collection()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_collection.md),
  with the `QA` band.

- dilated, snow:

  Not used: these products always mask snow, and do not identify the
  pixels next to clouds.

## Value

The image with clouds masked.

## Details

Compared with Landsat 8 in four regions, pixels rated 0 to 3 were
equally good, and those rated as shadow, snow or cloud were worse.
