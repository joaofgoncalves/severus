# Generate the Product Name

This function generates a product name based on the provided parameters.

## Usage

``` r
sev_product_name(
  ProjectAccronym,
  SeverityIndicator,
  BaseIndex,
  SatCode,
  BurntAreaDataset,
  ReferenceYear,
  RefPeriods,
  CRScode,
  addCalcDate = FALSE,
  VersionNumber
)
```

## Arguments

- ProjectAccronym:

  A character string representing the project acronym.

- SeverityIndicator:

  A character string representing the severity indicator.

- BaseIndex:

  A character string representing the base index.

- SatCode:

  A character string representing the satellite code.

- BurntAreaDataset:

  Short code of the burned area dataset, as set in
  [`sev_dataset()`](https://joaofgoncalves.github.io/severus/reference/sev_dataset.md).

- ReferenceYear:

  A character string representing the reference year.

- RefPeriods:

  A character string representing the reference periods.

- CRScode:

  EPSG code of the product.

- addCalcDate:

  A logical value indicating whether to include the calculation date in
  the product name. Default is FALSE.

- VersionNumber:

  A character string representing the version number.

## Value

A character string representing the generated product name.

## Examples

``` r
sev_product_name("SEV", "RBR", "NBR", "S2MSI", "MF", 2025, "R003P003", "32755",
                 VersionNumber = "v03")
#> [1] "SEV_RBR_NBR_S2MSI_MF2025_R003P003_32755_v03"
```
