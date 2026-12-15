#' Check for a Fathom Connect update
#'
#' @param outdir directory containing the Fathom Connect installer.
#' @param timeout how long to wait for the website to respond in seconds.
#' @param for_docker a logical value that determines where to download and unzip
#'   fathom connect. Default is `FALSE`. If `TRUE` it will download and unzip the installer
#'   in the root directory of the package i.e., `normalizePath(find.package("rvdat"))`. `
#' @param silent a logical value that turns off messages. Mostly used for internal
#' processes.
#'
#' @export
update_fathom <- function(
  outdir = getwd(),
  timeout = 30,
  for_docker = FALSE,
  silent = FALSE
) {
  error_package(pkg = "chromote", site = "https://rstudio.github.io/chromote")
  error_package(
    pkg = "jsonlite",
    site = "https://CRAN.R-project.org/package=jsonlite"
  )

  # Current version, from the .msi filename
  pattern <- "^Install-Fathom-Connect-([0-9]+\\.[0-9]+\\.[0-9]+)-.*\\.msi$"
  if (isTRUE(for_docker)) {
    outdir <- find.package("rvdat") |>
      normalizePath()
  } else {
    outdir <- normalizePath(outdir, mustWork = TRUE)
  }

  msi <- list.files(outdir, pattern = pattern)

  if (length(msi) == 0) {
    cli::cli_abort("No Fathom Connect installer found in {.path {outdir}}.")
  }
  current <- max(numeric_version(sub(pattern, "\\1", msi)))

  # Available version, from the Innovasea site
  session <- chromote::ChromoteSession$new()
  on.exit(session$close(), add = TRUE)

  evaluate <- function(js) {
    tryCatch(session$Runtime$evaluate(js)$result$value, error = function(e) {
      NULL
    })
  }

  wait_for <- function(f) {
    end <- Sys.time() + timeout
    while (Sys.time() < end) {
      out <- f()
      if (length(out) > 0) {
        return(out)
      }
      Sys.sleep(0.5)
    }
    cli::cli_abort("Timed out waiting for the Innovasea website.")
  }

  session$Page$navigate(
    "https://support.fishtracking.innovasea.com/s/downloads",
    wait_ = FALSE
  )

  href <- wait_for(function() {
    evaluate(
      "Array.from(document.querySelectorAll('a'))
         .find(a => a.textContent.trim() === 'Fathom Connect Software')?.href"
    )
  })

  download_url <- href |>
    gsub(".*Redirect=|&.*", "", x = _) |>
    utils::URLdecode() |>
    sub("/p/", "/p/#", x = _)

  session$Page$navigate(download_url, wait_ = FALSE)

  available <- wait_for(function() {
    text <- evaluate("document.title + ' ' + document.body.innerText")
    regmatches(
      text,
      regexpr("Fathom[ _-]*Connect[^0-9]{0,30}[0-9]+\\.[0-9]+\\.[0-9]+", text)
    )
  })
  available <- numeric_version(sub(".*[^0-9.]", "", available))

  if (isFALSE(silent)) {
    if (available > current) {
      cli::cli_alert_warning(
        "Fathom Connect {as.character(available)} is available (you have
      {as.character(current)}). Update with {.fn download_fathom}."
      )
    } else {
      cli::cli_alert_success(
        "Fathom Connect {as.character(current)} is up to date."
      )
    }
  }

  invisible(available > current)
}
