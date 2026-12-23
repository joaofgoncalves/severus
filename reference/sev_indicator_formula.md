# Get the Severity Indicator Formula

This function generates the formula for a severity indicator based on
the selected spectral index (spi) and severity indicator (si). Available
options are delta, Relative delta and Relativized Burn Ratio.

## Usage

``` r
sev_indicator_formula(spi, si)
```

## Arguments

- spi:

  The selected spectral index.

- si:

  The selected severity indicator.

## Value

The formula for the severity indicator based on the selected spectral
index and severity indicator.

## Examples

``` r
formula <- sev_indicator_formula("NDVI", "DELTA")
```
