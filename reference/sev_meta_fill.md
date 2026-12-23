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
#> 9          ProductStatus                   
#> 10     SpatialResolution                   
#> 11    TemporalResolution                   
#> 12        CoordRefSystem                   
#> 13       CalculationDate                   
#> 14  CalculationPlatforms                   
#> 15        ProcessingUsed                   
#> 16      BurntAreaDataset                   
#> 17   BurntAreaDatasetURL                   
#> 18         ReferenceYear               2025
#> 19         NumberOfFires                   
#> 20         FirstFireDate                   
#> 21          LastFireDate                   
#> 22           MinFireSize                   
#> 23     SatCollectionData                   
#> 24          SatProcLevel                   
#> 25         SatColVersion                   
#> 26         CloudMaskUsed                   
#> 27       CloudMaskMethod                   
#> 28      OtherCorrections                   
#> 29             BaseIndex                   
#> 30      BaseIndexFormula                   
#> 31     SeverityIndicator                   
#> 32 SeverityIndicatorForm                   
#> 33        CompAggMeasure                   
#> 34           PreFireType                   
#> 35      PreFireRefPeriod                   
#> 36          PostFireType                   
#> 37     PostFireRefPeriod                   
#> 38           ScaleFactor Multiply by 0.0001
#> 39           NoDataValue                   
#> 40     WindowsCompleteOn                   
#> 41         VersionNumber                   
#> 42     VersionFullNumber                   
```
