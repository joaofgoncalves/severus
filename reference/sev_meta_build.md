# Metadata of a product

Describes how a product was made: data, methods, dates and settings.

## Usage

``` r
sev_meta_build(task, config = sev_config_get())
```

## Arguments

- task:

  An object of class `task`, from [`sev_task_get()`](sev_task_get.md).

- config:

  Settings created with [`sev_config()`](sev_config.md).

## Value

A data frame with the columns `Parameter` and `Value`.

## See also

[`sev_meta_write()`](sev_meta_write.md) to save it.
