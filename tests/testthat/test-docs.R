# The README and the guides must follow the package. They are only in the source folder.

docs_file <- function(...){
  path <- testthat::test_path("..", "..", ...)
  # An installed package can have the README, but not the guides
  skip_if(!all(file.exists(c(path, testthat::test_path("..", "..", "vignettes")))), "not in the source folder")
  path
}

# Text without its blocks of code
docs_text <- function(path){
  x    <- readLines(path, encoding = "UTF-8", warn = FALSE)
  code <- grepl("^\\s*```", x)
  x[!code & cumsum(code) %% 2 == 0]
}

docs_links <- function(text){
  gsub("^\\]\\(|\\)$", "", unlist(regmatches(text, gregexpr("\\]\\([^)]+\\)", text))))
}

docs_guides <- function() sub("[.]Rmd$", "", list.files(docs_file("vignettes"), "[.]Rmd$"))

# Addresses of the sections of a guide, as pandoc writes them
docs_sections <- function(guide){
  title <- grep("^#+ ", docs_text(docs_file("vignettes", paste0(guide, ".Rmd"))), value = TRUE)
  title <- gsub("[^a-z0-9 _.-]", "", tolower(sub("^#+ ", "", title)))
  gsub(" +", "-", sub("^[^a-z]+", "", title))
}

# Address of the website, from its settings
docs_site <- function() yaml::read_yaml(docs_file("_pkgdown.yml"))$url

# R code of a document, block by block
docs_code <- function(path){
  x     <- readLines(path, encoding = "UTF-8", warn = FALSE)
  start <- grep("^```(r|\\{r.*\\})\\s*$", x)
  end   <- grep("^```\\s*$", x)
  lapply(start, function(i) x[seq_len(min(end[end > i]) - i - 1) + i])
}

# Calls to functions of the package, also inside other calls. Hidden code, which draws figures,
# can use internal functions with three colons.
docs_calls <- function(x){
  if(is.call(x)){
    name <- x[[1]]
    if(is.call(name) && identical(name[[1]], as.name(":::"))) return(unlist(lapply(as.list(x)[-1], docs_calls), recursive = FALSE))
    if(is.call(name) && length(name) == 3 && identical(name[[2]], as.name("severus"))) name <- name[[3]]
    own  <- if(is.name(name) && startsWith(as.character(name), "sev_")) list(list(name = as.character(name), args = setdiff(names(x), "")))
    return(c(own, unlist(lapply(as.list(x), docs_calls), recursive = FALSE)))
  }
  if(is.expression(x)) return(unlist(lapply(as.list(x), docs_calls), recursive = FALSE))
  NULL
}

test_that("the code of the README and the guides uses functions and arguments that exist", {
  files <- c(docs_file("README.md"), list.files(docs_file("vignettes"), "[.]Rmd$", full.names = TRUE))
  n <- 0
  for(file in files) for(code in docs_code(file)){
    for(call in docs_calls(parse(text = code))){
      where <- paste0(basename(file), ": ", call$name)
      expect_true(call$name %in% getNamespaceExports("severus"), label = paste(where, "is exported"))
      args <- names(formals(getExportedValue("severus", call$name)))
      if(!("..." %in% args)) expect_equal(setdiff(as.character(call$args), args), character(), label = paste(where, "arguments that do not exist"))
      n <- n + 1
    }
  }
  expect_gt(n, 40)
})

test_that("functions of other packages in the README and the guides exist", {
  files <- c(docs_file("README.md"), list.files(docs_file("vignettes"), "[.]Rmd$", full.names = TRUE))
  text  <- unlist(lapply(files, readLines, encoding = "UTF-8", warn = FALSE))
  calls <- unique(unlist(regmatches(text, gregexpr("(rgee|reticulate)::[A-Za-z_]+", text))))
  expect_gt(length(calls), 4)
  for(call in strsplit(calls, "::")) expect_true(call[2] %in% getNamespaceExports(call[1]), label = paste(call, collapse = "::"))
})

test_that("no document has private details", {
  files <- c(docs_file("README.md"), docs_file("NEWS.md"), docs_file("CLAUDE.md"),
             list.files(docs_file("vignettes"), "[.]Rmd$", full.names = TRUE))
  private <- c(email           = "[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+[.][A-Za-z]{2,}",
               userFolder      = "([A-Za-z]:[/\\\\]+Users|/home|/Users)[/\\\\]+[A-Za-z0-9]",
               loginCode       = "4/[01][A-Za-z0-9_-]{20,}",
               token           = "ya29[.]|1//[A-Za-z0-9_-]{20,}|AIza[A-Za-z0-9_-]{20,}",
               key             = "PRIVATE KEY|private_key",
               projectNumber   = "\\b[0-9]{11,12}\\b",
               # Google makes IDs such as word-word-123456
               projectID       = "\\b[a-z]+-[a-z]+-[0-9]{6}\\b")
  for(file in files) for(type in names(private)){
    # example.org is reserved for examples: nobody has an address there
    text <- gsub("\\b[a-z]+@example[.]org\\b", "", readLines(file, encoding = "UTF-8", warn = FALSE))
    expect_equal(grep(private[[type]], text, value = TRUE), character(), label = paste(basename(file), type))
  }
  # The patterns find what they should
  bad <- c("me@example.org", "C:/Users/someone", paste0("4/1", strrep("a", 30)), paste0("AIza", strrep("b", 30)),
           "BEGIN PRIVATE KEY", "123456789012", "happy-river-123456")
  expect_true(all(mapply(grepl, private, bad)))
})

