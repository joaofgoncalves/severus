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
