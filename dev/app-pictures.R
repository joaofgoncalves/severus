# Pictures of the app for the guides, taken from the demo (dev/app-demo.R), which does not
# connect to Google. Needs the packages chromote and magick, and Chrome or Edge.
#
# 1. In one R session, from the package folder:
#      source("dev/app-demo.R")
#      app_demo(slow = 0.3, fail = "login", datasets = list(sev_dataset("Annual fires", code = "AF",
#        asset = "projects/my-project/assets/annual_fires", dateField = "start_date", idField = "fire_id")))
# 2. In another one:
#      source("dev/app-pictures.R"); app_pictures()

app_pictures <- function(url = "http://127.0.0.1:4321", folder = "vignettes/figures", width = 1280, height = 800){

  b <- chromote::ChromoteSession$new(width = width, height = height)
  on.exit(b$close())
  js   <- function(code) b$Runtime$evaluate(code)$result$value
  wait <- function(seconds) Sys.sleep(seconds)
  page <- function(name){ js(sprintf("Shiny.setInputValue('goTo', '%s', {priority: 'event'})", name)); wait(2) }
  save <- function(name){
    png <- tempfile(fileext = ".png")
    b$screenshot(png, selector = "html", cliprect = c(0, 0, width, height), scale = 1.5)
    magick::image_write(magick::image_convert(magick::image_read(png), "jpeg"), file.path(folder, paste0(name, ".jpg")), quality = 82)
  }

  b$Page$navigate(url)
  wait(6)

  # The Plan page with two indices: the line below the indicators says which get DELTA only
  page("Plan")
  js("$('#baseIndex')[0].selectize.setValue(['NBR', 'NDVI'])")
  wait(2)
  save("plan")

  # The window to sign in to Google, when the login has expired
  js("Shiny.setInputValue('connectNow', Date.now(), {priority: 'event'})")
  wait(4)
  save("sign-in")

  # After the login: jobs that run, with the bar at the top of the page
  js("$('#signInStart').click()")
  wait(8)
  js("$('#baseIndex')[0].selectize.setValue(['NBR'])")
  js("$('#years')[0].selectize.setValue(['2024'])")
  js("$('#postFireRef')[0].selectize.setValue(['3', '12'])")
  wait(4)
  js("$('#addJobs').click()")
  wait(5)
  page("Jobs")
  js("$('#runJobs').click()")
  wait(9)
  js("$('.modal .btn').first().click()")
  wait(3)
  save("jobs")
  invisible(TRUE)
}
