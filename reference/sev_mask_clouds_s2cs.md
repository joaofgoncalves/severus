# Mask clouds in Sentinel-2 with Cloud Score+

Keeps the pixels that Google's Cloud Score+ rates as clear. It covers
all Sentinel-2 images since 2015, while the older QA60 band is
incomplete from January 2022 to February 2024: in most regions it marks
clouds as clear.

## Usage

``` r
sev_mask_clouds_s2cs(img, threshold = 0.6, snow = FALSE)
```

## Arguments

- img:

  An Earth Engine image from
  [`sev_gee_collection()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_collection.md),
  with the `CS` band.

- threshold:

  Minimum score, from 0 (cloudy) to 1 (clear). Higher values remove more
  haze and shadow, but also leave fewer images.

- snow:

  Also mask snow? Needs the scene classification of level 2 images.

## Value

An Earth Engine image with the other pixels masked.
