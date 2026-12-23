# Check Validity of Parameter Values

Checks the values of a task parameter against
[`sev_task_values()`](https://joaofgoncalves.github.io/severus/reference/sev_task_values.md).

## Usage

``` r
sev_check_values(value, what, verbose = TRUE, config = sev_config_get())
```

## Arguments

- value:

  The value(s) to be checked.

- what:

  Name of the parameter.

- verbose:

  Display a message when a parameter cannot be checked? Default is TRUE.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

TRUE if all values are valid, FALSE otherwise.

## Examples

``` r
sev_check_values(c("NBR", "NDVI"), "baseIndex")
#> [1] TRUE
sev_check_values("XYZ", "baseIndex")
#> [1] FALSE
```
