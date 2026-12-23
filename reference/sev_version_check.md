# Check the version number of the products

Every product has a version, `productVersion` in
[`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).
It is the last part of the file name.
[`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md)
refuses numbers that do not follow the rules below, and
`sev_version_check()` compares the version with those that the project
already has.
[`sev_job_add()`](https://joaofgoncalves.github.io/severus/reference/sev_job_add.md)
does it too, and warns.

## Usage

``` r
sev_version_check(config = sev_config_get())
```

## Arguments

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

A list: `version` and `full`, the two numbers; `known`, the number of
product files of each version in the project; `following`, the version
after the last one; `ok`, `FALSE` if the number is lower than the last
one or skips some; and `message`, which explains it.

## Details

The rules are those of the SeverusPT products:

|  |  |  |  |
|----|----|----|----|
|  | Form | Where | Example |
| `productVersion` | `v` and two digits, the major version | File name and metadata | `v03` |
| `productVersionFull` | `v` and major.minor.patch | Only in the metadata | `v3.1.0` |

Both start with the same number. Change the major version when the
method or the burned areas change so much that the products should not
be mixed with the older ones. For smaller corrections, change only the
full number.

A new version applies to new jobs, and these are calculated again, with
quota. Jobs and products that exist keep theirs.

## Examples

``` r
config <- sev_config(productVersion = "v04", projectDir = tempfile("severus"))
sev_version_check(config)$message
#> [1] "The project has no other products yet."

# The full number is v4.0.0 if it is not given
config$productVersionFull
#> [1] "v4.0.0"

# Not valid: the two numbers are different
try(sev_config(productVersion = "v04", productVersionFull = "v3.1.0"))
#> Error : productVersionFull (v3.1.0) does not start with the number of productVersion (v04).
```
