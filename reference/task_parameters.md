# Read the parameters of a task

Each function returns one parameter of a task.

## Usage

``` r
sev_sat_code(x)

sev_proc_level(x)

sev_modis_product(x)

sev_base_index(x)

sev_severity_indicator(x)

sev_ba_dataset(x)

sev_reference_year(x)

sev_pre_fire_ref(x)

sev_pre_fire_type(x)

sev_post_fire_ref(x)

sev_min_fire_size(x)

sev_crs_code(x)

sev_crs_name(x)

sev_task_status(x, taskStep, ...)
```

## Arguments

- x:

  An object of class `task`, from [`sev_task_get()`](sev_task_get.md).

- taskStep:

  Processing stage: `"main"`, `"gee"`, `"post"`, `"meta"` or `"close"`.

- ...:

  Not used.

## Value

The value of the parameter.
