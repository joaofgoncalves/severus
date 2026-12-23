
## ----------------------------------------------------------------------------------- ##
## WINDOW TO CHOOSE FOLDERS AND FILES ----
## ----------------------------------------------------------------------------------- ##


# The app shows its own window, because those of each system can open behind the browser and
# do not exist when R is on a server.


SEV_BROWSE_FILES <- "[.](gpkg|geojson|json|kml|shp|zip)$"


# One way to write paths, with / and without it at the end, except D:/
sev_browse_path <- function(path){
  path <- gsub("\\", "/", trimws(path %||% ""), fixed = TRUE)
  path <- gsub("^\"|\"$", "", path)   # Windows copies paths with quotes
  if(!nzchar(path)) stop("Write or choose a folder.", call. = FALSE)
  if(grepl("^[A-Za-z]:$", path)) path <- paste0(path, "/")
  if(!file.exists(path)) stop("This does not exist: ", path, call. = FALSE)
  normalizePath(path, winslash = "/", mustWork = FALSE)
}


sev_browse_join <- function(dir, name) paste0(sub("/$", "", dir), "/", name)


# The first folder that exists, from the one in the page upwards
sev_browse_start <- function(path){
  path <- normalizePath(if(is.null(path) || !nzchar(trimws(path))) "." else trimws(path), winslash = "/", mustWork = FALSE)
  while(!dir.exists(path)){
    if(dirname(path) == path) return(normalizePath(".", winslash = "/"))
    path <- dirname(path)
  }
  return(path)
}


# Folders, and files with polygons. Hidden ones are left out.
sev_browse_list <- function(dir, files = FALSE){
  name   <- list.files(dir)
  name   <- name[!grepl("^[$]|^System Volume Information$", name)]
  path   <- sev_browse_join(dir, name)[seq_along(name)]
  folder <- dir.exists(path)
  out    <- data.frame(name = name, path = path, folder = folder)
  out    <- out[folder | (files & grepl(SEV_BROWSE_FILES, name, ignore.case = TRUE)), ]
  out[order(!out$folder, tolower(out$name)), ]
}


# Where to start: the folders of the user and the disks
sev_browse_places <- function(){

  tidy <- function(x) normalizePath(x, winslash = "/", mustWork = FALSE)
  if(.Platform$OS.type == "windows"){
    disks <- paste0(LETTERS[-(1:2)], ":/")
    disks <- disks[dir.exists(disks)]
    out   <- c(stats::setNames(c(Sys.getenv("USERPROFILE"), path.expand("~")), c("Home", "Documents")), stats::setNames(disks, sub("/", "", disks)))
  }else{
    out   <- c(Home = path.expand("~"), Computer = "/", Disks = if(dir.exists("/Volumes")) "/Volumes")
  }
  out[] <- tidy(out)
  out[dir.exists(out) & !duplicated(out)]
}


sev_browse_window <- function(files){
  shiny::modalDialog(
    title = if(files) "Choose the file with the burned areas" else "Choose the project folder", size = "l", easyClose = TRUE,
    shiny::uiOutput("browser"),
    footer = shiny::tagList(
      shiny::modalButton("Cancel"),
      if(!files) shiny::actionButton("browseUse", "Use this folder", class = "btn-primary")))
}


sev_browse_page <- function(dir, files, places){

  to <- function(path, ..., class = "btn btn-sm btn-outline-secondary"){
    shiny::tags$button(type = "button", class = class, `data-path` = path, ...,
                       onclick = "Shiny.setInputValue('browseGo', this.dataset.path, {priority: 'event'})")
  }
  x    <- sev_browse_list(dir, files)
  most <- 1000

  shiny::tagList(
    shiny::div(class = "actions", to(dirname(dir), "Up one folder"), lapply(names(places), function(nm) to(places[[nm]], nm))),
    shiny::div(class = "path-row", shiny::textInput("browsePath", paste("Folder:", if(nzchar(basename(dir))) basename(dir) else dir), dir),
               shiny::actionButton("browseOpen", "Go", class = "btn-outline-secondary")),
    shiny::div(
      class = "browse-list",
      if(nrow(x) == 0) shiny::div(class = "empty", if(files) "There are no folders or files with polygons here." else "There are no folders here."),
      lapply(seq_len(min(nrow(x), most)), function(i){
        to(x$path[i], shiny::icon(if(x$folder[i]) "folder" else "file"), x$name[i], class = NULL)
      }),
      if(nrow(x) > most) shiny::p(class = "help", paste("Only the first", most, "are shown. Write the path above."))),
    if(!files && file.exists(file.path(dir, "severus.yml"))) shiny::p(class = "help", "This folder has a project. Its settings will be opened."),
    if(!files) shiny::div(class = "path-row", shiny::textInput("browseNew", "New folder here (optional)", placeholder = "Name"),
                          shiny::actionButton("browseMake", "Create", class = "btn-outline-secondary")))
}
