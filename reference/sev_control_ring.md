# Unburned ring around a fire

Describes a control area for
[`sev_monitor_fire()`](https://joaofgoncalves.github.io/severus/reference/sev_monitor_fire.md):
a ring outside the fire. It starts at some distance, to avoid mixed
pixels and mapping errors at the limit of the fire.

## Usage

``` r
sev_control_ring(
  gap = 100,
  width = 500,
  exclude = NULL,
  mask = NULL,
  water = FALSE
)
```

## Arguments

- gap:

  Distance from the fire to the ring, in metres. At least the size of a
  pixel is used.

- width:

  Width of the ring, in metres.

- exclude:

  Other fires
  ([`sev_fires_read()`](https://joaofgoncalves.github.io/severus/reference/sev_fires_read.md)),
  removed from the ring together with the same gap. Only fires from 2
  years before the ignition date onwards are used.

- mask:

  `sf` polygons where the control must be, for example the same type of
  vegetation.

- water:

  Leave out permanent water? Uses the JRC Global Surface Water map.

## Value

A list of class `sev_control`.

## Details

The default values are a compromise: a wider ring has more pixels, but
is less like the burned area.

## Examples

``` r
sev_control_ring(gap = 200, width = 1000)
#> $gap
#> [1] 200
#> 
#> $width
#> [1] 1000
#> 
#> $exclude
#> NULL
#> 
#> $mask
#> NULL
#> 
#> $water
#> [1] FALSE
#> 
#> attr(,"class")
#> [1] "sev_control"
```
