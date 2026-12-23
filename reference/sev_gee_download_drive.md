# Download a Google Earth Engine (GEE) task result from Google Drive

This function downloads a GEE task result from Google Drive to a local
folder.

## Usage

``` r
sev_gee_download_drive(geeTask, outFolder, dataFormat = "tif")
```

## Arguments

- geeTask:

  The GEE task object or GEE status list.

- outFolder:

  The output folder to save the downloaded file.

- dataFormat:

  The format of the downloaded file (default is "tif").

## Value

The path to the downloaded file if successful, NULL otherwise.

## Details

The function first checks the status of the GEE task using the
`sev_gee_task_status` function. If the task is in the "COMPLETED" state,
it proceeds to download the result from Google Drive to the specified
`outFolder`. The downloaded file is named based on the task description
and the specified `dataFormat`.

If the input `geeTask` is a GEE task object of class `"ee.batch.Task"`,
the function calls `ee_drive_to_local` the task has already been
completed and calls `ee_drive_to_local` directly.

The function returns the path to the downloaded file if the download is
successful. Otherwise, it returns NULL.

## See also

[`sev_gee_task_status`](sev_gee_task_status.md),
[`rgee::ee_drive_to_local()`](https://r-spatial.github.io/rgee/reference/ee_drive_to_local.html)
