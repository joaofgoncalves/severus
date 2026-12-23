# Save settings to a file, or read them back

The file is plain text (YAML), so it can be read and edited by hand. It
may hold account and project names: keep it out of public repositories.

## Usage

``` r
sev_config_read(path)

sev_config_write(config, path, overwrite = FALSE)
```

## Arguments

- path:

  Path of the settings file.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

- overwrite:

  Replace the file if it exists?

## Value

`sev_config_read()` returns the settings. `sev_config_write()` returns
the path, invisibly.

## Examples

``` r
path <- tempfile(fileext = ".yml")
sev_config_write(sev_config(projectCode = "ABC"), path)
sev_config_read(path)
#> <severus settings>
#>   Product names  : ABC ... v03 
#>   Datasets       : not set 
#>   CRS            : auto 
#>   Region         : not set 
#>   Fire year from : January 
#>   Project folder : . 
#>   Project name   : not set 
#>   Contact        : not set 
#>   GEE project    : not set 
#>   EECU quota     : not set 
```
