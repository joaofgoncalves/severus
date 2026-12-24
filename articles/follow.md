# Follow a fire over time

[`sev_monitor_fire()`](https://joaogoncalves.cc/severus/reference/sev_monitor_fire.md)
makes a severity raster for each period after a fire, for as long as you
want. The images come directly, so there are no jobs to manage. This
guide shows how to use it, and how to read the change with metrics and
an unburned area.

## Rasters

``` r

library(severus)

fires <- sev_fires_read("my_fire.gpkg", dateField = "date")
m <- sev_monitor_fire(fires, satCode = "HLS", months = 24, step = 3)
m$rasters
```

![Severity (RBR) of a fire in Evia, Greece, of 12 August 2019, in the
periods that end 3, 12 and 24 months after it. The light areas near the
limits show no change: GlobFire draws fires with pixels of 500 m, so its
limits are not precise.](figures/maps.png)

Severity (RBR) of a fire in Evia, Greece, of 12 August 2019, in the
periods that end 3, 12 and 24 months after it. The light areas near the
limits show no change: GlobFire draws fires with pixels of 500 m, so its
limits are not precise.

Each period is compared with the same time of the year before the fire.
[The calculation](https://joaogoncalves.cc/severus/articles/methods.md)
is the same as in the catalogues.

`months` can be any number, such as 120 for 10 years. In the app, use
**Follow a fire** in the Plan page.

Run it again later to add the new periods. Those that are complete are
not calculated again. Periods that have not ended are left out, unless
you use `provisional = TRUE`.

## What it will cost

[`sev_monitor_plan()`](https://joaogoncalves.cc/severus/reference/sev_monitor_plan.md)
shows the periods and the expected processing, before anything is
calculated. It does not connect to Google. The app shows the same while
you choose.

``` r

sev_monitor_plan(fires, satCode = "HLS", months = 24, control = sev_control_ring())
```

An unburned area is also calculated, so it adds to the cost. The values
are general and can be wrong by several times.

## Optional: metrics and an unburned area

Two extras help to read the change. They do not alter the rasters, and
are off unless you ask for them.

``` r

m <- sev_monitor_fire(fires, satCode = "HLS", months = 24, step = 3,
                      stats   = TRUE,
                      control = sev_control_ring(gap = 200, width = 500))
m$stats
sev_plot_monitor(m)
```

`stats = TRUE` gives a table with one row for each period: mean, median,
percentiles and the share of pixels with data. With `classes`, it also
gives the area of each severity class.

`control` is an area outside the fire, measured in the same way.
[`sev_control_ring()`](https://joaogoncalves.cc/severus/reference/sev_control_ring.md)
makes a ring: `gap` keeps it away from the limit of the fire, where
pixels are mixed. Use `exclude` to take out other fires, and
`water = TRUE` to take out water. The app has a checkbox for each one.
In R, you can also give your own polygon as `control`.

## Four fires in four climates

These fires are from 2019, in the public GlobFire dataset. The points
are the medians of the burned area and of a ring around it, and half of
the pixels are inside the bars.

![RBR after four fires, every 3 months. The unburned ring starts 200 m
from the fire and is 500 m wide.](figures/regions.png)

RBR after four fires, every 3 months. The unburned ring starts 200 m
from the fire and is 500 m wide.

- **Greece.** Two years later, forest and shrubs still differ from
  before the fire.
- **Brazil.** NBR was back to its value of before within months, as is
  common in savanna. A single product 12 months after the fire would
  show nothing, so use short windows for fires in grass and savanna.
- **Canada.** Without a snow mask (dashed line), the fire seems to
  disappear in months 7 to 12: snow covers the ground in both years.
  With `maskSnow = TRUE` in
  [`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md),
  winter has no data and the other periods are right. The package warns
  you if the fire is at more than 45 degrees of latitude.
- **South Africa.** The burned area is back to its value of before in
  less than two years. The ring is not a good control here: in winter,
  before the fire, its NBR was 0.47 and that of the burned area 0.25, so
  the vegetation is different.

Reaching the value of before does not mean that the vegetation is the
same. Grass after a forest fire can have a similar NBR.

## When to trust the control

The control shows what would have happened without the fire only if it
is like the burned area. Before you use it, look at:

- **Vegetation.** Fires often stop where the vegetation changes, such as
  at fields and roads, so a ring can have less forest than the fire. Use
  `mask` to keep only the same type.
- **Other fires.** Give them in `exclude`. In Canada, leaving out the
  fires next to this one lowered the ring from 0.14 to 0.09 in the first
  period.
- **Limits.** If the polygons are not precise, part of the ring may have
  burned. Use a larger `gap`.
- **Size.** The package warns when the ring has fewer than 100 pixels
  with data.
- **Its values before the fire.** In `m$stats`, compare the layer `PRE`
  of `"burned"` and `"control"`. If they differ much, the areas are not
  alike.

If the control is good, `adjust = TRUE` also saves rasters with the
change of the control subtracted, in separate files.

## Large fires and long periods

Large images are fetched in tiles, so there is no limit of size. A fire
of 14,000 hectares takes about half a minute for each period with
Sentinel-2. `step = 6` or `12` makes fewer rasters, with more images in
each.
