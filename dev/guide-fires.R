# Fires of the guide "Follow a fire over time": one in each of four climates, from GlobFire.
# This connects to Google. The figures are made with guide-figures.R.
#
# folder:  where to save the results
# project: your Google Cloud project

guide_fires <- function(folder, project){

  # GlobFire identifier and region (xmin, ymin, xmax, ymax)
  places <- list(Greece      = list("23184109", c(22.5, 37.5, 24.6, 39.2)),
                 Brazil      = list("23322452", c(-48.5, -16.5, -46.5, -14)),
                 Canada      = list("22869719", c(-118.5, 57.5, -116, 59.5)),
                 SouthAfrica = list("22669275", c(18.7, -34.6, 20.8, -33.2)))

  follow <- function(name, ...){
    config <- severus::sev_config(datasets = severus::sev_dataset_public("GlobFire"), region = places[[name]][[2]],
                                  geeProject = project, projectDir = folder, ...)
    severus::sev_connect(config)
    all  <- severus::sev_fires_get("GlobFire", 2019, config = config)
    fire <- all[all$fire_id == places[[name]][[1]], ]
    config$region <- NULL
    severus::sev_monitor_fire(
      fire, satCode = "HLS", months = 24, step = 3, stats = TRUE,
      control = severus::sev_control_ring(gap = 200, width = 500, water = TRUE, exclude = all[all$fire_id != fire$fire_id, ]),
      folder = file.path(folder, paste0(name, if(config$maskSnow) "_snow")), config = config)
  }

  for(name in names(places)) saveRDS(follow(name), file.path(folder, paste0(name, ".rds")))
  # Snow hides the fire in Canada
  saveRDS(follow("Canada", maskSnow = TRUE), file.path(folder, "Canada_snow.rds"))
}
