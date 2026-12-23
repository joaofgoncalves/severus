# Metadata template

Creates the empty metadata table of a product, with the project and
contact details from the settings: `projectName`, `projectWebsite`,
`contactEntity`, `contactAddress` and `contactEmail` in
[`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).
See
[`sev_meta_update()`](https://joaofgoncalves.github.io/severus/reference/sev_meta_update.md)
for products that exist.

## Usage

``` r
sev_meta_template(config = sev_config_get())
```

## Arguments

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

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
#> 18         IgnitionDates                   
#> 19                Region                   
#> 20              FireYear                   
#> 21         ReferenceYear                   
#> 22         NumberOfFires                   
#> 23         FirstFireDate                   
#> 24          LastFireDate                   
#> 25           MinFireSize                   
#> 26      OverlappingFires                   
#> 27     SatCollectionData                   
#> 28          SatProcLevel                   
#> 29         SatColVersion                   
#> 30         CloudMaskUsed                   
#> 31       CloudMaskMethod                   
#> 32      OtherCorrections                   
#> 33             BaseIndex                   
#> 34      BaseIndexFormula                   
#> 35     SeverityIndicator                   
#> 36 SeverityIndicatorForm                   
#> 37        CompAggMeasure                   
#> 38           PreFireType                   
#> 39      PreFireRefPeriod                   
#> 40          PostFireType                   
#> 41     PostFireRefPeriod                   
#> 42           ControlArea                   
#> 43           ScaleFactor Multiply by 0.0001
#> 44           NoDataValue                   
#> 45     WindowsCompleteOn                   
#> 46         VersionNumber                   
#> 47     VersionFullNumber                   
```
