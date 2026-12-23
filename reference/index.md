# Package index

## Settings and setup

- [`sev_config()`](sev_config.md) : Project settings
- [`sev_dataset()`](sev_dataset.md) : Describe a burned area dataset
- [`sev_dataset_public()`](sev_dataset_public.md) : Describe a public
  burned area dataset
- [`sev_config_get()`](sev_config_get.md)
  [`sev_config_set()`](sev_config_get.md) : Get or set the active
  settings
- [`sev_config_read()`](sev_config_read.md)
  [`sev_config_write()`](sev_config_read.md) : Save settings to a file,
  or read them back
- [`sev_setup()`](sev_setup.md) : Check that this computer is ready
- [`sev_connect()`](sev_connect.md) : Connect to Google Earth Engine

## App

- [`sev_app()`](sev_app.md) : Open the severus app

## Jobs

- [`sev_job_add()`](sev_job_add.md) : Add jobs
- [`sev_job_cancel()`](sev_job_cancel.md) : Cancel jobs
- [`sev_job_edit()`](sev_job_edit.md)
  [`sev_job_remove()`](sev_job_edit.md) : Change or remove jobs
- [`sev_job_export()`](sev_job_export.md)
  [`sev_job_import()`](sev_job_export.md) : Save and read jobs as CSV
- [`sev_job_list()`](sev_job_list.md)
  [`sev_job_batches()`](sev_job_list.md)
  [`sev_job_fires()`](sev_job_list.md)
  [`sev_job_products()`](sev_job_list.md)
  [`sev_job_log()`](sev_job_list.md) : List jobs, batches, fires,
  products and messages
- [`sev_job_plan()`](sev_job_plan.md) : Preview jobs
- [`sev_job_retry()`](sev_job_retry.md) : Try a job again
- [`sev_job_run()`](sev_job_run.md) [`sev_job_sync()`](sev_job_run.md) :
  Run jobs
- [`sev_job_run_background()`](sev_job_run_background.md)
  [`sev_job_running()`](sev_job_run_background.md)
  [`sev_job_stop()`](sev_job_run_background.md) : Run jobs in the
  background
- [`sev_eecu_estimate()`](sev_eecu_estimate.md) : Expected Earth Engine
  cost
- [`sev_eecu_usage()`](sev_eecu_usage.md) : Earth Engine use this month

## Follow a fire

- [`sev_monitor_fire()`](sev_monitor_fire.md) : Follow burn severity
  after a fire
- [`sev_control_ring()`](sev_control_ring.md) : Unburned ring around a
  fire
- [`sev_plot_monitor()`](sev_plot_monitor.md) : Plot severity after a
  fire

## Burned areas

- [`sev_fires_read()`](sev_fires_read.md) : Read burned area polygons
- [`sev_fires_get()`](sev_fires_get.md) : Get fires from a dataset
- [`sev_fires_check()`](sev_fires_check.md) : Check burned area polygons
- [`sev_asset_upload()`](sev_asset_upload.md) : Save fires as an Earth
  Engine asset

## Regions and dates

- [`sev_crs_choose()`](sev_crs_choose.md) : Choose a coordinate system
  for a region
- [`sev_fire_year()`](sev_fire_year.md) : Fire year of a date

## Tasks

- [`sev_task_check()`](sev_task_check.md) : Check a task before running
  it
- [`sev_task_filename()`](sev_task_filename.md) : Generate Task Filename
- [`sev_task_generate()`](sev_task_generate.md) : Generate Tasks
- [`sev_task_get()`](sev_task_get.md) : Get a single task by its
  identifiers
- [`sev_task_table()`](sev_task_table.md) : Create Tasks Table
- [`sev_task_to_df()`](sev_task_to_df.md) : Convert Task to Data Frame
- [`sev_task_values()`](sev_task_values.md) : Valid values of the task
  parameters
