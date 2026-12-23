# Change the project and contact details of products that exist

New products take the name and website of the project, and who to
contact, from
[`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).
This function writes the details of the current settings in the metadata
of products that were made before. Nothing is calculated again.

## Usage

``` r
sev_meta_update(paths = NULL, empty = FALSE, config = sev_config_get())
```

## Arguments

- paths:

  Paths of product files (`.tif`). By default, all products of the
  project, also those of
  [`sev_monitor_fire()`](https://joaofgoncalves.github.io/severus/reference/sev_monitor_fire.md)
  in the folder `monitor`.

- empty:

  Make empty the fields that are not in the settings?

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

The paths of the products that changed, invisibly.

## Details

Only these fields change, in the three metadata files of each product:

|                  |                       |
|------------------|-----------------------|
| Setting          | Field in the metadata |
| `projectName`    | `ProjectName`         |
| `projectWebsite` | `ProjectWebsite`      |
| `contactEntity`  | `ContactEntity`       |
| `contactAddress` | `ContactAddress`      |
| `contactEmail`   | `ContactEmail`        |

Settings that are `NULL` leave the field as it is, unless
`empty = TRUE`: use it to remove, for example, an old email.

Metadata files go with the products when they are shared, so only write
what can be public.

## Examples

``` r
dir    <- tempfile("severus")
config <- sev_config(projectDir = dir, projectName = "My project",
                     contactEmail = "contact@example.org")
file   <- file.path(dir, "products", "product.tif")
dir.create(dirname(file), recursive = TRUE)
sev_meta_write(sev_meta_template(sev_config()), file)   # without details

sev_meta_update(file, config = config)
head(read.csv(paste0(file, ".meta.csv")), 6)
#>        Parameter               Value
#> 1 ProjectAcronym                 SEV
#> 2    ProjectName          My project
#> 3 ProjectWebsite                    
#> 4  ContactEntity                    
#> 5 ContactAddress                    
#> 6   ContactEmail contact@example.org
```
