# Export Metadata to JSON

This function exports a data frame to a prettified JSON file.

## Usage

``` r
sev_meta_write_json(x, outFilePath)
```

## Arguments

- x:

  The data frame to be exported.

- outFilePath:

  The file path for the JSON output file.

## Value

Nothing. The file is saved.

## Examples

``` r
sev_meta_write_json(head(iris), tempfile(fileext = ".json"))
```
