## ----------------------------------------------------------------------------------- ##
## HELP IN THE APP ----
## ----------------------------------------------------------------------------------- ##


# One text for each field and button of the app, shown by the "?" next to it. A test checks
# that no field is without one. Keep them short, and say what to do if in doubt.
SEV_APP_HELP <- c(

  # Setup
  projectDir    = "Folder on this computer for the settings, the list of jobs and the products. Use one folder for each study. Browse lists the projects you opened before.",
  geeProject    = "The ID of your Google Cloud project with Earth Engine, for example my-project-123. It is at the top of code.earthengine.google.com, in the menu of your account.",
  geeUser       = "Logins that were saved on this computer with sev_connect(). The name is only a label. If in doubt, use the last one.",
  eecuQuota     = "EECU-hours measure the work done by Google. If you write your monthly limit, the app shows how much is left and can stop before the end. See your limit in the Earth Engine page of the Google Cloud console.",
  region        = "Only fires that touch this box are used. Leave it empty to use all the fires of the dataset. For a large public dataset, always set a region. A file, for example with a country or a park, gives the box around its shapes.",
  regionFile    = "R is running on another computer, so the file has to be sent there. Only the limits of its shapes are used.",
  crs           = "Projection of the products. Automatic uses the local UTM zone for small regions, and an equal-area projection for large ones. You can also write any EPSG code with units in metres.",
  fireYearStart = "Use the month with fewest fires, so a fire season is not split between two years. For example, July in the south of Australia. A fire year has the name of the year in which it starts.",
  s2ClearScore  = "Sentinel-2 only. Pixels with a lower Cloud Score+ value are removed. Higher values remove more clouds and shadows, and also more clear pixels. If in doubt, keep 0.6.",
  maskSnow      = "Snow before or after the fire hides the burn. Use it in mountains and at high latitudes.",
  projectCode   = "First letters of all file names. For example SEV in SEV_RBR_NBR_S2MSI_MF2024...",
  projectName    = "Full name of the project or study, for example Fires of the Alps. It goes to the field ProjectName of the metadata.",
  projectWebsite = "A page about the project or the data, with https:// at the start. It goes to the field ProjectWebsite of the metadata.",
  contactEntity  = "Who answers questions about the products: a person, a group or an institution. It goes to the field ContactEntity of the metadata.",
  contactAddress = "Postal address of the contact, in one line. It goes to the field ContactAddress of the metadata.",
  contactEmail   = "Email for questions about the products. Everyone who gets the files can read it, so an address of the group may be better than a personal one.",
  productVersion = "The last part of all file names: v and two digits. Use the next number when the method or the burned areas change so much that the new products should not be mixed with the old ones. If in doubt, keep it.",
  productVersionFull = "Three numbers, major.minor.patch, for example v3.1.0. It is only written in the metadata, and starts with the same number as the version. Change the others for small corrections.",
  storage       = "Earth Engine leaves the results here, and the app downloads them. Google Drive needs no preparation.",
  driveFolder   = "Name of the folder in Google Drive or in the bucket. It is created if it does not exist.",
  bucket        = "Name of a bucket of Google Cloud Storage that you can write to. Google can charge for it.",
  connect       = "Saves this page, checks your saved login and connects to Google Earth Engine. Nothing is calculated.",

  # Fires
  fireSource    = "A file is the simplest option, and nothing has to be uploaded. Use an asset if your annual catalogue is already in Earth Engine. Public datasets are useful to start, or where there is no better one.",
  fireFile      = "R is running on another computer, so the file has to be sent there.",
  fireAsset     = "A table with one polygon for each fire. Get the list of your project, or write the path of any other asset that you can read.",
  firePublic    = "Ready to use, but check if their dates and limits are good enough for your region.",
  dateField     = "The day when each fire started, not when it ended. All time windows are counted from this day, separately for each fire.",
  fireDates     = "The time windows are counted from this day. An approximate date is better than none.",
  dateFormat    = "Accepted: 2024-08-31, 2024/08/31, 31/08/2024, 08/31/2024, 31-08-2024, 31.08.2024, 20240831 (a time after them is ignored) and Earth Engine time numbers. Not accepted: years with 2 digits, names of months. See below if day and month are right.",
  noJanuary     = "Some catalogues write 1 January when the real day is not known, and severity would use the wrong dates. Do not use this if fires in January are normal in your region.",
  idField       = "Name or number of each fire, used in the maps and tables. Without it, fires are numbered.",
  areaField     = "Used to leave out small fires. If there is none, or it is not in hectares, let the app calculate it.",
  fireName      = "How this dataset is called in the lists of the app.",
  getAssets     = "Asks Google for the tables of your Cloud project, also inside folders. Only their names are read.",
  useFires      = "Adds these burned areas to the project, so the Plan page can use them. For an asset, it also counts the fires of each year and shows the last one. Nothing is calculated yet.",
  showFires     = "Draws the fires of these years. The shapes of an Earth Engine dataset are downloaded first: the more fires, the longer it takes.",
  planFires     = "Opens the Plan page with this dataset, year and smallest size.",
  fireCode      = "One to five letters that go to the file names, next to the year. For example MF in SEV_RBR_NBR_S2MSI_MF2024...",
  showDataset   = "The burned areas to show: the ones of this project, chosen above. A new one with the same name replaces the old one. Jobs that exist do not change.",
  showYear      = "The fire years to show. \"Plan these fires\" takes them to the Plan page, where you can still change them.",
  showSize      = "Smaller fires are not shown. \"Plan these fires\" also uses this value. If in doubt, keep 10.",

  # Plan
  dataset       = "The annual catalogue to use. Add datasets in the Fires page.",
  satCode       = "Smaller pixels show more detail. Sentinel-2 (20 m) is the best start since 2017, and Landsat (30 m) before that. MODIS and VIIRS (500 m) are only for very large fires.",
  baseIndex     = "What is measured in the images. NBR is the usual choice for burn severity. RBR and RDT are only calculated with the burn ratios: NBR, NBR2, NBRSWIR and NBRP.",
  indicators    = "How the change is expressed. DELTA is before minus after. RDT and RBR divide it by the state before the fire, to compare different vegetation; they were designed for NBR, so other indices get DELTA only. All come from the same images: three cost the same as one.",
  years         = "One product is made for each year. Years without fires are not listed, if the app knows them.",
  postFireRef   = "Each window is one product. The first months show the immediate effect, and later ones include delayed mortality and recovery. Choose from the list, or write any number of months up to 120 (10 years).",
  window        = "Images inside a window are joined in one clean image. Use 1 or 2 months where the weather is clear, and more in cloudy regions.",
  minFireSize   = "Small fires have few pixels and mixed limits. Use at least 10 ha with Sentinel-2 or Landsat, and 100 ha or more with MODIS and VIIRS.",
  provisional   = "Usually a job waits until the windows of the last fires have ended. With this option it runs now with the images that exist, and the product is marked as provisional.",
  batches       = "A batch is a group of close fires that Google calculates together. The files are joined at the end, so the products are the same. Batches do not always save time, but they use much less of the quota than one big batch. If in doubt, keep Automatic.",
  exampleDate   = "Only for this example. Each real fire uses its own ignition date.",
  countPlan     = "Asks Earth Engine for the fires, to know their number and the expected cost. It uses very little quota and makes no products.",

  # Follow a fire
  monFires      = "Click a fire on the map of the Fires page, or choose it here.",
  monSat        = "The same satellite is used for all the periods, so they can be compared.",
  monIndex      = "NBR for burn severity. NDVI for the recovery of green vegetation, with DELTA.",
  monIndicators = "RBR is a good choice to compare fires with different vegetation, with NBR. Other indices, such as NDVI, use DELTA.",
  monMonths     = "How long to follow the fire, up to 120 months (10 years). Periods that have not ended are left out. Run it again later to add them.",
  monStep       = "One raster is made for each period. Shorter ones show more detail in time, but can have gaps from clouds.",
  monStats      = "Mean, median, percentiles and valid area for each raster, in metrics.csv. It is calculated on this computer.",
  monControl    = "Calculates the same for a ring outside the fire. It shows changes that were not caused by the fire, such as a dry year. It costs more, because the area is larger.",
  monGap        = "Leaves out the edge of the fire, where the limits are not certain.",
  monWidth      = "A wide ring has more pixels, but can include different vegetation.",
  monExclude    = "Other fires near this one, from two years before it, are not unburned areas. Show the fires of the same region and years on the map first.",
  monWater      = "Lakes, rivers and sea change with the season and not with the fire. Uses the map of permanent water of the Joint Research Centre.",
  startMonitor  = "Starts another R process, which asks Google for one raster for each period. It uses your quota.",
  monAdjust     = "Extra files with the median change of the ring subtracted. The main rasters do not change.",

  # Jobs
  maxShare      = "When this part of the monthly quota is used, no more work is sent. Work that was already sent continues. It needs the quota in the Setup page.",
  runJobs       = "Starts another R process, which sends the jobs to Google, waits and downloads the results. It uses your quota.",
  retryJob      = "For failed or cancelled jobs. Only the parts that failed are calculated again.",
  downloadJob   = "Gets the files from Google again, without new calculations.",
  cancelJob     = "Stops the calculation at Google. Work that was already done still counts for the quota.",
  removeJob     = "Takes the selected jobs out of the list. Product files are kept. Asks first.",
  removeFinished = "Takes all jobs with the status Done out of the list, on all pages. Product files are kept. Asks first.",

  # Usage
  updateUsage   = "Asks Google Cloud how much of the Earth Engine quota was used this month.",

  # Products
  product       = "Finished files, grouped by catalogue and by fire. The severity indicators come first.",
  productFire   = "Moves the map to one fire. The colours are adjusted to the values of that part."
)


