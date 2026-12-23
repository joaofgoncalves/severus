# Save a Google Earth Engine (GEE) status list to disk.

This function saves a GEE status list to disk as RDS and CSV files.

## Usage

``` r
sev_gee_save_status(task, geeStatusList, geeTaskPath)
```

## Arguments

- task:

  The GEE task object.

- geeStatusList:

  The GEE status list to be saved.

- geeTaskPath:

  The path to the GEE task folder where the files will be saved.

## Details

The function saves the GEE status list to disk in two formats: RDS and
CSV. It uses the `saveRDS` function to save the status list as an RDS
file, and `write.csv` to save it as a CSV file. The files are named
based on the task ID andtask UID to ensure uniqueness.
