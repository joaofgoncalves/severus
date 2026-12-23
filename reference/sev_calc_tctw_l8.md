# Calculate TCTW (Tasseled Cap Transformation Wetness) for Landsat-8/9

Calculates the TCTW (Tasseled Cap Transformation Wetness) for Landsat-8
images using the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.

## Usage

``` r
sev_calc_tctw_l8(img)
```

## Arguments

- img:

  An input image containing the Blue, Green, Red, NIR, SWIR1, and SWIR2
  bands.

## Value

An image containing the TCTW values.

## Details

The TCTW is calculated using a specific formula.
