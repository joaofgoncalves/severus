box_fires <- function(n, seed = 1, size = 1000, extent = 1e6){
  withr::with_seed(seed, {
    x <- runif(n, 0, extent); y <- runif(n, 0, extent)
  })
  data.frame(xmin = x, ymin = y, xmax = x + size, ymax = y + size)
}

test_that("every fire is in one batch, within the limits", {
  fires <- box_fires(1500)
  batch <- sev_fires_batch(fires, maxFires = 40, maxWidth = 150000)
  expect_length(batch, 1500)
  expect_setequal(batch, seq_len(max(batch)))
  expect_lte(max(table(batch)), 40)
  width <- tapply(seq_along(batch), batch, function(i) max(fires$xmax[i]) - min(fires$xmin[i]))
  expect_lte(max(width), 150000)
  expect_identical(batch, sev_fires_batch(fires, maxFires = 40, maxWidth = 150000))
})

test_that("large fires and fires in the same place do not stop the split", {
  fires <- rbind(box_fires(3), data.frame(xmin = 0, ymin = 0, xmax = 9e5, ymax = 100))
  expect_equal(sum(sev_fires_batch(fires, maxWidth = 1e5) == sev_fires_batch(fires, maxWidth = 1e5)[4]), 1)
  same <- fires[rep(1, 10), ]
  expect_lte(max(table(sev_fires_batch(same, maxFires = 3))), 3)
  expect_length(sev_fires_batch(fires[0, ]), 0)
  expect_error(sev_fires_batch(fires, maxFires = 0), "positive")
})

test_that("the export area has whole pixels and contains the fires", {
  f <- test_fires()
  e <- sev_fires_extent(f, 30)
  expect_true(all(e %% 30 == 0))
  expect_true(e[["xmin"]] < min(f$xmin) && e[["ymax"]] > max(f$ymax))
})

# A file as exported for a batch: value, ignition date and observations
batch_file <- function(path, ext, value, date, na = NULL){
  r <- terra::rast(terra::ext(ext), resolution = 10, crs = "EPSG:32755", nlyrs = 3)
  terra::values(r) <- cbind(rep(value, terra::ncell(r)), date, 5)
  names(r) <- c("RBR", "DATE", "NPOST")
  if(!is.null(na)) r[na] <- NA
  terra::writeRaster(r, path, datatype = "INT4S", NAflag = -2147483648)
  path
}

test_that("batches are joined and the most recent fire is kept", {
  dir <- withr::local_tempdir()
  a <- batch_file(file.path(dir, "a.tif"), c(0, 100, 0, 100), 111, 100)
  b <- batch_file(file.path(dir, "b.tif"), c(50, 150, 0, 100), 222, 200, na = 1)
  c <- batch_file(file.path(dir, "c.tif"), c(300, 350, 0, 100), 0, 300)

  results <- lapply(list(c(a, b, c), c(c, b, a)), function(files){
    out <- file.path(dir, c("rbr.tif", "date.tif"))
    sev_merge_batches(files, c(RBR = out[1], DATE = out[2]))
    terra::values(terra::rast(out))
  })
  expect_equal(results[[1]], results[[2]])

  sev_merge_batches(c(a, b, c), c(RBR = file.path(dir, "rbr.tif")))
  r   <- terra::rast(file.path(dir, "rbr.tif"))
  val <- function(x, y) terra::extract(r, cbind(x, y))[1, 1]
  expect_equal(val(25, 50), 111)                 # only the first fire
  expect_equal(val(75, 50), 222)                 # both: the most recent
  expect_equal(val(55, 95), 111)                 # the most recent has no data here
  expect_equal(val(325, 50), 0)                  # zero is a value, not missing data
  expect_true(is.na(val(200, 50)))               # no fire
  expect_equal(terra::datatype(r), "INT4S")
})

test_that("joining reports layers that do not exist", {
  dir <- withr::local_tempdir()
  a <- batch_file(file.path(dir, "a.tif"), c(0, 100, 0, 100), 1, 1)
  expect_error(sev_merge_batches(a, c(XYZ = file.path(dir, "x.tif"))), "XYZ")
  expect_error(sev_merge_batches(a, file.path(dir, "x.tif")), "named")
})

test_that("dates of an asset in another format stop with a hint", {
  expect_true(sev_check_date_text(c("2019-12-26", "2020-01-02")))
  expect_error(sev_check_date_text(c("2019-12-26", "26/12/2019")), "dateFormat.*dd/MM/yyyy")
  expect_error(sev_check_date_text("05/06/2019"), "05/06/2019.*dateFormat in sev_dataset\\(\\)[.]")
  row <- list("a", "26/12/2019", 5, 0, 0, 1, 1, "A-1")
  expect_error(sev_fires_frame(row), "26/12/2019")
  row[[2]] <- "2019-12-26 10:30"
  expect_equal(sev_fires_frame(row)$fireDate, as.Date("2019-12-26"))
})

test_that("a number of batches can be asked", {
  fires <- box_fires(100)
  for(n in c(1, 7, 32)){
    batch <- sev_fires_batch(fires, n = n)
    expect_setequal(batch, seq_len(n))
  }
  # Never more batches than fires, also when all are in the same place
  expect_setequal(sev_fires_batch(fires[1:3, ], n = 8), 1:3)
  expect_setequal(sev_fires_batch(fires[rep(1, 10), ], n = 4), 1:4)
  expect_length(sev_fires_batch(fires[0, ], n = 4), 0)
  # The automatic rule does not change
  expect_identical(sev_fires_batch(fires), sev_fires_batch(fires, n = "auto"))

  expect_error(sev_fires_batch(fires, n = 0), "whole number")
  expect_error(sev_fires_batch(fires, n = 2.5), "whole number")
  expect_error(sev_config(batches = "many"), "whole number")
  expect_equal(sev_config(batches = "8")$batches, 8L)
  expect_equal(sev_config()$batches, "auto")
})