# What to do in the app when a check is missing. The others have the text of sev_setup().
SEV_APP_CHECKS <- c("Google Cloud project" = "Write it on this page.",
                    "Burned area dataset"  = "Add one in the Fires page.",
                    "Project folder"       = "It is created when you save.")


# Name of a field with its help. The help also opens with the keyboard.
sev_app_label <- function(text, id){
  shiny::tagList(text, sev_app_tip(id))
}


sev_app_tip <- function(id){
  bslib::tooltip(shiny::tags$button(type = "button", class = "tip", `aria-label` = "Help", "?"), SEV_APP_HELP[[id]])
}


# A note with an "i", to say what a part of the page is for
sev_app_info <- function(...){
  shiny::div(class = "info", shiny::span(class = "i", `aria-hidden` = "true", "i"), shiny::div(...))
}


# A button with its help. With `gee` it has the logo, because it asks something to Google: TRUE,
# or a condition of the page in JavaScript. `busy` is its text while R works.
sev_app_button <- function(id, text, class = "btn-outline-secondary", gee = FALSE, busy = NULL){
  icon <- if(is.character(gee)) sev_app_gee_icon(`data-display-if` = gee, `data-ns-prefix` = "") else if(gee) sev_app_gee_icon()
  bslib::tooltip(shiny::actionButton(id, text, icon = icon, class = class, `data-busy` = busy), SEV_APP_HELP[[id]])
}


