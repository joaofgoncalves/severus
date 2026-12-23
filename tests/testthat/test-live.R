# These tests run small calculations in Google Earth Engine and use processing quota:
# less than 0.05 EECU-hours. They only run when a project is given, and on their own,
# because the other tests replace the connection:
# Sys.setenv(SEV_LIVE_PROJECT = "my-project"); testthat::test_local(filter = "live")

test_that("a fire has the same values alone, in a batch and with both loops", {
  project <- Sys.getenv("SEV_LIVE_PROJECT")
  skip_if(project == "", "SEV_LIVE_PROJECT is not set")
  skip_if(isTRUE(getOption("severus.offline")), "Run the live tests on their own")
  ee$Initialize(project = project)

  # Two fires in south-east Australia with ignition dates ten months apart
  ids    <- c("22708361", "23651804")
  config <- function(...) sev_config(
    datasets = sev_dataset("GlobFire", code = "GF", dateField = "IDate", dateFormat = "time",
                           asset = "JRC/GWIS/GlobFire/v2/FinalPerimeters", idField = "Id"),
    crs = 32755, region = c(145, -40, 152, -30), ...)
  task  <- sev_task_get(sev_task_generate(
    satCode = "MOD", modisProduct = "MOD09A1", baseIndex = "NBR", severityIndicator = "RBR",
    burntAreaDataset = "GlobFire", referenceYear = 2019, postFireRef = 3, config = config()), taskID = 1)

  fires <- sev_task_fires(task, config())
  fires <- fires$filter(ee$Filter$inList("fire_id", as.list(as.numeric(ids))))
  table <- sev_fires_table(fires, 32755)
  expect_equal(nrow(table), 2)

  values <- function(image, id){
    region <- sev_fires_subset(fires, id)$geometry()
    unlist(image$reduceRegion(ee$Reducer$toList(), region, 500, "EPSG:32755")$getInfo())
  }
  together <- sev_gee_severity(task, fires, config())
  parallel <- sev_gee_severity(task, fires, config(fireLoop = "map"))

  for(i in 1:2){
    alone <- values(sev_gee_severity(task, sev_fires_subset(fires, table$id[i]), config()), table$id[i])
    expect_gt(length(alone), 0)
    expect_identical(values(together, table$id[i]), alone)
    expect_identical(values(parallel, table$id[i]), alone)
    expect_true(as.numeric(table$fireDate[i]) %in% alone)
  }
})

test_that("fires that touch each other are not mixed", {
  project <- Sys.getenv("SEV_LIVE_PROJECT")
  skip_if(project == "", "SEV_LIVE_PROJECT is not set")
  skip_if(isTRUE(getOption("severus.offline")), "Run the live tests on their own")
  ee$Initialize(project = project)

  box <- function(x, y) sf::st_polygon(list(cbind(x + c(0, .0203, .0203, 0, 0), y + c(0, 0, .0203, .0203, 0))))
  two <- sev_fires_read(sf::st_sf(
    fire_date = c("2019-02-25", "2019-06-10"),
    geometry  = sf::st_sfc(box(148.2, -36.3), box(148.2203, -36.3), crs = 4326)))
  extent <- sev_fires_extent(sev_fires_table_file(two, "EPSG:32755"), 500)
  days   <- as.numeric(two$fire_date)

  for(loop in c("iterate", "map")){
    config <- sev_config(datasets = sev_dataset("Two", code = "T"), crs = 32755, fireLoop = loop)
    task   <- sev_task_get(sev_task_generate(
      satCode = "MOD", modisProduct = "MOD09A1", baseIndex = "NBR", severityIndicator = "RBR",
      burntAreaDataset = "Two", referenceYear = 2019, postFireRef = 3, config = config), taskID = 1)
    get    <- function(f) sev_get_image(sev_gee_severity(task, sev_fires_to_ee(f), config), extent,
                                        "EPSG:32755", 500, withr::local_tempdir(.local_envir = parent.frame(2)))
    both   <- terra::values(get(two))
    old    <- terra::values(get(two[1, ]))
    new    <- terra::values(get(two[2, ]))

    # Each pixel is from one of the two fires, and from the most recent where both cover it
    expect_setequal(stats::na.omit(both[, "DATE"]), days)
    expect_gt(sum(!is.na(old[, "RBR"]) & !is.na(new[, "RBR"])), 0)
    expect_equal(both[, "RBR"], ifelse(is.na(new[, "RBR"]), old[, "RBR"], new[, "RBR"]))
  }
})
