# Fill Metadata Template

This function fills in a metadata template with values from a metadata
list.

## Usage

``` r
sev_meta_fill(metaTemplate, metaList)
```

## Arguments

- metaTemplate:

  The metadata template data frame.

- metaList:

  The metadata list containing parameter-value pairs.

## Value

The filled metadata template with updated values.

## Examples

``` r
sev_meta_fill(sev_meta_template(), list(ReferenceYear = 2025))
#>                Parameter              Value
#> 1         ProjectAcronym                SEV
#> 2            ProjectName                   
#> 3         ProjectWebsite                   
#> 4          ContactEntity                   
#> 5         ContactAddress                   
#> 6           ContactEmail                   
#> 7            ProductType                   
#> 8            ProductName                   
#> 9      SpatialResolution                   
#> 10    TemporalResolution                   
#> 11        CoordRefSystem                   
#> 12       CalculationDate                   
#> 13  CalculationPlatforms                   
#> 14      BurntAreaDataset                   
#> 15   BurntAreaDatasetURL                   
#> 16         ReferenceYear               2025
#> 17           MinFireSize                   
#> 18     SatCollectionData                   
#> 19          SatProcLevel                   
#> 20         SatColVersion                   
#> 21         CloudMaskUsed                   
#> 22       CloudMaskMethod                   
#> 23      OtherCorrections                   
#> 24             BaseIndex                   
#> 25      BaseIndexFormula                   
#> 26     SeverityIndicator                   
#> 27 SeverityIndicatorForm                   
#> 28        CompAggMeasure                   
#> 29           PreFireType                   
#> 30      PreFireRefPeriod                   
#> 31          PostFireType                   
#> 32     PostFireRefPeriod                   
#> 33           ScaleFactor Multiply by 0.0001
#> 34           NoDataValue                   
#> 35     WindowsCompleteOn                   
#> 36         VersionNumber                   
#> 37     VersionFullNumber                   
```
