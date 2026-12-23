# Fill the gaps of Landsat-7 images

Since May 2003, Landsat-7 images have gaps between scan lines. This
function fills them with the mean of the pixels around. All other pixels
keep their values, and clouds stay masked.

## Usage

``` r
sev_fill_lt7(img)
```

## Arguments

- img:

  An Earth Engine image after
  [`sev_mask_clouds_lt7()`](https://joaofgoncalves.github.io/severus/reference/sev_mask_clouds_lt7.md).

## Value

The image with its optical bands filled.
