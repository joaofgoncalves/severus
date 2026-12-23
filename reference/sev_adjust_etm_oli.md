# Radiometric corrections between Landsat TM/ETM and OLI sensors

Converts/merges Landsat Thematic Mapper (TM) and Enhanced Thematic
Mapper Plus (ETM+) imagery to Operational Land Imager (OLI) reflectance
using the provided coefficients.

## Usage

``` r
sev_adjust_etm_oli(img)
```

## Arguments

- img:

  An Earth Engine image object representing Landsat TM/ETM+ imagery.

## Value

An Earth Engine image object representing Landsat OLI reflectance.

## Examples

``` r
if (FALSE) { # \dontrun{
# Convert Landsat ETM+ image to OLI reflectance
etm_image <- ee$Image('LANDSAT/LE07/C01/T1_SR/LE07_044034_20181028')
oli_image <- sev_adjust_etm_oli(etm_image)
} # }
```
