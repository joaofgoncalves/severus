# Calculate TCTG (Tasseled Cap Transformation Greenness) for Landsat-8 and 9

Calculates the TCTG (Tasseled Cap Transformation Greenness) for
Landsat-8/9 images using the Blue, Green, Red, NIR, SWIR1, and SWIR2
bands.

## Usage

``` r
sev_calc_tctg_l8(img)
```

## Arguments

- img:

  An input image containing the Blue, Green, Red, NIR, SWIR1, and SWIR2
  bands.

## Value

An image containing the TCTG values.

## Details

The TCTG is calculated using a specific formula.
