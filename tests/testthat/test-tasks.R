test_that("one task is made for each combination", {
  tasks <- test_tasks(severityIndicator = c("DELTA", "RBR"), postFireRef = c(3, 6, 12))
  expect_equal(nrow(tasks), 6)
  expect_equal(anyDuplicated(tasks$taskUID), 0)
  expect_type(tasks$satCode, "character")
  expect_equal(unique(tasks$crsCode), "32755")
  expect_equal(unique(tasks$crsName), "WGS 84 / UTM zone 55S (EPSG:32755)")
})

test_that("values held in variables are accepted", {
  config <- test_config()
  sat    <- "L8OLI"
  years  <- 2018:2020
  tasks  <- sev_task_generate(satCode = sat, baseIndex = "NBR", severityIndicator = "RBR",
                              burntAreaDataset = "Beta", referenceYear = years,
                              postFireRef = 3, config = config)
  expect_equal(tasks$referenceYear, years)
})

test_that("invalid values are refused with the name of the parameter", {
  expect_error(test_tasks(baseIndex = "XYZ"), "baseIndex")
  expect_error(test_tasks(burntAreaDataset = "Unknown"), "burntAreaDataset")
  expect_error(test_tasks(referenceYear = 1900), "referenceYear")
  expect_error(test_tasks(minFireSize = NA_real_), "minFireSize")
  expect_error(test_tasks(satCode = "MOD"), "modisProduct")
  expect_error(test_tasks(config = test_config(crs = "auto", region = NULL)), "region or crs")
})

test_that("new tasks are added after the existing ones, with new numbers", {
  tasks <- test_tasks(postFireRef = c(3, 6, 9))[-1, ]
  more  <- test_tasks(taskTable = tasks, postFireRef = c(3, 6))
  expect_equal(more$taskID, c(2, 3, 4, 5))
})

test_that("a task is found by any identifier", {
  tasks <- test_tasks(postFireRef = c(3, 6, 9))
  expect_equal(sev_post_fire_ref(sev_task_get(tasks, taskID = 2)), 6)
  expect_equal(sev_task_get(tasks, taskUID = tasks$taskUID[3])$taskID, 3)
  expect_equal(sev_task_get(tasks, geeTaskID = tasks$geeTaskID[1])$taskID, 1)
  expect_error(sev_task_get(tasks), "ID needed")
  expect_error(sev_task_get(tasks, taskID = 99), "found 0")
})

test_that("tasks are read from disk and each stage can be updated", {
  path  <- withr::local_tempfile(fileext = ".csv")
  tasks <- test_tasks(postFireRef = c(3, 6))
  expect_true(sev_task_write_table(tasks, path))

  task <- sev_task_get(taskID = 2, taskTablePath = path)
  expect_true(sev_task_update_post(task, "POST COMPLETED", taskTablePath = path))
  expect_true(sev_task_update_meta(task, "METADATA COMPLETED", taskTablePath = path))

  after <- sev_task_get(taskID = 2, taskTablePath = path)
  expect_equal(sev_task_status(after, "post"), "POST COMPLETED")
  expect_equal(sev_task_status(after, "meta"), "METADATA COMPLETED")
  expect_equal(sev_task_status(after, "gee"), "GEE NOT COMPLETED")

  other <- sev_task_get(taskID = 1, taskTablePath = path)
  expect_equal(sev_task_status(other, "post"), "POST NOT COMPLETED")
})

test_that("time windows and resolution follow the task", {
  tasks <- test_tasks(postFireRef = c(3, 12))
  expect_equal(sev_post_window_days(sev_task_get(tasks, taskID = 1)), c(1, 90))
  expect_equal(sev_post_window_days(sev_task_get(tasks, taskID = 2)), c(271, 360))
  expect_equal(sev_spatial_resolution(sev_task_get(tasks, taskID = 1)), 20)

  modis <- test_tasks(satCode = "MOD", modisProduct = c("MOD09A1", "MOD13Q1"))
  expect_equal(sev_spatial_resolution(sev_task_get(modis, taskID = 1)), 500)
  expect_equal(sev_spatial_resolution(sev_task_get(modis, taskID = 2)), 250)
})
