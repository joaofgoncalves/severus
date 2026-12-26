# Settings used by several tests: two datasets with different field names
test_config <- function(...){

  args <- list(
    datasets = list(
      sev_dataset("Alpha", code = "A", asset = "projects/p/assets/alpha",
                  yearField = "fire_year", areaField = "area_ha"),
      sev_dataset("Beta", code = "BT", asset = "projects/p/assets/beta",
                  dateField = "ignition", yearField = "season", areaField = "hectares",
                  excludeDates = "{year}-01-01 00:00:00", url = "https://example.org")
    ),
    crs    = 32755,
    region = c(147, -38, 150, -35),
    productVersion = "v03"
  )

  new <- list(...)
  args[names(new)] <- new
  do.call(sev_config, args)
}

test_tasks <- function(config = test_config(), ...){

  args <- list(satCode = "S2MSI", baseIndex = "NBR", severityIndicator = "RBR",
               burntAreaDataset = "Alpha", referenceYear = 2024, postFireRef = 3,
               config = config)

  new <- list(...)
  args[names(new)] <- new
  # RBR is for the burn ratios
  if(is.null(new$severityIndicator) && !all(args$baseIndex %in% SEV_RELATIVE_INDICES)) args$severityIndicator <- "DELTA"
  do.call(sev_task_generate, args)
}
