# Create Tasks Table

This function creates an empty tasks table with predefined columns to
store task-related information.
[`sev_task_generate()`](https://joaofgoncalves.github.io/severus/reference/sev_task_generate.md)
makes one that is filled.

## Usage

``` r
sev_task_table(n)
```

## Arguments

- n:

  The number of rows to create in the tasks table.

## Value

A data frame representing the tasks table with empty columns.

## Examples

``` r
names(sev_task_table(1))
#>  [1] "taskID"            "taskUID"           "satCode"          
#>  [4] "procLevel"         "modisProduct"      "baseIndex"        
#>  [7] "severityIndicator" "burntAreaDataset"  "referenceYear"    
#> [10] "preFireRef"        "preFireType"       "postFireRef"      
#> [13] "minFireSize"       "crsCode"           "crsName"          
```
