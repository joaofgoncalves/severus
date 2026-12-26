
test_that("RBR and RDT are only accepted with the burn ratios", {
  config <- test_config()
  expect_length(sev_indicator_check(SEV_INDICES, "DELTA", config), 0)
  expect_length(sev_indicator_check(SEV_RELATIVE_INDICES, c("DELTA", "RBR", "RDT"), config), 0)

  other <- setdiff(SEV_INDICES, SEV_RELATIVE_INDICES)
  text  <- sev_indicator_check(other, c("DELTA", "RBR", "RDT"), config)
  expect_length(text, 2 * length(other))
  expect_match(text, "designed for NBR.*use DELTA.*anyIndicator")
  expect_equal(sev_indicator_check("NDVI", "RBR", config),
               "RBR was designed for NBR and is not calculated with NDVI: use DELTA (or anyIndicator = TRUE in sev_config()).")

  # Also the indices of users, and the setting to insist
  mine <- test_config(indices = sev_index("NBRT", "(NIR - SWIR2) / (NIR + SWIR2 + Red)"))
  expect_length(sev_indicator_check("NBRT", "RDT", mine), 1)
  expect_length(sev_indicator_check(c(other, "NBRT"), c("RBR", "RDT"), test_config(anyIndicator = TRUE)), 0)
  expect_error(sev_config(anyIndicator = "yes"), "anyIndicator")
})

test_that("a pair that is not accepted stops tasks, checks and the fire monitor", {
  expect_error(test_tasks(baseIndex = "MIRBI", severityIndicator = "RBR"), "RBR was designed for NBR")
  expect_error(test_tasks(baseIndex = c("NBR", "NDVI"), severityIndicator = c("DELTA", "RDT")), "not calculated with NDVI")
  expect_equal(nrow(test_tasks(baseIndex = c("NBR", "NBR2", "NBRSWIR", "NBRP"), severityIndicator = c("DELTA", "RBR", "RDT"))), 12)
  expect_equal(nrow(test_tasks(baseIndex = "NDVI", severityIndicator = "DELTA")), 1)

  # Tasks made before the rule, or by hand, are found by the check
  free <- test_config(anyIndicator = TRUE)
  task <- sev_task_get(test_tasks(free, baseIndex = "EVI", severityIndicator = "RBR", referenceYear = 2020), taskID = 1)
  expect_true(sev_task_check(task, free)$ok)
  expect_match(sev_task_check(task, test_config())$problems, "not calculated with EVI")

  fire <- sf::st_sf(fire_id = "a", fire_date = as.Date("2020-01-10"), area_ha = 100,
                    geometry = sf::st_sfc(sf::st_buffer(sf::st_point(c(148, -36)), 0.01), crs = 4326))
  expect_error(sev_monitor_fire(fire, "S2MSI", baseIndex = "NDVI", indicators = "RBR", config = test_config()), "not calculated with NDVI")
})

test_that("DBSI left the package, and says how to come back", {
  expect_false("DBSI" %in% sev_task_values(test_config())$baseIndex)
  expect_error(sev_get_index_fun("DBSI", "S2MSI", config = test_config()), "sev_index")
  mine <- test_config(indices = sev_index("DBSI", "((SWIR1 - Green) / (SWIR1 + Green)) - ((NIR - Red) / (NIR + Red))"))
  expect_true("DBSI" %in% sev_task_values(mine)$baseIndex)
})

test_that("BAI is positive for burned areas", {
  value <- function(red, nir) sev_formula_value(sev_index_formula("BAI", "S2MSI", test_config()), c(RED = red, NIR = nir))
  before <- value(0.05, 0.35)
  after  <- value(0.08, 0.12)
  expect_gt(before - after, 0)
})

