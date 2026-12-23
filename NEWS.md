# severus 0.0.0.9000

First version as an R package, from the SeverusPT code.

* All functions now start with `sev_`. The old names are listed in `dev/function-names.md`.
* `sev_config()` and `sev_dataset()` replace the global variables. Region, coordinate
  system, datasets, account, naming and project details are settings of the user.
* `sev_setup()` checks Python, the Earth Engine login and the settings.
* Any burned area dataset can be used, with any field names.
* Products have one coordinate system, set by the user or chosen from the region with
  `sev_crs_choose()`. `sev_project()` projects to any other.
* `sev_fire_year()` groups fires in years that start in any month.
* `sev_meta_build()` and `sev_meta_write()` create the product metadata, with times in UTC.
* `sev_task_generate()` accepts values held in variables.
* `sev_task_get()` finds tasks by any identifier, and stops if there is not exactly one.

## Calculation (product version v03)

* `sev_gee_severity()` describes the calculation. As before, each fire uses its own
  ignition date, so all fires have the same post-fire period.
* Several indicators are calculated in one export, with the ignition date and the number of
  clear observations before and after the fire.
* Pixels without clear images before or after the fire have no data. In merged Landsat
  (`LTH`) products they had wrong values. Zero is now a valid value.
* Clouds in Sentinel-2 are masked with Cloud Score+. The QA60 band misses most clouds from
  January 2022 to February 2024.
* Pixels next to clouds are masked in Landsat images. Snow can also be masked.
* Only the gaps of Landsat 7 images are filled. Before, the whole image was smoothed.
* Landsat 9 can be used, and is part of `LTH`.
* A fixed pre-fire window has its length in months. It was in days.
* Where fires overlap, the most recent one is kept. They were added.
* `sev_task_check()` finds tasks without images or bands and time windows that are still open.
* Fires can be split into batches by location with `sev_fires_batch()` and joined with
  `sev_merge_batches()`.
* Equal-area projections can be exported.
* Dates can be text in any format or Earth Engine times. Year and area fields are optional.
