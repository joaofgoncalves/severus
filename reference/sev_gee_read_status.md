# Read a Google Earth Engine (GEE) status list from disk.

This function reads a GEE status list from disk in RDS format.

## Usage

``` r
sev_gee_read_status(task, geeTaskPath)
```

## Arguments

- task:

  The GEE task object.

- geeTaskPath:

  The path to the GEE task folder where the status list is stored.

## Value

The GEE status list read from disk.

## Details

The function reads the GEE status list from disk using the `readRDS`
function. It assumes that the status list was previously saved in the
specified `geeTaskPath` using the `sev_gee_save_status` function.