- [`sev_sat_code()`](task_parameters.md)
  [`sev_proc_level()`](task_parameters.md)
  [`sev_modis_product()`](task_parameters.md)
  [`sev_base_index()`](task_parameters.md)
  [`sev_severity_indicator()`](task_parameters.md)
  [`sev_ba_dataset()`](task_parameters.md)
  [`sev_reference_year()`](task_parameters.md)
  [`sev_pre_fire_ref()`](task_parameters.md)
  [`sev_pre_fire_type()`](task_parameters.md)
  [`sev_post_fire_ref()`](task_parameters.md)
  [`sev_min_fire_size()`](task_parameters.md)
  [`sev_crs_code()`](task_parameters.md)
  [`sev_crs_name()`](task_parameters.md) : Read the parameters of a task
- [`sev_check_values()`](sev_check_values.md) : Check Validity of
  Parameter Values
- [`sev_post_window_days()`](sev_post_window_days.task.md) : Post-Fire
  Window Days for Task
- [`sev_spatial_resolution()`](sev_spatial_resolution.task.md) : Spatial
  Resolution for Task

## Earth Engine processing

- [`sev_gee_collection()`](sev_gee_collection.md) : Get an Earth Engine
  image collection
- [`sev_gee_download()`](sev_gee_download.md) : Download an export
- [`sev_gee_export()`](sev_gee_export.md) : Export a severity image
- [`sev_gee_process_task()`](sev_gee_process_task.md) : Process GEE Task
- [`sev_gee_severity()`](sev_gee_severity.md) : Severity image of a set
  of fires
- [`sev_gee_task_status()`](sev_gee_task_status.md) : State of an export
- [`sev_gee_task_wait()`](sev_gee_task_wait.md) : Wait for an export
- [`sev_sensors()`](sev_sensors.md) : Satellites available
- [`sev_fires_filter()`](sev_fires_filter.md) : Select the fires of a
  year
- [`sev_fires_table()`](sev_fires_table.md) : List the fires of a
  collection
- [`sev_fires_batch()`](sev_fires_batch.md) : Split fires into batches
- [`sev_get_index_fun()`](sev_get_index_fun.md) : Gets a Spectral Index
  Function based on the index name and satellite
- [`sev_get_mask_fun()`](sev_get_mask_fun.md) : Get a specific Cloud
  Mask Function by satellite name
- [`sev_get_scale_fun()`](sev_get_scale_fun.md) : Get a specific Scale
  Function based on the satellite code and processing level

## Products and metadata

- [`sev_merge_batches()`](sev_merge_batches.md) : Join batches into
  products
- [`sev_product_name()`](sev_product_name.md) : Generate the Product
  Name
- [`sev_meta_build()`](sev_meta_build.md) : Metadata of a product
- [`sev_meta_fill()`](sev_meta_fill.md) : Fill Metadata Template
- [`sev_meta_template()`](sev_meta_template.md) : Metadata template
- [`sev_meta_to_md()`](sev_meta_to_md.md) : Convert Data Frame to
  Markdown Table
- [`sev_meta_write()`](sev_meta_write.md) : Save product metadata
- [`sev_meta_write_json()`](sev_meta_write_json.md) : Export Metadata to
  JSON
- [`sev_meta_write_md()`](sev_meta_write_md.md) : Export Data Frame to
  Markdown File
- [`sev_project()`](sev_project.md) : Project a raster to another
  coordinate reference system
- [`sev_raster_zeros_to_na()`](sev_raster_zeros_to_na.md) : Convert
  Zeros to NA in Raster
- [`sev_replace_crs_code()`](sev_replace_crs_code.md) : Replace the
  Coordinate Reference System (CRS Code) in a String
- [`sev_index_name()`](sev_index_name.md) : Spectral Index Full Name
- [`sev_index_formula()`](sev_index_formula.md) : Spectral Index Formula
- [`sev_indicator_formula()`](sev_indicator_formula.md) : Get the
  Severity Indicator Formula
