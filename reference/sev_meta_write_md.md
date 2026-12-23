# Export Data Frame to Markdown File

This function exports a data frame to a Markdown file.

## Usage

``` r
sev_meta_write_md(df, filename)
```

## Arguments

- df:

  A data frame to be exported to Markdown.

- filename:

  A character string representing the name of the Markdown file.

## Value

Nothing. The file is saved.

## Examples

``` r
sev_meta_write_md(head(iris), tempfile(fileext = ".md"))
```
