# Save fires as an Earth Engine asset

Copies burned area polygons to a table asset of your account. It is not
needed to run jobs, because fires from files are sent with each request.
It is useful to share a dataset, to use it in the Code Editor, or when
shapes are very detailed.

## Usage

``` r
sev_asset_upload(
  fires,
  asset,
  overwrite = FALSE,
  partMB = 6,
  wait = 10,
  verbose = TRUE,
  config = sev_config_get()
)
```

## Arguments

- fires:

  Fires from
  [`sev_fires_read()`](https://joaofgoncalves.github.io/severus/reference/sev_fires_read.md).

- asset:

  Name of the new asset, for example
  `"projects/my-project/assets/fires"`. The folder must exist.

- overwrite:

  Replace the asset if it exists? The existing one is only removed when
  the new parts are ready.

- partMB:

  Size of each part, in megabytes. Earth Engine accepts up to 10.

- wait:

  Seconds between two checks.

- verbose:

  Show messages?

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

The name of the asset, invisibly. It is private: sharing it is up to
you.

## Details

No bucket is needed. Large datasets are sent in parts, which are joined
in Earth Engine and then removed.

Fires without date or shape are not sent. At the end, the number of
fires in the asset is compared with the original.

Earth Engine runs few exports at the same time. If jobs are running, the
upload waits for its turn.

## Examples

``` r
if (FALSE) { # \dontrun{
fires <- sev_fires_read("fires.gpkg", dateField = "ignition")
sev_fires_check(fires)
sev_asset_upload(fires, "projects/my-project/assets/fires")
} # }
```