# How to read the values of a product, from the name of its file
sev_app_meaning <- function(path){

  p <- strsplit(basename(path), "_", fixed = TRUE)[[1]]
  if(length(p) < 6) return(NULL)
  layer <- gsub("[a-z]", "", p[2])

  if(layer == "DATE")  return("Ignition date of the fire in each pixel, in days since 1970.")
  if(layer == "NPRE")  return("Number of clear images before the fire. Low numbers are less reliable.")
  if(layer == "NPOST") return("Number of clear images after the fire. Low numbers are less reliable.")
  if(layer %in% c("PRE", "POST")) return(paste("Values of", p[3], if(layer == "PRE") "before" else "after", "the fire."))
  if(!grepl("^(DELTA|DLT|RDELTA|RDT|RBR)", layer)) return(NULL)

  if(p[3] == "TCTB") return("This index usually rises after fire, so lower values are more severe.")
  return("Higher values are more severe. Values near 0 mean no change, and negative ones mean more vegetation than before.")
}


## ----------------------------------------------------------------------------------- ##
## NEXT STEP ----
## ----------------------------------------------------------------------------------- ##


# What is missing to have a product, from the state of the project. The first step that is
# not done is the next one.
sev_app_next <- function(config, jobs = NULL, nProducts = 0, running = FALSE){

  n    <- function(status) if(is.null(jobs)) 0 else sum(jobs$status %in% status)
  todo <- n(c("ready", "waiting", "running"))
  step <- function(number, page, text) list(number = number, page = page, text = text)

  if(is.null(config$geeProject)) return(step(1, "Setup", "Choose a project folder, write your Google Cloud project, and use Save and connect."))
  if(length(config$datasets) == 0) return(step(2, "Fires", "Choose the burned areas: a file, an Earth Engine asset or a public dataset."))
  if(running) return(step(4, "Jobs", paste0(sev_app_count(todo, "job"), " in progress. You can close the app, and the jobs continue.")))
  if(n("failed") > 0) return(step(4, "Jobs", paste0(sev_app_count(n("failed"), "job"), " failed. Select one to see why, and use Try again.")))
  if(n(c("ready", "running")) > 0) return(step(4, "Jobs", paste0(sev_app_count(n(c("ready", "running")), "job"), " to do. Use Run to start.")))
  if(nProducts > 0) return(step(5, "Products", paste0(sev_app_count(nProducts, "file"), " ready to see on the map.")))
  if(todo > 0) return(step(4, "Jobs", paste0(sev_app_count(todo, "job"), " waiting for the time windows to end. Use Run again after the date in the table.")))
  return(step(3, "Plan", "Choose the satellite, the index and the years, and add the jobs."))
}
