# Masks clouds in Harmonized Landsat Sentinel-2 (HLS) images

Removes clouds and cloud shadows with the `Fmask` band, which is the
same for the Landsat (L30) and Sentinel-2 (S30) parts of HLS.

## Usage

``` r
sev_mask_clouds_hls(img, dilated = TRUE, snow = FALSE)
```

## Arguments

- img:

  An Earth Engine image from
  [`sev_gee_collection()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_collection.md),
  with the `QA` band.

- dilated:

  Also remove pixels next to clouds and shadows?

- snow:

  Also remove snow and ice?

## Value

The image with clouds masked.