test_that("the package has one author", {
  authors <- eval(parse(text = read.dcf(docs_file("DESCRIPTION"), "Authors@R")))
  expect_equal(format(authors, include = c("given", "family")), "Joao Goncalves")
})

test_that("links and pictures of the README exist", {
  readme <- docs_file("README.md")
  text   <- paste(readLines(readme, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  link   <- docs_links(text)
  local  <- sub("#.*$", "", link[!grepl("^(https?:|#)", link)])
  expect_gt(length(local), 1)
  expect_equal(local[!file.exists(file.path(dirname(readme), local))], character())

  # Links to a title of the same page, as GitHub writes them
  title <- grep("^#+ ", strsplit(text, "\n")[[1]], value = TRUE)
  title <- gsub(" ", "-", gsub("[^a-z0-9 -]", "", tolower(sub("^#+ ", "", title))))
  expect_equal(setdiff(sub("^#", "", grep("^#", link, value = TRUE)), title), character())
})

test_that("the README names all the steps of the app", {
  text <- paste(readLines(docs_file("README.md"), encoding = "UTF-8", warn = FALSE), collapse = "\n")
  for(page in c("Setup", "Fires", "Plan", "Jobs", "Products")) expect_match(text, paste0("**", page, ".**"), fixed = TRUE)
})

test_that("every guide is in the README, in ?severus and in the menu of the website", {
  guides <- docs_guides()
  expect_gt(length(guides), 6)
  for(file in c("README.md", "R/severus-package.R")){
    links <- docs_links(readLines(docs_file(file), encoding = "UTF-8", warn = FALSE))
    expect_equal(setdiff(paste0(docs_site(), "articles/", guides, ".html"), links), character(), label = file)
  }
  menu <- unlist(lapply(yaml::read_yaml(docs_file("_pkgdown.yml"))$articles, `[[`, "contents"))
  expect_setequal(menu, guides)
})

test_that("links to the guides go to pages and sections that exist", {
  site  <- paste0(docs_site(), "articles/")
  names <- docs_guides()
  parts <- stats::setNames(lapply(names, docs_sections), names)
  exists <- function(link){
    page    <- sub("[.]html.*$", "", link)
    section <- if(grepl("#", link)) sub("^.*#", "", link)
    page %in% names && (is.null(section) || section %in% parts[[page]])
  }

  # The README and the help pages link to the website
  files <- c(docs_file("README.md"), docs_file("vignettes", "README.md"), list.files(docs_file("R"), "[.]R$", full.names = TRUE))
  n <- 0
  for(file in files){
    links <- docs_links(readLines(file, encoding = "UTF-8", warn = FALSE))
    links <- sub(site, "", links[startsWith(links, site) & links != site], fixed = TRUE)
    for(link in links) expect_true(exists(link), label = paste0(basename(file), ": ", link))
    n <- n + length(links)
  }
  expect_gt(n, 20)

  # The guides link to each other by file, which works on the website and in the installed package
  for(guide in names){
    links <- docs_links(docs_text(docs_file("vignettes", paste0(guide, ".Rmd"))))
    links <- sub("^#", paste0(guide, ".html#"), links[!grepl("^https?:", links)])
    links <- links[!file.exists(file.path(docs_file("vignettes"), sub("[)]?[{].*$", "", links)))]   # pictures
    for(link in links) expect_true(exists(link), label = paste0(guide, ": ", link))
  }
  expect_false(exists("setup.html#not-there"))
  expect_false(exists("not-there.html"))
})

test_that("the app opens the guides on the website", {
  app <- readLines(docs_file("R", "app.R"), encoding = "UTF-8", warn = FALSE)
  expect_match(grep("\"Guides\"", app, value = TRUE), paste0("href = \"", docs_site(), "articles/\""), fixed = TRUE)
})

test_that("readers are not sent to the source of a guide", {
  files <- c(docs_file("README.md"), list.files(docs_file("vignettes"), "[.](Rmd|md)$", full.names = TRUE),
             list.files(docs_file("R"), "[.]R$", full.names = TRUE))
  for(file in files){
    links <- docs_links(readLines(file, encoding = "UTF-8", warn = FALSE))
    expect_equal(grep("[.]Rmd", links, value = TRUE), character(), label = basename(file))
  }
})
