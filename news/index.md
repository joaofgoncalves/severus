# Changelog

## severus 0.0.0.9000

First version as an R package, from the SeverusPT code.

- All functions now start with `sev_`. The old names are listed in
  `dev/function-names.md`.
- [`sev_config()`](../reference/sev_config.md) and
  [`sev_dataset()`](../reference/sev_dataset.md) replace the global
  variables. Region, coordinate system, datasets, account, naming and
  project details are settings of the user.
- [`sev_setup()`](../reference/sev_setup.md) checks Python, the Earth
  Engine login and the settings.
- Any burned area dataset can be used, with any field names.
- Products have one coordinate system, set by the user or chosen from
  the region with [`sev_crs_choose()`](../reference/sev_crs_choose.md).
  [`sev_project()`](../reference/sev_project.md) projects to any other.
- [`sev_fire_year()`](../reference/sev_fire_year.md) groups fires in
  years that start in any month.
- [`sev_meta_build()`](../reference/sev_meta_build.md) and
  [`sev_meta_write()`](../reference/sev_meta_write.md) create the
  product metadata, with times in UTC.
- [`sev_task_generate()`](../reference/sev_task_generate.md) accepts
  values held in variables.
- [`sev_task_get()`](../reference/sev_task_get.md) finds tasks by any
  identifier, and stops if there is not exactly one.
- The calculation itself is unchanged. The known errors listed in the
  roadmap are corrected in the next milestone.
