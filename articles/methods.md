# How severity is calculated

Severity is the change of a spectral index from before to after the
fire. This guide explains how it is measured, how reliable it is, and
what it cannot say. Two choices define the method:

- **each fire is measured from its own ignition date**;
- **the period before the fire is the same time of the year**.

## Each fire has its own dates

A catalogue of one year has fires from many months. If all were compared
at the same calendar date, a fire of May would be seen six months after
burning and one of October only one month after. Vegetation recovers in
between, so their severities could not be compared.

Here the time window is counted from the day each fire started. With
`postFireRef = 6` and `preFireRef = 3`, every fire is measured in months
4 to 6 after its own ignition:

![Time line of two fires, A of May 2023 and B of October 2023. Each one
has a window of 3 months that ends 6 months after its own ignition date,
and another on the same days one year
before.](methods_files/figure-html/windows-1.png)

Time windows of two fires. Each one is measured after the same time, and
compared with the same days of the year before.

| Fire | Started    | After the fire           | Before the fire          |
|:-----|:-----------|:-------------------------|:-------------------------|
| A    | 2023-05-10 | 2023-08-09 to 2023-11-05 | 2022-08-09 to 2022-11-05 |
| B    | 2023-10-02 | 2024-01-01 to 2024-03-29 | 2023-01-01 to 2023-03-29 |

This is true for one fire or for thousands. Fires are grouped by
location to share exports, but never by date.

### How months are counted

Months count as 30 days, so all fires have windows of the same length.
The day that closes a window (day 180 here) is not part of it.

Windows can end up to 10 years after the fire in the app, and later in
R. Because months have 30 days, long windows end a little before the
anniversary of the fire:

| Window that ends after | Days before the anniversary |
|------------------------|-----------------------------|
| 12 months              | 5 or 6                      |
| 60 months              | 26 or 27                    |
| 120 months             | 52 or 53                    |

Before and after always cover the same days of the year, so this does
not change the comparison. The Plan page of the app shows the dates for
an example fire.

## The same time of the year

An index such as NBR changes with the seasons. Comparing August before
the fire with January after it would mix the fire with winter. The
window before the fire is therefore the same days of a previous year
(the “homologous year”).

It is always before the fire, and in the year that ends on the day the
fire started. For a window that ends 10 years after the fire, the two
periods are 10 years apart.

> The longer the window, the more a change can have other causes, such
> as another fire, cutting or drought. **Long windows are useful to see
> recovery, not to measure the damage of the fire.**

Two special cases:

- **MODIS and VIIRS** images join 8 or 16 days. The ones used for the
  period before the fire always end before the ignition date. When the
  period is close to the fire, it moves back by up to 15 days and keeps
  its length.
- **`preFireType = "fixed"`** makes the window before the fire end on
  the ignition date instead. Use it when the previous year is not a good
  reference, for example because of another fire.

## From images to severity

For each fire:

1.  Take all images of the two windows that cover the fire.
2.  Mask clouds and shadows, and convert to reflectance.
3.  Calculate the index of each image.
4.  Take the **median** of each pixel, before and after. The median
    ignores the few bad values that masks miss.
5.  Calculate the indicators.

| Indicator | Formula | Use |
|----|----|----|
| `DELTA` | before - after | Absolute change, such as dNBR |
| `RDT` | (before - after) / sqrt(max(\|before\|, floor)) | Relative change, such as RdNBR |
| `RBR` | (before - after) / (before + 1.001) | Relative change that is stable where vegetation was sparse |

