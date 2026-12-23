# Get a single task by its identifiers

Finds one task in a task table by any of its identifiers. If several
identifiers are given, the task must match all of them.

## Usage

``` r
sev_task_get(
  taskTable = NULL,
  taskID = NULL,
  taskUID = NULL,
  geeTaskID = NULL,
  geeTaskCode = NULL,
  postProcTaskID = NULL,
  closingTaskID = NULL,
  taskTablePath
)
```

## Arguments

- taskTable:

  A data frame with the task table. If not provided, it is read from
  taskTablePath.

- taskID:

  The ID of the task (row number given when it was created).

- taskUID:

  The unique ID of the task.

- geeTaskID:

  The ID of the GEE stage.

- geeTaskCode:

  The task code given by Google Earth Engine.

- postProcTaskID:

  The ID of the post-processing stage.

- closingTaskID:

  The ID of the closing stage.

- taskTablePath:

  The path to the task table file.

## Value

A data frame with one row and the additional class `task`.

## Examples

``` r
config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
tasks <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR",
                           severityIndicator = "RBR", burntAreaDataset = "MyFires",
                           referenceYear = 2024, postFireRef = c(3, 6),
                           config = config)
task <- sev_task_get(tasks, taskID = 2)
sev_post_fire_ref(task)
#> [1] 6
```