test_that("RDT has a smallest value in its division, written in the metadata", {
  expect_equal(sev_rdt_floor("NBR"), 0.07)
  expect_equal(sev_rdt_floor("EVI"), 0.001)
  expect_true(setequal(names(SEV_RDT_FLOOR), SEV_RELATIVE_INDICES))
  expect_equal(sev_indicator_formula("NBR", "RDT"), "RDT = (NBR_prefire - NBR_postfire) / sqrt(max(abs(NBR_prefire), 0.07))")
  expect_equal(sev_indicator_formula("NBR", "RBR"), "RBR = (NBR_prefire - NBR_postfire) / (NBR_prefire + 1.001)")

  local_offline_ee()
  graph <- function(index, indicator){
    config <- test_config(anyIndicator = TRUE)
    task   <- sev_task_get(test_tasks(config, baseIndex = index, severityIndicator = indicator), taskID = 1)
    ee_graph(sev_gee_severity(task, ee$FeatureCollection("a/b"), config))
  }
  expect_match(graph("NBR", "RDT"), "0.07", fixed = TRUE)
  expect_match(graph("NBR2", "RDT"), "0.03", fixed = TRUE)
  expect_match(graph("EVI", "RDT"), "0.001", fixed = TRUE)
  expect_no_match(graph("NBR", "RBR"), "0.07", fixed = TRUE)
})

test_that("negative reflectance is left out in the bands of the index, and NBR is as before", {
  local_offline_ee()
  steps <- function(index, sat = "S2MSI") sev_gee_sensor(sat, "L2A", "MOD09A1", index, config = test_config())$steps
  mask  <- function(index, sat = "S2MSI"){
    s <- steps(index, sat)
    ee_graph(s[[length(s) - 1]](ee$Image(1)))
  }
  # NBR and NDVI already leave them out: no new step
  expect_length(steps("NBR"), 3)
  expect_length(steps("NDVI"), 3)
  expect_length(steps("NBR2"), 4)

  expect_match(mask("NBR2"), "Reducer.min")
  expect_match(mask("NBR2"), "SWIR1")
  expect_no_match(mask("NBR2"), "Blue")
  expect_match(mask("NBRP"), "RE4")
  expect_match(mask("NBRP", "L8OLI"), "NIR")
  expect_match(mask("TCTB", "MOD"), "NIR2")

  mine <- test_config(indices = sev_index("NBRT", "(NIR - SWIR2) / (NIR + SWIR2 + Red)"))
  expect_length(sev_gee_sensor("S2MSI", "L2A", NULL, "NBRT", config = mine)$steps, 4)
})

test_that("the app gives DELTA to the indices that are not burn ratios, and says so", {
  config <- test_config()
  input  <- list(satCode = c("L8OLI", "MOD"), baseIndex = c("NBR", "NDVI"), indicators = c("DELTA", "RBR"), dataset = "Alpha",
                 years = "2020", postFireRef = "3", window = 3, minFireSize = 10)
  tasks  <- sev_app_tasks(input, config)
  expect_equal(nrow(tasks), 6)
  expect_equal(anyDuplicated(tasks$taskID), 0)
  expect_equal(unique(tasks$severityIndicator[tasks$baseIndex == "NDVI"]), "DELTA")
  expect_setequal(tasks$severityIndicator[tasks$baseIndex == "NBR"], c("DELTA", "RBR"))

  expect_null(sev_app_indicator_note("NBR", c("DELTA", "RBR", "RDT"), config))
  expect_null(sev_app_indicator_note(c("NBR", "NDVI"), "DELTA", config))
  expect_match(sev_app_indicator_note(c("NBR", "NDVI", "EVI"), c("DELTA", "RBR"), config), "NBR, NBR2, NBRSWIR, NBRP. NDVI, EVI: DELTA only")
  expect_null(sev_app_indicator_note("NDVI", "RBR", test_config(anyIndicator = TRUE)))

  input$indicators <- "RBR"
  expect_error(sev_app_tasks(input, config), "NDVI is only calculated with DELTA")
  expect_equal(nrow(sev_app_tasks(input, test_config(anyIndicator = TRUE))), 4)
})
