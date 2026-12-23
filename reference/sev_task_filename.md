# Generate Task Filename

This function generates a filename for a given task based on its
properties and the project settings.

## Usage

``` r
sev_task_filename(task, config = sev_config_get())
```

## Arguments

- task:

  A task object containing information about the task.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

A character string representing the generated filename for the task.

## Examples

``` r
config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
tasks  <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR", severityIndicator = "RBR",
                            burntAreaDataset = "MyFires", referenceYear = 2023,
                            postFireRef = 6, config = config)
task   <- sev_task_get(tasks, taskID = 1)
sev_task_filename(task, config)
#> [1] "SEV_RBR_NBR_S2MSI_MF2023_R003P006_32755_v03"
```
