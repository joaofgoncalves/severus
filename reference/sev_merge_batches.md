# Join batches into products

Joins the files of all batches and saves each layer in its own file.
Where fires of two batches overlap, the most recent one is kept, as
inside each batch.

## Usage

``` r
sev_merge_batches(files, outPaths, COG = FALSE)
```

## Arguments

- files:

  Paths of the files exported for the batches.

- outPaths:

  Paths of the new files, named with the layers to save: severity
  indicators, `DATE`, `NPRE` or `NPOST`.

- COG:

  Add tiles and overviews for faster display? (default: FALSE)

## Value

`outPaths`, invisibly.