- [`sev_sat_name()`](sev_sat_name.md) : Satellite Mission Full Name
- [`sev_proc_level_name()`](sev_proc_level_name.md) : Processing Levels
  description

## Image preparation

- [`sev_mask_clouds_lt5()`](sev_mask_clouds_lt5.md) : Masks clouds in
  Landsat 5 imagery
- [`sev_mask_clouds_lt7()`](sev_mask_clouds_lt7.md) : Masks clouds in
  Landsat-7 imagery
- [`sev_mask_clouds_lt8()`](sev_mask_clouds_lt8.md) : Masks clouds in
  Landsat 8 imagery
- [`sev_mask_clouds_lt9()`](sev_mask_clouds_lt9.md) : Masks clouds in
  Landsat 9 imagery
- [`sev_mask_clouds_mod09a1()`](sev_mask_clouds_mod09a1.md) : Masks
  clouds, cloud shadows, and cirrus in MOD09A1 imagery
- [`sev_mask_clouds_mod13q1()`](sev_mask_clouds_mod13q1.md) : Masks
  clouds in MOD13Q1 vegetation index imagery
- [`sev_mask_clouds_s2()`](sev_mask_clouds_s2.md) : Masks clouds and
  cirrus from Sentinel-2 imagery
- [`sev_mask_clouds_s2cs()`](sev_mask_clouds_s2cs.md) : Mask clouds in
  Sentinel-2 with Cloud Score+
- [`sev_scale_lt_oli_sr()`](sev_scale_lt_oli_sr.md) : Scales Landsat OLI
  surface reflectance imagery
- [`sev_scale_lt_tm_sr()`](sev_scale_lt_tm_sr.md) : Scales Landsat TM
  surface reflectance imagery in GEE
- [`sev_scale_lt_toa()`](sev_scale_lt_toa.md) : Scales Landsat
  top-of-atmosphere (TOA) imagery (placeholder function)
- [`sev_scale_mod()`](sev_scale_mod.md) : Scales the values of MODIS
  images
- [`sev_scale_s2()`](sev_scale_s2.md) : Scales Sentinel-2 imagery data
- [`sev_adjust_etm_oli()`](sev_adjust_etm_oli.md) : Radiometric
  corrections between Landsat TM/ETM and OLI sensors
- [`sev_fill_lt7()`](sev_fill_lt7.md) : Fill the gaps of Landsat-7
  images
- [`sev_bitwise_extract()`](sev_bitwise_extract.md) : Extracts bits from
  a numeric value using bitwise operations

## Spectral indices

- [`sev_calc_bai()`](sev_calc_bai.md) : Calculate the Burned Area Index
  (BAI) for an image.
- [`sev_calc_csi()`](sev_calc_csi.md) : Calculate Char Soil Index (CSI)
- [`sev_calc_dbsi()`](sev_calc_dbsi.md) : Calculate the Dry Bareness
  Index (DBSI) for an image.
- [`sev_calc_evi()`](sev_calc_evi.md) : Calculate Enhanced Vegetation
  Index (EVI)
- [`sev_calc_gemi()`](sev_calc_gemi.md) : Calculate the Global
  Environment Monitoring Index (GEMI) for an image.
- [`sev_calc_mirbi()`](sev_calc_mirbi.md) : Calculate Mid-Infrared Burn
  Index (MIRBI)
- [`sev_calc_msavi()`](sev_calc_msavi.md) : Calculate the Modified
  Soil-Adjusted Vegetation Index (MSAVI) by Rogan and Yool (2001) for an
  image.
- [`sev_calc_nbr()`](sev_calc_nbr.md) : Calculate Normalized Burn Ratio
  (NBR)
- [`sev_calc_nbr2()`](sev_calc_nbr2.md) : Calculate the Normalized Burn
  Ratio 2 (NBR2) for an image
- [`sev_calc_nbrp()`](sev_calc_nbrp.md) : Adapted NBR+ (Normalized Burn
  Ratio Plus) that are not Sentinel-2
