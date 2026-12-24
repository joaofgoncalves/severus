## ----------------------------------------------------------------------------------- ##
## PROGRESS OF THE WORK, IN THE APP ----
## ----------------------------------------------------------------------------------- ##


# When a process in the background started: the first line of its file. NULL if not known.
sev_app_started <- function(path){
  if(!file.exists(path)) return(NULL)
  x <- grep("^Started: ", readLines(path, n = 5, warn = FALSE), value = TRUE)
  if(length(x) == 0) return(NULL)
  as.POSIXct(gsub("^Started: | UTC$", "", x[1]), tz = "UTC")
}


# "12 min", "1 h 05 min"
sev_app_elapsed <- function(started, now = Sys.time()){
  if(is.null(started) || is.na(started)) return("")
  m <- max(0, floor(as.numeric(difftime(now, started, units = "mins"))))
  if(m < 1) "less than 1 min" else if(m < 60) paste(m, "min") else sprintf("%d h %02d min", as.integer(m %/% 60), as.integer(m %% 60))
}


# Jobs of the current run: to do, running, or ended after it started
sev_app_run_jobs <- function(jobs, started){
  if(is.null(jobs) || nrow(jobs) == 0) return(jobs)
  from  <- if(is.null(started)) "9999" else format(started, "%Y-%m-%d %H:%M:%S", tz = "UTC")
  ended <- jobs$status %in% c("done", "failed", "cancelled") & !is.na(jobs$finished) & jobs$finished >= from
  jobs[jobs$status %in% c("ready", "running") | ended, , drop = FALSE]
}


# The way of a job, with the parts that are done at Google
SEV_APP_STAGES <- list(fires    = list("Read the fires",       FALSE),
                       earth    = list("Google calculates",    TRUE),
                       download = list("Download",             TRUE),
                       merge    = list("Join the batches",     FALSE),
                       metadata = list("Write the metadata",   FALSE))


# What is happening now, and how much is ready. `quiet`: no message since it started. `files`
# are the datasets that are not in Earth Engine.
sev_app_progress <- function(jobs, batches = NULL, started = NULL, quiet = FALSE, stopping = FALSE, files = NULL){

  j     <- sev_app_run_jobs(jobs, started)
  n     <- if(is.null(j)) 0 else nrow(j)
  ended <- if(n == 0) logical() else j$status %in% c("done", "failed", "cancelled")
  open  <- if(n == 0) integer() else j$jobID[j$status == "running"]
  b     <- if(!is.null(batches)) batches[batches$jobID %in% open, , drop = FALSE]
  sent  <- if(is.null(b)) character() else b$geeState[b$status %in% c("submitting", "submitted")]
  stage <- if(n == 0) character() else j$stage[j$status == "running"]

  now  <- if(length(sent) > 0) "earth" else
          if("download" %in% stage || any(b$status == "exported")) "download" else
          if("merge" %in% stage) "merge" else
          if("metadata" %in% stage) "metadata" else "fires"
  step <- if(stopping) "Stopping after this step" else
          if(quiet) "Connecting to Google" else
          switch(now,
                 earth    = if("RUNNING" %in% sent) "Google Earth Engine is calculating" else "Sent to Google Earth Engine, waiting in its queue",
                 download = "Downloading the files",
                 merge    = "Joining the batches",
                 metadata = "Writing the descriptions",
                 fires    = "Reading the fires")
  # Fires of an asset are read at Google
  gee  <- SEV_APP_STAGES[[now]][[2]] || quiet || (now == "fires" && n > 0 && !all(j$burntAreaDataset[!ended] %in% files))

  detail <- c(if(n > 1) sprintf("%d of %d jobs done", sum(ended), n),
              if(!is.null(b) && nrow(b) > 0) sprintf("%d of %s ready", sum(b$status == "downloaded"), sev_app_count(nrow(b), "batch")))
  share  <- if(n == 0) 0 else mean(ifelse(ended, 1, pmin(j$progress, 0.98)))
  return(list(step = step, detail = paste(detail, collapse = ", "), share = share, gee = gee, stage = if(!quiet && !stopping) now,
              alone = sum(!ended) == 1))
}


# The bar at the top of every page while something is running. `alone`: only one job is left, so
# the stages before this one ended.
sev_app_run_bar <- function(step, detail = "", share = NULL, elapsed = "", page = "Jobs", here = FALSE, gee = FALSE, stage = NULL, alone = FALSE){
  all  <- names(SEV_APP_STAGES)
  past <- if(alone && !is.null(stage)) all[seq_along(all) < match(stage, all)]
  shiny::div(
    class = "run-bar",
    shiny::div(class = "run-line",
               sev_app_where(gee, busy = TRUE),
               shiny::strong(role = "status", step),
               shiny::span(paste(c(detail, if(nzchar(elapsed)) paste("running for", elapsed))[nzchar(c(detail, if(nzchar(elapsed)) elapsed))], collapse = ", ")),
               if(!here) sev_app_go(page, paste("See", tolower(page)))),
    if(!is.null(stage)) shiny::tags$ul(class = "stages", lapply(all, function(s){
      shiny::tags$li(class = if(s == stage) "now" else if(s %in% past) "done", `aria-current` = if(s == stage) "step", SEV_APP_STAGES[[s]][[1]], if(SEV_APP_STAGES[[s]][[2]] || (gee && s == stage)) sev_app_gee_icon())
    })),
    if(!is.null(share)) shiny::div(class = "bar thin", shiny::div(style = sprintf("width: %.0f%%; background: #A63C17;", 100 * share))),
    shiny::div(class = "help", "You can close this page, and the work goes on. To see it again, open the app with this project folder. Keep the computer on and connected."))
}


