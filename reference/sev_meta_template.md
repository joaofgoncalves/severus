# Metadata template

Creates the empty metadata table of a product, with the project details
from the settings.

## Usage

``` r
sev_meta_template(config = sev_config_get())
```

## Arguments

- config:

  Settings created with [`sev_config()`](sev_config.md).

## Value

A data frame with the columns `Parameter` and `Value`.

## Examples

``` r
sev_meta_template(sev_config(projectName = "My project"))
#>                Parameter              Value
#> 1         ProjectAcronym                SEV
#> 2            ProjectName         My project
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
#> 18         ReferenceYear                   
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