- [`sev_calc_nbrp_s2()`](sev_calc_nbrp_s2.md) : Calculate NBR+
  (Normalized Burn Ratio Plus) for Sentinel-2
- [`sev_calc_nbrswir()`](sev_calc_nbrswir.md) : Calculate a novel
  Normalized Burn Ratio (NBR_SWIR)
- [`sev_calc_ndvi()`](sev_calc_ndvi.md) : Calculate Normalized
  Difference Vegetation Index (NDVI)
- [`sev_calc_ndwi()`](sev_calc_ndwi.md) : Calculate the Normalized
  Difference Water Index (NDWI) for an image.
- [`sev_calc_savi()`](sev_calc_savi.md) : Calculate the Soil-Adjusted
  Vegetation Index (SAVI) for an image.
- [`sev_calc_tctb_l5()`](sev_calc_tctb_l5.md) : Calculate TCTB (Tasseled
  Cap Transformation Brightness) for Landsat-5
- [`sev_calc_tctb_l7()`](sev_calc_tctb_l7.md) : Calculate TCTB (Tasseled
  Cap Transformation Brightness) for Landsat-7
- [`sev_calc_tctb_l8()`](sev_calc_tctb_l8.md) : Calculate TCTB (Tasseled
  Cap Transformation Brightness) for Landsat-8 and 9
- [`sev_calc_tctb_mod09a1()`](sev_calc_tctb_mod09a1.md) : Calculate TCTB
  (Tasseled Cap Transformation Brightness) for MOD09A1
- [`sev_calc_tctb_s2()`](sev_calc_tctb_s2.md) : Calculate TCTB (Tasseled
  Cap Transformation Brightness) for Sentinel-2
- [`sev_calc_tctg_l5()`](sev_calc_tctg_l5.md) : Calculate TCTG (Tasseled
  Cap Transformation Greenness) for Landsat-5
- [`sev_calc_tctg_l7()`](sev_calc_tctg_l7.md) : Calculate TCTG (Tasseled
  Cap Transformation Greenness) for Landsat-7
- [`sev_calc_tctg_l8()`](sev_calc_tctg_l8.md) : Calculate TCTG (Tasseled
  Cap Transformation Greenness) for Landsat-8 and 9
- [`sev_calc_tctg_mod09a1()`](sev_calc_tctg_mod09a1.md) : Calculate TCTG
  (Tasseled Cap Transformation Greenness) for MOD09A1
- [`sev_calc_tctg_s2()`](sev_calc_tctg_s2.md) : Calculate TCTG (Tasseled
  Cap Transformation Greenness) for Sentinel-2
- [`sev_calc_tctw_l5()`](sev_calc_tctw_l5.md) : Calculate TCTW (Tasseled
  Cap Transformation Wetness) for Landsat-5
- [`sev_calc_tctw_l7()`](sev_calc_tctw_l7.md) : Calculate TCTW (Tasseled
  Cap Transformation Wetness) for Landsat-7
- [`sev_calc_tctw_l8()`](sev_calc_tctw_l8.md) : Calculate TCTW (Tasseled
  Cap Transformation Wetness) for Landsat-8/9
- [`sev_calc_tctw_mod09a1()`](sev_calc_tctw_mod09a1.md) : Calculate TCTW
  (Tasseled Cap Transformation Wetness) for MOD09A1
- [`sev_calc_tctw_s2()`](sev_calc_tctw_s2.md) : Calculate TCTW (Tasseled
  Cap Transformation Wetness) for Sentinel-2

## Text helpers

- [`sev_pad_number()`](sev_pad_number.md) : Pad a Number with Leading
  Zeros
- [`sev_ymd_date()`](sev_ymd_date.md) : Get the Current Date in YYYYMMDD
  Format
- [`sev_current_date_time()`](sev_current_date_time.md) : Get the
  Current Date and Time