`RBR` is the Relativized Burn Ratio of [Parks et
al. (2014)](https://doi.org/10.3390/rs6031827).

**Which indicator with which index.** `DELTA` is calculated with every
index. `RBR` and `RDT` divide by the index before the fire, and were
designed for NBR: they need an index from -1 to 1 that falls with fire.
They are only calculated with the burn ratios, `NBR`, `NBR2`, `NBRSWIR`
and `NBRP`. With other indices they can change sign, become unstable, or
only repeat `DELTA`, so a task with such a pair stops with a message.
`sev_config(anyIndicator = TRUE)` accepts every pair, for those who want
to study them.

- Use `DELTA` to compare pixels with similar vegetation, or to measure
  how much was lost.
- Use `RBR` or `RDT`, with NBR, to compare fires or pixels with
  different amounts of vegetation. `RBR` is the safer one where
  vegetation was sparse.

**The floor of `RDT`.** Without it, `RDT` is infinite where the index
before the fire is zero, which happens in sparse vegetation and bare
soil. So the index before the fire has a smallest value in the division:
0.07 for NBR, 0.05 for NBRP, 0.03 for NBR2 and 0.02 for NBRSWIR, a tenth
of the change of each index in a full burn. Only pixels below it differ
from the published RdNBR. The metadata has the formula with its number.

**Negative reflectance.** Water and deep shadow can have small negative
reflectance, which makes an index meaningless. Pixels with a negative
value in a band of the index are left out, in every index.

The median cannot be changed. Masks, windows, index and indicators can,
and the metadata of each product says what was used.

## Joining Landsat satellites

Landsat 5 and 7 (TM and ETM+) see slightly different colours than
Landsat 8 and 9 (OLI). When you join them with `satCode = "LTH"`, the
reflectance of the first two is adjusted to OLI with the equations of
[Roy et al. (2016)](https://doi.org/10.1016/j.rse.2015.12.024), one for
each band. With only one satellite, such as `"L8OLI"`, nothing is
adjusted.

> The equations were made with images of the United States, and were not
> tested in every region and vegetation type. If you compare years with
> different satellites and look for small changes, check them in your
> area first.

## Clouds

| Satellite | Mask |
|----|----|
| Sentinel-2 | Cloud Score+, with a minimum score of 0.60 (`s2ClearScore`) |
| Landsat | `QA_PIXEL`: clouds, shadows, cirrus and the pixels next to them |
| Harmonized Landsat Sentinel-2 | `Fmask`: clouds, shadows and the pixels next to them |
| MODIS | `StateQA` or `SummaryQA` |
| VIIRS | `pixel_reliability` |

**An older mask of Sentinel-2.** From January 2022 to February 2024,
`QA60` marks most clouds as clear, so products of those years made with
it should be calculated again.

> **In cold regions, use `maskSnow = TRUE`.** With snow on the ground
> before and after, a fire cannot be seen. VIIRS and the MODIS
> vegetation products always leave snow out.

## Where fires overlap

When two fires of the same year cover the same pixel, the most recent
one is kept. The layer `DATE` (`extraLayers = "DATE"`) says which fire
each pixel belongs to.

## How reliable is each pixel?

`extraLayers = c("NPRE", "NPOST")` saves the number of clear images
before and after the fire. This number matters: with few images, two
satellites agree less. In 135 fires of 2020 in western Iberia, the
median RBR of each fire in Landsat 8 was compared with the one in
Sentinel-2:

| Clear Landsat images in the window with fewer | Fires | Correlation | Typical difference in RBR |
|----|----|----|----|
| 1 | 30 | 0.67 | 0.06 |
| 2 | 22 | 0.88 | 0.05 |
| 3 or 4 | 36 | 0.94 | 0.03 |
| 5 or more | 47 | 0.99 | 0.02 |

Be careful with pixels that have one or two images. To have more, use
`satCode = "HLS"` or longer windows.

If a side has no clear image, the pixel has no data. Zero is a real
value: no change.

## What the values do not say

- Severity from satellites is a change in reflectance. Its relation with
  what is seen in the field changes with vegetation and region. Classes
  such as “high severity” need thresholds for your area, so the package
  does not give any.
- Harvests, drought and grazing also change the index. An unburned area
  nearby helps to see them: see [Follow a fire over
  time](https://joaogoncalves.cc/severus/articles/follow.html#when-to-trust-the-control).
- A wrong ignition date moves both windows. A date that is late by a few
  days matters little; one that is early puts unburned images after the
  “fire”.
- Windows that did not end yet give values that can still change.
  [`sev_task_check()`](https://joaogoncalves.cc/severus/reference/sev_task_check.md)
  says when a product is complete, and jobs wait for that date unless
  you use `provisional = TRUE`:

``` r

config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
task   <- sev_task_get(sev_task_generate(
  satCode = "S2MSI", baseIndex = "NBR", severityIndicator = "RBR",
  burntAreaDataset = "MyFires", referenceYear = 2023, postFireRef = 6,
  config = config), taskID = 1)

sev_task_check(task, config)$completeOn
#> [1] "2024-07-03"
```
