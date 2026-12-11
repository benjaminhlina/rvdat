# Returns a copy of download_fathom() with a fake browser, clock, unzip and
# installer, so no test touches the network or runs msiexec/Wine.
fake_download_fathom <- function(
  os = "windows",
  links = "https://x.test/login?Redirect=https%3A%2F%2Fy.test%2Fp%2Fabc&z=1",
  button = TRUE,
  download = "fathom.zip",
  exit_code = 0L,
  has_chromote = TRUE,
  package_dir = NULL,
  env = parent.frame()
) {
  log <- new.env()
  log$urls <- character()
  log$exec <- list()
  log$closed <- FALSE

  session <- list(
    Browser = list(setDownloadBehavior = function(behavior, downloadPath) {
      log$download_path <- downloadPath
    }),
    Page = list(navigate = function(url, wait_) {
      log$urls <- c(log$urls, url)
    }),
    Runtime = list(evaluate = function(js) {
      if (grepl("JSON.stringify", js, fixed = TRUE)) {
        value <- as.character(jsonlite::toJSON(as.character(links)))
      } else {
        value <- button
        if (button && !is.null(download)) {
          file.create(file.path(log$download_path, download))
        }
      }
      list(result = list(value = value))
    }),
    close = function() log$closed <- TRUE
  )

  testthat::local_mocked_bindings(
    ChromoteSession = list(new = function() session),
    .package = "chromote",
    .env = env
  )
  testthat::local_mocked_bindings(
    unzip = function(zipfile, list = FALSE, exdir = ".", ...) {
      if (list) return(data.frame(Name = "fathom.msi"))
      file.create(file.path(exdir, "fathom.msi"))
    },
    .package = "utils",
    .env = env
  )
  testthat::local_mocked_bindings(
    exec_wait = function(cmd, args = NULL, ...) {
      log$exec <- c(log$exec, list(list(cmd = cmd, args = args)))
      target <- grep("^TARGETDIR=", args, value = TRUE)
      if (length(target) > 0 && exit_code == 0L) {
        dir <- sub("^TARGETDIR=(Z:)?", "", target)
        if (os != "windows") dir <- gsub("\\", "/", dir, fixed = TRUE)
        dir <- file.path(dir, "Innovasea", "Fathom Connect")
        dir.create(dir, recursive = TRUE)
        writeLines("vdat", file.path(dir, "vdat.exe"))
      }
      exit_code
    },
    .package = "sys",
    .env = env
  )

  # Shadow base functions for this copy of the function only
  mocks <- new.env(parent = environment(download_fathom))
  clock <- as.POSIXct("2026-01-01", tz = "UTC")
  mocks$Sys.time <- function() clock <<- clock + 1
  mocks$Sys.sleep <- function(time) NULL
  mocks$.Platform <- list(OS.type = os)
  mocks$requireNamespace <- function(...) has_chromote
  mocks$find.package <- function(...) package_dir

  fun <- download_fathom
  environment(fun) <- mocks
  list(run = function(...) suppressMessages(fun(...)), fun = fun, log = log)
}

test_that("errors when chromote is not installed", {
  fake <- fake_download_fathom(has_chromote = FALSE)

  expect_error(fake$run(), "must\\s+be\\s+installed")
  expect_length(fake$log$urls, 0)
})

test_that("warns about the license agreement", {
  fake <- fake_download_fathom()
  out <- withr::local_tempdir()

  suppressMessages(
    expect_message(
      fake$fun(outdir = out, extract_vdat = FALSE),
      "License\\s+Agreement"
    )
  )
})

test_that("returns the extracted installer and removes the zip", {
  fake <- fake_download_fathom()
  out <- file.path(withr::local_tempdir(), "new", "dir")

  res <- fake$run(outdir = out, extract_vdat = FALSE)

  expect_equal(res, normalizePath(file.path(out, "fathom.msi")))
  expect_false(file.exists(file.path(out, "fathom.zip")))
  expect_length(fake$log$exec, 0)
  expect_true(fake$log$closed)
})

test_that("builds the download URL from the redirect link", {
  fake <- fake_download_fathom()

  fake$run(outdir = withr::local_tempdir(), extract_vdat = FALSE)

  expect_equal(fake$log$urls[2], "https://y.test/p/#abc")
})

test_that("for_docker downloads into the package directory", {
  pkg <- withr::local_tempdir()
  fake <- fake_download_fathom(package_dir = pkg)

  res <- fake$run(
    outdir = withr::local_tempdir(),
    extract_vdat = FALSE,
    for_docker = TRUE
  )

  expect_equal(fake$log$download_path, normalizePath(pkg))
  expect_equal(res, normalizePath(file.path(pkg, "fathom.msi")))
})

test_that("errors when the downloads page has no link", {
  fake <- fake_download_fathom(links = character())

  expect_error(
    fake$run(outdir = withr::local_tempdir()),
    "downloads page"
  )
  expect_true(fake$log$closed)
})

test_that("errors when the Download button never appears", {
  fake <- fake_download_fathom(button = FALSE)

  expect_error(fake$run(outdir = withr::local_tempdir()), "button")
})

test_that("errors when no file is downloaded", {
  fake <- fake_download_fathom(download = NULL)

  expect_error(fake$run(outdir = withr::local_tempdir()), "file to download")
})

test_that("errors when the download never finishes", {
  fake <- fake_download_fathom(download = "fathom.zip.crdownload")

  expect_error(fake$run(outdir = withr::local_tempdir()), "file to download")
})

test_that("extracts vdat.exe with msiexec on Windows", {
  fake <- fake_download_fathom(os = "windows")
  out <- withr::local_tempdir()

  res <- fake$run(outdir = out)

  expect_equal(res, normalizePath(file.path(out, "vdat.exe")))
  expect_true(file.exists(res))
  expect_equal(fake$log$exec[[1]]$cmd, "msiexec")
})

test_that("extracts vdat.exe with Wine elsewhere and unsets env vars", {
  skip_on_os("windows")
  withr::local_envvar(
    RVDAT_WINE_EXE = "wine",
    WINEDEBUG = NA,
    WINEPREFIX = NA,
    WINEDLLOVERRIDES = NA
  )
  fake <- fake_download_fathom(os = "unix")

  res <- fake$run(outdir = withr::local_tempdir())

  expect_true(file.exists(res))
  expect_equal(
    vapply(fake$log$exec, function(x) x$args[1], character(1)),
    c("reg", "msiexec")
  )
  expect_equal(
    unname(Sys.getenv(c("WINEDEBUG", "WINEPREFIX", "WINEDLLOVERRIDES"))),
    c("", "", "")
  )
})

test_that("errors when MSI extraction fails", {
  fake <- fake_download_fathom(exit_code = 1L)

  expect_error(fake$run(outdir = withr::local_tempdir()), "exit code 1")
})