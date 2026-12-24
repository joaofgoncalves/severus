# Convert Task to Data Frame

This function converts a task object into a data frame, where each
column represents a task parameter and the corresponding value.

## Usage

``` r
sev_task_to_df(task)
```

## Arguments

- task:

  A task object containing information about the task.

## Value

A data frame with two columns: "taskParam" representing the task
parameter names, and "taskValue" representing the corresponding task
values.

## Examples

``` r
config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
tasks  <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR", severityIndicator = "RBR",
                            burntAreaDataset = "MyFires", referenceYear = 2023,
                            postFireRef = 6, config = config)
task   <- sev_task_get(tasks, taskID = 1)
sev_task_to_df(task)
#>            taskParam                            taskValue
#> 1             taskID                                    1
#> 2            taskUID 6a4dd859-3bd3-4d2d-8675-e9764ee0648c
#> 3            satCode                                S2MSI
#> 4          procLevel                                  L2A
#> 5       modisProduct                                   NA
#> 6          baseIndex                                  NBR
#> 7  severityIndicator                                  RBR
#> 8   burntAreaDataset                              MyFires
#> 9      referenceYear                                 2023
#> 10        preFireRef                                    3
#> 11       preFireType                               moving
#> 12       postFireRef                                    6
#> 13       minFireSize                                   10
#> 14           crsCode                                32755
#> 15           crsName   WGS 84 / UTM zone 55S (EPSG:32755)
```
