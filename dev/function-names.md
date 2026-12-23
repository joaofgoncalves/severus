# Old and new function names

For code written with the SeverusPT functions. `spt_` became `sev_`, and names are grouped by topic.

## Renamed

| Old | New | File |
|---|---|---|
| `spt_spectral_index_fun()` | `sev_get_index_fun()` | `gee_calc.R` |
| `spt_cloud_mask_fun()` | `sev_get_mask_fun()` | `gee_calc.R` |
| `spt_scale_fun()` | `sev_get_scale_fun()` | `gee_calc.R` |
| `spt_process_gee_task()` | `sev_gee_process_task()` | `gee_calc.R` |
| `spt_get_ba_dataset()` | `sev_fires_filter()` | `gee_data.R` |
| `spt_get_sat_imgcol()` | `sev_gee_collection()` | `gee_data.R` |
| `spt_etm_to_oli()` | `sev_adjust_etm_oli()` | `gee_data.R` |
| `spt_calc_ndvi()` | `sev_calc_ndvi()` | `gee_indices.R` |
| `spt_calc_nbr()` | `sev_calc_nbr()` | `gee_indices.R` |
| `spt_calc_evi()` | `sev_calc_evi()` | `gee_indices.R` |
| `spt_calc_nbrswir()` | `sev_calc_nbrswir()` | `gee_indices.R` |
| `spt_calc_mirbi()` | `sev_calc_mirbi()` | `gee_indices.R` |
| `spt_calc_csi()` | `sev_calc_csi()` | `gee_indices.R` |
| `spt_calc_nbrp()` | `sev_calc_nbrp()` | `gee_indices.R` |
| `spt_calc_bai()` | `sev_calc_bai()` | `gee_indices.R` |
| `spt_calc_dbsi()` | `sev_calc_dbsi()` | `gee_indices.R` |
| `spt_calc_nbr2()` | `sev_calc_nbr2()` | `gee_indices.R` |
| `spt_calc_gemi()` | `sev_calc_gemi()` | `gee_indices.R` |
| `spt_calc_savi()` | `sev_calc_savi()` | `gee_indices.R` |
| `spt_calc_msavi()` | `sev_calc_msavi()` | `gee_indices.R` |
| `spt_calc_ndwi()` | `sev_calc_ndwi()` | `gee_indices.R` |
| `spt_calc_nbrp_s2()` | `sev_calc_nbrp_s2()` | `gee_indices.R` |
| `spt_calc_tctb_s2()` | `sev_calc_tctb_s2()` | `gee_indices.R` |
| `spt_calc_tctg_s2()` | `sev_calc_tctg_s2()` | `gee_indices.R` |
| `spt_calc_tctw_s2()` | `sev_calc_tctw_s2()` | `gee_indices.R` |
| `spt_calc_tctb_l5()` | `sev_calc_tctb_l5()` | `gee_indices.R` |
| `spt_calc_tctg_l5()` | `sev_calc_tctg_l5()` | `gee_indices.R` |
| `spt_calc_tctw_l5()` | `sev_calc_tctw_l5()` | `gee_indices.R` |
| `spt_calc_tctb_l7()` | `sev_calc_tctb_l7()` | `gee_indices.R` |
| `spt_calc_tctg_l7()` | `sev_calc_tctg_l7()` | `gee_indices.R` |
| `spt_calc_tctw_l7()` | `sev_calc_tctw_l7()` | `gee_indices.R` |
| `spt_calc_tctb_l8()` | `sev_calc_tctb_l8()` | `gee_indices.R` |
| `spt_calc_tctg_l8()` | `sev_calc_tctg_l8()` | `gee_indices.R` |
| `spt_calc_tctw_l8()` | `sev_calc_tctw_l8()` | `gee_indices.R` |
| `spt_calc_tctb_mod09a1()` | `sev_calc_tctb_mod09a1()` | `gee_indices.R` |
| `spt_calc_tctg_mod09a1()` | `sev_calc_tctg_mod09a1()` | `gee_indices.R` |
| `spt_calc_tctw_mod09a1()` | `sev_calc_tctw_mod09a1()` | `gee_indices.R` |
| `spt_mask_clouds_s2()` | `sev_mask_clouds_s2()` | `gee_prepare.R` |
| `spt_scale_s2()` | `sev_scale_s2()` | `gee_prepare.R` |
| `spt_mask_clouds_lt5()` | `sev_mask_clouds_lt5()` | `gee_prepare.R` |
| `spt_mask_clouds_lt7()` | `sev_mask_clouds_lt7()` | `gee_prepare.R` |
| `spt_mask_clouds_lt8()` | `sev_mask_clouds_lt8()` | `gee_prepare.R` |
| `spt_mask_clouds_lt9()` | `sev_mask_clouds_lt9()` | `gee_prepare.R` |
| `spt_scale_lt_tm_sr()` | `sev_scale_lt_tm_sr()` | `gee_prepare.R` |
| `spt_scale_lt_oli_sr()` | `sev_scale_lt_oli_sr()` | `gee_prepare.R` |
| `spt_scale_lt_toa()` | `sev_scale_lt_toa()` | `gee_prepare.R` |
| `spt_lt7_interpolate()` | `sev_fill_lt7()` | `gee_prepare.R` |
| `spt_bitwise_extract()` | `sev_bitwise_extract()` | `gee_prepare.R` |
| `spt_mask_clouds_mod09a1()` | `sev_mask_clouds_mod09a1()` | `gee_prepare.R` |
| `spt_mask_clouds_mod13q1()` | `sev_mask_clouds_mod13q1()` | `gee_prepare.R` |
| `spt_scale_mod()` | `sev_scale_mod()` | `gee_prepare.R` |
| `spt_gee_task_status()` | `sev_gee_task_status()` | `gee_utils.R` |
| `spt_check_gee_task()` | `sev_gee_task_wait()` | `gee_utils.R` |
| `spt_download_gdrive()` | `sev_gee_download_drive()` | `gee_utils.R` |
| `spt_save_gee_status_list()` | `sev_gee_save_status()` | `gee_utils.R` |
| `spt_read_gee_status_list()` | `sev_gee_read_status()` | `gee_utils.R` |
| `spt_export_meta_to_json()` | `sev_meta_write_json()` | `metadata.R` |
| `spt_fill_meta_template()` | `sev_meta_fill()` | `metadata.R` |
| `spt_spec_index_fullname()` | `sev_index_name()` | `metadata.R` |
| `spt_spec_index_formula()` | `sev_index_formula()` | `metadata.R` |
| `spt_sat_mission_fullname()` | `sev_sat_name()` | `metadata.R` |
| `spt_severity_indicator_form()` | `sev_indicator_formula()` | `metadata.R` |
| `spt_proc_levels()` | `sev_proc_level_name()` | `metadata.R` |
| `spt_raster_zeros_to_na()` | `sev_raster_zeros_to_na()` | `post_proc.R` |
| `spt_project_to_pttm06()` | `sev_project()` | `post_proc.R` |
| `spt_pad_number()` | `sev_pad_number()` | `r_utils.R` |
| `spt_ymd_date()` | `sev_ymd_date()` | `r_utils.R` |
| `spt_current_date_time()` | `sev_current_date_time()` | `r_utils.R` |
| `spt_product_name()` | `sev_product_name()` | `r_utils.R` |
| `spt_df_to_md()` | `sev_meta_to_md()` | `r_utils.R` |
| `spt_export_to_md()` | `sev_meta_write_md()` | `r_utils.R` |
| `spt_replace_crs_code()` | `sev_replace_crs_code()` | `r_utils.R` |
| `spt_status_list()` | `sev_task_statuses()` | `task_generator.R` |
| `spt_check_values()` | `sev_check_values()` | `task_generator.R` |
| `spt_make_tasks_table()` | `sev_task_table()` | `task_generator.R` |
| `spt_generate_tasks()` | `sev_task_generate()` | `task_generator.R` |
| `spt_read_tasks_table()` | `sev_task_read_table()` | `task_generator.R` |
| `spt_write_tasks_table()` | `sev_task_write_table()` | `task_generator.R` |
| `spt_get_task()` | `sev_task_get()` | `task_management.R` |
| `spt_sat_code()` | `sev_sat_code()` | `task_management.R` |
| `spt_base_index()` | `sev_base_index()` | `task_management.R` |
| `spt_severity_indicator()` | `sev_severity_indicator()` | `task_management.R` |
| `spt_ba_dataset()` | `sev_ba_dataset()` | `task_management.R` |
| `spt_reference_year()` | `sev_reference_year()` | `task_management.R` |
| `spt_pre_fire_ref()` | `sev_pre_fire_ref()` | `task_management.R` |
| `spt_pre_fire_type()` | `sev_pre_fire_type()` | `task_management.R` |
| `spt_post_fire_ref()` | `sev_post_fire_ref()` | `task_management.R` |
| `spt_get_taskStatus()` | `sev_task_status()` | `task_management.R` |
| `spt_post_window_days()` | `sev_post_window_days()` | `task_management.R` |
| `spt_min_fire_size()` | `sev_min_fire_size()` | `task_management.R` |
| `spt_proc_level()` | `sev_proc_level()` | `task_management.R` |
| `spt_modis_product()` | `sev_modis_product()` | `task_management.R` |
| `spt_spatial_resolution()` | `sev_spatial_resolution()` | `task_management.R` |
| `spt_task_filename()` | `sev_task_filename()` | `task_management.R` |
| `spt_task_to_dataframe()` | `sev_task_to_df()` | `task_management.R` |
| `spt_update_gee_task()` | `sev_task_update_gee()` | `task_management.R` |
| `spt_start_gee_task()` | `sev_task_start_gee()` | `task_management.R` |
| `spt_update_post_task()` | `sev_task_update_post()` | `task_management.R` |
| `spt_update_meta_task()` | `sev_task_update_meta()` | `task_management.R` |
| `spt_update_closing_task()` | `sev_task_update_closing()` | `task_management.R` |
| `spt_update_main_task()` | `sev_task_update_main()` | `task_management.R` |

