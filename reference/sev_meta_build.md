# Metadata of a product

Describes how a product was made: data, methods, dates and settings.

## Usage

``` r
sev_meta_build(task, config = sev_config_get())
```

## Arguments

- task:

  An object of class `task`, from
  [`sev_task_get()`](https://joaofgoncalves.github.io/severus/reference/sev_task_get.md).

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

A data frame with the columns `Parameter` and `Value`.

## See also

[`sev_meta_write()`](https://joaofgoncalves.github.io/severus/reference/sev_meta_write.md)
to save it.

## Examples

``` r
config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
tasks  <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR",
                            severityIndicator = "RBR", burntAreaDataset = "MyFires",
                            referenceYear = 2020, postFireRef = 3, config = config)
meta <- sev_meta_build(sev_task_get(tasks, taskID = 1), config)
head(meta)
#>        Parameter Value
#> 1 ProjectAcronym   SEV
#> 2    ProjectName      
#> 3 ProjectWebsite      
#> 4  ContactEntity      
#> 5 ContactAddress      
#> 6   ContactEmail      
```
