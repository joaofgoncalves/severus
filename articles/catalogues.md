# Large catalogues and the quota

A catalogue has one raster for each year, time window and indicator,
with all the fires. The same code works for ten fires or for many
thousands. This guide shows how to plan one, what it costs, and what to
do when something fails.

## Datasets

Polygons can be in a file, or in an Earth Engine asset. Three public
datasets are already described:

| Dataset | Where | Years |
|----|----|----|
| `GlobFire` | World | 2001 to 2020 |
| `MTBS` | USA, fires of about 200 ha or more in the east and 400 ha in the west | 1984 to 2024 |
| `EFFIS` | Europe, Middle East and North Africa | A file that you download |

This plans ten years of fires in California:

``` r

library(severus)

config <- sev_config(
  datasets   = sev_dataset_public("MTBS"),
  region     = c(-124.5, 32.5, -114.1, 42.1),   # xmin, ymin, xmax, ymax
  geeProject = "my-project",
  projectDir = "california",
  eecuQuota  = 1000
)
sev_config_set(config)
sev_connect()

tasks <- sev_task_generate(
  satCode = "L8OLI", baseIndex = "NBR",
  severityIndicator = c("DELTA", "RDT", "RBR"),
  burntAreaDataset = "MTBS", referenceYear = 2014:2023,
  postFireRef = 12, minFireSize = 400)

sev_job_plan(tasks, count = TRUE)
```

This plan has 676 fires and 6.4 million hectares, and an expected cost
of about 14 EECU-hours. Counting takes half a minute.

For your own polygons in an asset, describe its fields with
`sev_dataset(asset = ...)`.
[`sev_asset_upload()`](https://joaogoncalves.cc/severus/reference/sev_asset_upload.md)
sends a large file to your assets, in parts, and checks the result.

### Fire years

Where the fire season crosses the new year, let the year start in
another month:

``` r

sev_config(fireYearStart = 7)   # 2019 is July 2019 to June 2020
```

## Batches

A batch is a group of close fires, and each batch is one export. The
files are joined when all are downloaded. Each fire is still calculated
from its own ignition date, in the same way as if it were alone, so the
products are the same with any number of batches.

| Setting | Meaning | Default |
|----|----|----|
| `batches` | `"auto"`, or the number of batches. `1` puts all fires in one export | `"auto"` |
| `batchFires` | With `"auto"`, most fires in a batch | 50 |
| `batchWidth` | With `"auto"`, largest width and height of a batch, in metres | 150000 |
| `fireLoop` | How the fires of a batch are put together. `"map"` accepts more fires in one batch | `"iterate"` |

``` r

sev_config(batches = 8)   # or "Divide the work in batches" in the Plan page of the app
```

A job that has not started takes the new number when it is added again.
It is never calculated twice.

### Are batches worth it?

**Yes, because they use less quota. They do not clearly save time.**
This was measured in December 2026 in one project with the Contributor
plan, with Landsat 8, three indicators and one window of 3 months. Most
cases ran twice:

| Fires | Batches                    | EECU-hours    | Minutes at Google |
|-------|----------------------------|---------------|-------------------|
| 26    | 1                          | 0.51 and 0.52 | 7.3 and 7.1       |
| 26    | 1, with `fireLoop = "map"` | 0.60          | 4.6               |
| 26    | 4 (`"auto"`)               | 0.17 and 0.17 | 7.5 and 6.8       |
| 135   | 1, with `fireLoop = "map"` | 4.96          | 17.1              |
| 135   | 8 (`"auto"`)               | 0.98 and 0.76 | 16.9 and 11.1     |
| 135   | 23 (`batchFires = 9`)      | 0.36 and 0.35 | 27.4 and 9.6      |

- **Cost.** One export used 3 times as much quota as batches with 26
  fires, and 5 to 14 times as much with 135. One export with 135 fires
  was only tried with `"map"`.
- **Time.** Google worked on 3 exports at a time, and the others waited.
  The same work took almost 3 times longer in one run than in the other,
  so the time depends more on Google than on the number of batches.
- **Products.** The files were identical in all cases.
- **Failures.** Only the batch that failed is repeated. A batch that is
  too complex for Google is divided in two.

These are the numbers of one catalogue. The limit of exports at a time
belongs to each project, and Google can change it.

**If the quota is short,** try more and smaller batches, such as
`batchFires = 10`, first with one year.

## Cost

Earth Engine measures processing in EECU-hours, and each plan has a
quota per month. These were measured in December 2026, for three
indicators and one window of 3 months:

| Catalogue | Satellite | Cost |
|----|----|----|
| 135 fires, 85,500 ha, western Iberia | Landsat 8 | 0.7 EECU-hours |
| The same | Sentinel-2 | 1.6 EECU-hours |
| The same | Harmonized Landsat Sentinel-2 | 1.7 EECU-hours |
| The same | VIIRS | 0.05 EECU-hours |

- The number of fires matters more than their area, because each one has
  its own dates and images.
- Indicators of the same index are calculated together, so asking for
  three costs about the same as one.
- `sev_job_plan(count = TRUE)` gives the expected cost. After some jobs,
  it learns from your own, while they are in the list of jobs.
- [`sev_eecu_usage()`](https://joaogoncalves.cc/severus/reference/sev_eecu_usage.md)
  reads what the whole Google project used this month.

``` r

sev_job_run(maxShare = 0.8)   # stop sending work at 80% of eecuQuota
```

## When something fails

Every step is saved in `severus.sqlite`, in the project folder. **After
a crash or a lost connection, run
[`sev_job_run()`](https://joaogoncalves.cc/severus/reference/sev_job_run.md)
again.** Exports that were already sent are found by name, and are not
sent twice.

| What happened | What to do |
|----|----|
| The computer or R stopped | [`sev_job_run()`](https://joaogoncalves.cc/severus/reference/sev_job_run.md) |
| A job has the status “failed” | Read [`sev_job_log()`](https://joaogoncalves.cc/severus/reference/sev_job_list.md), then [`sev_job_retry()`](https://joaogoncalves.cc/severus/reference/sev_job_retry.md) and [`sev_job_run()`](https://joaogoncalves.cc/severus/reference/sev_job_run.md) |
| A file was deleted or is broken | `sev_job_retry(jobID, from = "download")` |
| A job is waiting | Its time window did not end yet. It runs after that date |
| The fires in your file were corrected | `sev_job_retry(jobID, from = "prepare")`: reads the fires and calculates everything again |
| You changed your mind | [`sev_job_cancel()`](https://joaogoncalves.cc/severus/reference/sev_job_cancel.md) |

File names do not have every setting, such as the smallest fire or the
MODIS product. If a name is already in use by another job, the new files
end in `_J` and the number of the job, so nothing is replaced.

## In the background

``` r

sev_job_run_background()   # goes on when you close R
sev_job_running()
sev_job_stop()             # at the next step; nothing is lost
```

## Moving to another computer

Copy the project folder. The jobs, the messages and the products go with
it. The Google account does not: [prepare that
computer](https://joaogoncalves.cc/severus/articles/setup.md), and log
in there with
[`sev_connect()`](https://joaogoncalves.cc/severus/reference/sev_connect.md).
