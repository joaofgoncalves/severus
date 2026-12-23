# Retrieve the status of a Google Earth Engine (GEE) task and convert it to an R list object

This function retrieves the status of a GEE task and converts it to an R
list object.

## Usage

``` r
sev_gee_task_status(geeTask)
```

## Arguments

- geeTask:

  The GEE task object.

## Value

A list containing the task status and additional parameters for the
download function.

## Details

The function checks the status of the GEE task using
`ee$batch$Task$status(geeTask)` and converts the result from Python to
an R list object using the `ee_utils_py_to_r` function. It then adds
extra parameters to the output list, such as the file export options,
filename prefix, and file format, which are needed for the download
function but cannot be stored directly from the GEE task object.

If the task has finished and the `"destination_uris"` field exists in
the output list, the function retrieves the basename of the URI for the
Google Drive file and stores it as `basename_uri`.

## See also

[`rgee::ee_utils_py_to_r()`](https://r-spatial.github.io/rgee/reference/ee_utils_py_to_r.html)

## Examples

``` r
if (FALSE) { # \dontrun{
# Assuming 'geeTask' is a valid GEE task object
sev_gee_task_status(geeTask)
} # }
```
