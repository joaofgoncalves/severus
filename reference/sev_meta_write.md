# Save product metadata

Writes the metadata next to a product file, as text (`.meta.txt`), CSV
(`.meta.csv`) and JSON (`.meta.json`).

## Usage

``` r
sev_meta_write(meta, rasterPath)
```

## Arguments

- meta:

  Metadata from
  [`sev_meta_build()`](https://joaofgoncalves.github.io/severus/reference/sev_meta_build.md).

- rasterPath:

  Path of the product file.

## Value

The paths of the three files, invisibly.

## Examples

``` r
sev_meta_write(sev_meta_template(), file.path(tempdir(), "product.tif"))
```
