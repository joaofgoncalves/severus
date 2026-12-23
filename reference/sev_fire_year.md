# Fire year of a date

Gives the year used to group fires. Where the fire season crosses the
new year, as in much of the southern hemisphere, a fire year that starts
in another month keeps each season together.

## Usage

``` r
sev_fire_year(
  date,
  startMonth = sev_config_get()$fireYearStart,
  label = c("start", "end")
)
```

## Arguments

- date:

  Ignition dates, as `Date` or text starting with `YYYY-MM-DD`.

- startMonth:

  Month in which the fire year starts (1 to 12).

- label:

  Name each fire year after the calendar year in which it starts
  (`"start"`) or ends (`"end"`).

## Value

Whole numbers, with `NA` for missing dates.

## Examples

``` r
# The same season, with a fire year from July to June
sev_fire_year(c("2019-11-08", "2020-01-04"), startMonth = 7)
#> [1] 2019 2019
```
