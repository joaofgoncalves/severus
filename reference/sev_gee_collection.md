# Get an Earth Engine image collection

Retrieves the Earth Engine image collection based on the satellite code,
processing level, and MODIS product (if applicable).

## Usage

``` r
sev_gee_collection(satCode = "S2MSI", procLevel = "L2A", modisProduct = NULL)
```

## Arguments

- satCode:

  Character. Satellite code specifying the satellite mission. Supported
  values are "S2MSI" (Sentinel-2), "MOD" (MODIS), "MYD" (Aqua/MODIS),
  "MCD" (Combined Aqua/Terra MODIS), "L5TM" (Landsat-5/TM), "L7ETM"
  (Landsat-7/ETM), "L8OLI" (Landsat-8/OLI), "L9OLI" (Landsat-9/OLI),
  "HLSL30" and "HLSS30" (Harmonized Landsat Sentinel-2), "VNP13A1"
  (S-NPP/VIIRS) and "VJ213A1" (NOAA-21/VIIRS).

- procLevel:

  Character. Processing level of the satellite imagery. Supported values
  depend on the satellite mission. For Sentinel-2, supported values are
  "L2A" and "L1C". For Landsat missions, supported values are "L2A" and
  "L1C". Default is "L2A".

- modisProduct:

  Character. MODIS product code specifying the specific product to
  retrieve. Required for MODIS and Aqua/MODIS missions. Supported values
  depend on the satellite mission. Default is NULL.

## Value

An Earth Engine image collection corresponding to the specified
satellite mission, processing level, and MODIS product (if applicable).

## Examples

``` r
if (FALSE) { # \dontrun{
# Retrieve Sentinel-2 Level-2A image collection
s2_collection <- sev_gee_collection(satCode = "S2MSI", procLevel = "L2A")

# Retrieve MODIS MOD09A1 image collection
modis_collection <- sev_gee_collection(satCode = "MOD", modisProduct = "MOD09A1")
} # }
```