# A button that opens a page
sev_app_go <- function(page, text, class = "btn-sm btn-outline-primary"){
  shiny::tags$button(type = "button", class = paste("btn", class), `data-page` = page,
                     onclick = "Shiny.setInputValue('goTo', this.dataset.page, {priority: 'event'})", text)
}


# The last message of a process, without the symbol at the start
sev_app_last_line <- function(path){
  x <- strsplit(sev_app_log(path), "\n", fixed = TRUE)[[1]]
  x <- x[!grepl("^Started: ", x)]
  if(length(x) == 0) return(NULL)
  sub("^([^A-Za-z0-9]+|[ivx] )", "", utils::tail(x, 1))   # cli writes "i " where it has no symbols
}


## Windows at the start and at the end ----

sev_app_starting <- function(){
  shiny::modalDialog(
    title = "Starting", footer = NULL, easyClose = FALSE,
    sev_app_waiting_line("Starting another R process on this computer, which works in the background. This takes some seconds."))
}


sev_app_has_started <- function(what, after = "The bar at the top of the page shows what is happening.", folder = "my-folder"){
  shiny::modalDialog(
    title = "The work has started", easyClose = TRUE, footer = shiny::modalButton("OK"),
    shiny::div(class = "wait-line mb-3", sev_app_where(TRUE), shiny::div(what)),
    shiny::tags$ul(
      shiny::tags$li(shiny::strong("You can close this page and the app."), " The work goes on in the background."),
      shiny::tags$li(shiny::strong("To see it again,"), " use this in R, or open the app and choose the project folder with Browse: ",
                     shiny::tags$code(sprintf("severus::sev_app(\"%s\")", folder))),
      shiny::tags$li(shiny::strong("Keep the computer on, awake and connected to the internet.")),
      shiny::tags$li("If the computer stops, nothing is lost and nothing is paid twice. Open the app and start again: it continues.")),
    shiny::p(class = "mb-0", after))
}


# What happened since the start: title, lines of text, and if there are products to see
sev_app_result <- function(jobs, started = NULL, failure = NULL, stopped = FALSE){

  j    <- sev_app_run_jobs(jobs, started)
  n    <- function(x, status) if(is.null(x)) 0 else sum(x$status %in% status)
  done <- n(j, "done")
  bad  <- n(j, "failed")
  left <- n(jobs, c("ready", "running"))
  wait <- n(jobs, "waiting")

  title <- if(!is.null(failure)) "The work stopped with an error" else
           if(stopped) "Stopped" else
           if(bad > 0) "Finished, with problems" else
           if(done > 0) "Finished" else "Nothing was calculated"
  text  <- c(failure,
             if(done > 0) sprintf("%s ready.", sev_app_products_of(j)),
             if(bad > 0) sprintf("%s failed: %s", sev_app_count(bad, "job"), sev_app_text(stats::na.omit(c(j$error[j$status == "failed"], "see the Jobs page."))[1])),
             if(left > 0) sprintf("%s not finished. Use Run to continue.", sev_app_count(left, "job")),
             if(left > 0 && !stopped && is.null(failure)) "This can happen when the part of the quota that you chose is used, or if the work was interrupted. See the messages.",
             if(wait > 0) sprintf("%s waiting until the time windows end. Use Run again after the date in the table of the Jobs page.", sev_app_count(wait, "job")))
  return(list(title = title, text = if(length(text) > 0) text else "There was nothing to do.", products = done > 0, ok = is.null(failure) && bad == 0))
}


sev_app_products_of <- function(jobs){
  jobs <- jobs[jobs$status == "done", ]
  sprintf("%s (%s)", sev_app_count(sum(lengths(strsplit(jobs$indicators, ","))), "product"), sev_app_count(nrow(jobs), "job"))
}


sev_app_ended <- function(result, page = "Jobs"){
  go <- function(page, text, class) shiny::tagAppendAttributes(sev_app_go(page, text, class), `data-bs-dismiss` = "modal")
  shiny::modalDialog(
    title = result$title, easyClose = TRUE,
    sev_app_said(result$text, if(result$ok && result$products) "done" else if(result$ok) "note" else "error"),
    footer = shiny::tagList(
      shiny::modalButton("Close"),
      if(!result$ok || !result$products) go(page, "See the messages", "btn-outline-primary"),
      if(result$products) go("Products", "See the products", "btn-primary")))
}
