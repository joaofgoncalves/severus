# Scales Landsat OLI surface reflectance imagery

This function scales the surface reflectance bands of Landsat OLI
imagery to their corresponding surface reflectance values using
pre-defined scaling factors and offsets. It applies the scaling to the
optical bands (Coastal, Blue, Green, Red, NIR, SWIR1, SWIR2) and adds
the scaled bands as new bands to the input image.

## Usage

``` r
sev_scale_lt_oli_sr(img)
```

## Arguments

- img:

  An Earth Engine image object representing Landsat OLI surface
  reflectance imagery.

## Value

An Earth Engine image object with the optical bands scaled to surface
reflectance values.

## Details

The function performs the following steps:

1.  Selects the optical bands (Coastal, Blue, Green, Red, NIR, SWIR1,
    SWIR2) from the input image using the `select` function.

2.  Scales the selected bands by multiplying them with a scaling factor
    (0.0000275) and subtracting an offset (-0.2) using the `multiply`
    and `add` functions.

3.  Adds the scaled bands as new bands to the input image using the
    `addBands` function.
