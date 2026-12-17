#' Download Fathom Connect
#'
#' Downloads the Fathom Connect installer from Innovasea
#'
#' @param outdir output directory for the Fathom Connect installer. Defaults to the
#'  current working directory.
#' @param timeout how long to wait for the websites to respond in seconds. Defaults
#'  to 30 seconds.
#' @param extract_vdat Extract `vdat.exe` from the downloaded Fathom Connect installer?
#'  Defaults to TRUE.
#' @param wine_prefix Currently unused. Eventually will allow installation into a
#'   custom Wine prefix.
#' @param docker a logical value that determines where to download and unzip
#'   fathom connect. Default is `FALSE`. If `TRUE` it will download and unzip the installer
#'   in the root directory of the package i.e., `normalizePath(find.package("rvdat"))`. `
#'
#' @export
download_fathom <- function(
  outdir = getwd(),
  timeout = 30,
  extract_vdat = TRUE,
  wine_prefix = NULL,
  docker = FALSE
) {
  error_package(pkg = "chromote", site = "https://rstudio.github.io/chromote")

  cli::cli_alert_warning(
    c(
      "Use of this function means that you agree to ",
      "Innovasea's Fathom Connect End User License Agreement!\n\n"
    ),
    wrap = TRUE
  )

  base_url <- "https://support.fishtracking.innovasea.com/s/downloads"
  dir.create(outdir, showWarnings = FALSE, recursive = TRUE)

  # instead of creating temp director and saving it as an option here we
  # can use the base tools functions to cache the location
  if (isTRUE(docker)) {
    # rm_fathom_connect()
    outdir <- tools::R_user_dir("rvdat", "cache")
    # outdir <- tempfile("rvdat_fathom_")
    dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
    outdir <- normalizePath(outdir)
    options(rvdat.fathom_dir = outdir)

    installer <- Sys.glob(file.path(outdir, "Install-Fathom-Connect-*"))

    if (length(installer) > 0) {
      if (!isTRUE(update_fathom(docker = TRUE, silent = FALSE))) {
        cli::cli_alert_success(
          "Fathom Connect already exists at {.path {installer}} and does not need to be download. You can proceed to using {.code extract_vdat()}"
        )
        return(invisible(installer))
      }

      unlink(installer) # outdated, remove before downloading the new one
    }
  } else {
    outdir <- normalizePath(outdir, mustWork = TRUE)
  }

  session <- chromote::ChromoteSession$new()
  on.exit(session$close(), add = TRUE)

  # Allow Chromium to save files without prompting
  session$Browser$setDownloadBehavior(
    behavior = "allow",
    downloadPath = outdir
  )

  # Load the main downloads page and find Redirect=...salesforce.com links
  # with text content of "Fathom Connect Software".
  cli::cli_alert("Finding download URL from {.href {base_url}}...")
  session$Page$navigate(base_url, wait_ = FALSE)

  raw_href <- character(0)
  timeout_time <- Sys.time() + timeout
  while (Sys.time() < timeout_time) {
    res <- tryCatch(
      session$Runtime$evaluate(
        "
          JSON.stringify(
            Array.from(document.querySelectorAll('a'))
              .filter(a => a.textContent.trim() === 'Fathom Connect Software')
              .map(a => a.href)
          )
        "
      )$result$value,
      error = function(e) NULL
    )
    if (!is.null(res)) {
      raw_href <- unique(jsonlite::fromJSON(res))
      if (length(raw_href) > 0) break
    }
    Sys.sleep(0.5)
  }

  if (length(raw_href) == 0) {
    cli::cli_abort(
      "Timed out waiting for downloads page at {.href {base_url}}."
    )
  }

  # Extract URL after 'Redirect=' and insert '#' after '/p/'
  download_url <- raw_href |>
    gsub(".*Redirect=|&.*", "", x = _) |>
    # sub("&.*", "", x = _) |>
    utils::URLdecode() |>
    sub("/p/", "/p/#", x = _)

  # Get ready to "click" the download button at the above link
  original_files <- list.files(outdir, all.files = FALSE)

  cli::cli_alert("Clicking \"Download\" at {.href {download_url}}...")
  session$Page$navigate(download_url, wait_ = FALSE)

  clicked <- FALSE
  timeout_time <- Sys.time() + timeout
  while (Sys.time() < timeout_time) {
    clicked <- isTRUE(tryCatch(
      session$Runtime$evaluate(
        "
          (() => {
            // The download button opens a popup; redirect into the current tab
            window.open = function(url) {
              if (url) window.location.href = url;
              return window;
            };

            // Find the download button
            const exact = document.querySelector('#wrapper > div > div.slds-grid.slds-grid--align-spread.slds-p-around--medium.toptoolbar.toolbar.top.forceContentContentDistributionViewerToolbar > div.slds-align--absolute-center > div > button');
            const byText = Array.from(document.querySelectorAll('button'))
              .find(b => b.offsetParent !== null && b.textContent.trim() === 'Download');
            const btn = (exact && exact.offsetParent !== null) ? exact : byText;

            // Click the download button
            if (!btn) return false;
            btn.click();
            return true;
          })()
        "
      )$result$value,
      error = function(e) FALSE
    ))
    if (clicked) {
      break
    }
    Sys.sleep(0.5)
  }

  if (!clicked) {
    cli::cli_abort(
      "Timed out waiting for \"Download\" button at {.href {download_url}})."
    )
  }

  # Wait until a new file appears in outdir and any .crdownload temp file finishes
  timeout_time <- Sys.time() + 60
  finished <- FALSE
  while (Sys.time() < timeout_time) {
    Sys.sleep(0.5)
    current_files <- list.files(outdir, all.files = FALSE)
    in_progress <- grepl("\\.crdownload$", current_files)
    saved <- setdiff(current_files[!in_progress], original_files)

    if (length(saved) > 0 && !any(in_progress)) {
      cli::cli_alert("Downloaded: {.path {saved}}.")
      finished <- TRUE
      break
    }
  }

  if (!finished) {
    cli::cli_abort("Timed out waiting for file to download.")
  }

  cli::cli_alert("Extracting installer from `.zip` file...")

  zip_path <- file.path(outdir, saved)
  msi_files <- utils::unzip(zip_path, list = TRUE)
  utils::unzip(zip_path, exdir = outdir)
  file.remove(zip_path)
  out_path <- normalizePath(file.path(outdir, msi_files$Name))
  cli::cli_alert("Installer extracted to {.path {out_path}}.")

  if (isTRUE(extract_vdat)) {
    temp_dir <- normalizePath(file.path(tempdir(), "fathom_extract"))
    dir.create(temp_dir, recursive = TRUE, showWarnings = FALSE)
    vdat_path <- normalizePath(file.path(outdir, "vdat.exe"))

    if (.Platform$OS.type == "windows") {
      exit_code <- sys::exec_wait(
        cmd = "msiexec",
        args = c(
          "/a",
          out_path,
          "/qn",
          paste0("TARGETDIR=", temp_dir)
        )
      )
    } else {
      # find_wine()
      cli::cli_alert_info("Using Wine mode: EXPERIMENTAL!")

      Sys.setenv(
        WINEDEBUG = "-all",
        WINEPREFIX = file.path(temp_dir, "wine"),
        # Turn off interactive popups
        WINEDLLOVERRIDES = "mscoree,mshtml,winemac.drv,winex11.drv,winewayland.drv="
      )
      on.exit(
        Sys.unsetenv(c(
          "WINEDEBUG",
          "WINEPREFIX",
          "WINEDLLOVERRIDES"
        )),
        add = TRUE
      )

      # Fake the .NET frameworks needed to unpack
      sys::exec_wait(
        Sys.getenv("RVDAT_WINE_EXE"),
        c(
          "reg",
          "add",
          "HKLM\\SOFTWARE\\Microsoft\\NET Framework Setup\\NDP\\v4\\Full",
          "/v",
          "Release",
          "/t",
          "REG_DWORD",
          "/d",
          "378389",
          "/f",
          "/reg:32"
        ),
        std_out = FALSE,
        std_err = FALSE
      )

      exit_code <- sys::exec_wait(
        cmd = Sys.getenv("RVDAT_WINE_EXE"),
        args = c(
          "msiexec",
          "/a",
          paste0("Z:", gsub("/", "\\\\", out_path)),
          "/qn",
          paste0("TARGETDIR=Z:", gsub("/", "\\\\", temp_dir))
        )
      )
    }

    if (exit_code != 0) {
      cli::cli_abort("MSI extraction failed with exit code {exit_code}.")
    }

    file.copy(
      file.path(temp_dir, "Innovasea", "Fathom Connect", "vdat.exe"),
      vdat_path
    )
    unlink(temp_dir, recursive = TRUE, force = TRUE)

    out_path <- vdat_path
    cli::cli_alert("VDAT extracted to {.path {out_path}}.")
  }

  invisible(out_path)
}