## Not carried over

| Old | Why |
|---|---|
| `ee_drive_to_local_mod()` | Unused; relied on rgee internals |
| `spt_ba_dataset_code()` | Dataset code set in sev_dataset() |
| `spt_ba_data_url()` | Dataset URL set in sev_dataset() |
| `calculate_time_difference()` | Unused |
| `todaySubDate()` | Unused |
| `spt_periods_to_today()` | Unused |
| `spt_current_year()` | Unused |
| `spt_backup_file()` | Unused |
| `spt_file_dates()` | Unused |
| `spt_create_file()` | Unused |
| `spt_download_unzip()` | Unused; returns with the EFFIS helper (M4) |
| `spt_check_file_age()` | Unused; returns with the EFFIS helper (M4) |
| `spt_file_name()` | Unused |
| `spt_primary_crs_code()` | One coordinate system per task: `sev_crs_code()` |
| `spt_secondary_crs_code()` | One coordinate system per task: `sev_crs_code()` |
| `spt_primary_crs()` | One coordinate system per task: `sev_crs_name()` |
| `spt_secondary_crs()` | One coordinate system per task: `sev_crs_name()` |
| `spt_rm_completed_tasks()` | Not carried over; job database (M3) |
| `spt_rm_not_completed_tasks()` | Not carried over; job database (M3) |
| `spt_rm_all_tasks()` | Not carried over; job database (M3) |

## Changed arguments

| Function | Change |
|---|---|
| `sev_gee_process_task()` | Asset, field names, CRS and Drive folder come from `config`. `boundBox` is optional |
| `sev_fires_filter()` | No dataset name; placeholder dates go in `excludeDates` |
| `sev_task_filename()` | `config` replaces `projectAccronym` and `versionNumber` |
| `sev_task_generate()` | New `config`. Usual values are defaults for processing level, windows and minimum size |
| `sev_project()` | New `crs`, required |
| `sev_replace_crs_code()` | `from` and `to` are required |
| `sev_current_date_time()` | Returns UTC |

Global variables (`SPT_*`) are now fields of `sev_config()`. The task table has `crsCode` and `crsName` instead of four CRS columns.
