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
* The calculation itself is unchanged. The known errors listed in the roadmap are corrected
  in the next milestone.
