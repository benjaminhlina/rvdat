#' Pull GitHub Container of vdat-docker using `extract_vdat.sh`.
#'
#' @param print `logical` value that determines if the output is printed. Defaults
#' to `TRUE`.
#' @param pass_error logical. Defaults to FALSE. Capture and pass any error
#'    through to the user?
#' @param ... arguments passed to [`sys::exec_internal`].
#' @examples \dontrun{
#' extract_vdat()
#' }
#'
#' @export

extract_vdat <- function(print = TRUE, pass_error = FALSE, ...) {
  # is docker installed
  error_docker_install()
  # is docker running if not start it
  start_docker()
  # get path
  path <- package_path()

  error_path(path)

  vdat_path <- vdat_path()

  vdat_exists <- vdat_exists(vdat_path)

  # ---- path to shell file -----

  # ---- make it excutable -----

  sh_path <- file.path(path, "extract_vdat.sh") |>
    normalizePath()

  file_access <- file.access(sh_path, mode = 1)

  if (!(file_access %in% 0)) {
    sys::exec_internal("chmod", c("+x", sh_path))
  }
  to_update <- update_fathom(
    for_docker = TRUE,
    silent = FALSE
  )

  if (isTRUE(to_update)) {
    cli::cli_alert_warning(
      "You are using an out-of-date version of Fathom Connect."
    )
    answer <- readline("Proceed with extracting vdat? (Y/n): ")

    if (!identical(toupper(trimws(answer)), "Y")) {
      cli::cli_abort(
        "Please run {.code download_fathom(extract_vdat = FALSE, for_docker = TRUE)} to
          update to the newest version of Fathom Connect."
      )
    }
  }

  if (vdat_exists %in% FALSE) {
    installer_name <- "Install-Fathom-Connect-*"

    what <- file.path(path, installer_name) |>
      Sys.glob() |>
      normalizePath(mustWork = FALSE)

    sh_run <- sys::exec_internal(
      cmd = sh_path,
      args = what,
      error = pass_error,
      ...
    )

    # ----- git docker image size ----

    image_size <- image_size()

    # ----- print output -----
    if (isTRUE(print)) {
      print.vdat_docker(x = sh_run, image_size = image_size)
    }
    invisible(sh_run)
  } else {
    cli::cli_alert_info(
      "No need to extract {.file vdat.exe} as it exists at {.path {file.path(vdat_path, 'vdat.exe')}}. You can proceed using {.code vdat_docker()}."
    )
  }
}


#' Run `vdat.exe` in Docker
#'
#' Allows the ability to pull GitHub Container of vdat-docker using `run_vdat.sh`
#' and run `vdat.exe`.
#' @export

vdat_docker <- function(
  what = "--help",
  print = TRUE,
  pass_error = FALSE,
  ...
) {
  # ---- check if docker is installed piror to running -----
  error_docker_install()
  error_docker_start()
  # ---- check path and -----

  # get sh path
  path <- package_path()

  error_path(path)

  vdat_path <- vdat_path()

  vdat_exists <- vdat_exists(vdat_path)

  # ---- path to shell file -----
  sh_path <- file.path(path, "run_vdat.sh") |>
    normalizePath()

  file_access <- file.access(sh_path, mode = 1)

  if (!(file_access %in% 0)) {
    sys::exec_internal("chmod", c("+x", sh_path))
  }

  # ---- run vdat ------
  if (vdat_exists %in% TRUE) {
    if (length(what) %in% 1) {
      what <- strsplit(what, " +")[[1]]
    } else {
      what <- what
    }
  } else {
    cli::cli_abort(
      "{.file vdat.exe} doesn't exist at {.file {file.path(vdat_path, 'vdat.exe')}}. Please run {.code extract_vdat()}."
    )
  }

  sh_run <- sys::exec_internal(
    cmd = sh_path,
    args = what,
    error = pass_error,
    ...
  )

  # ----- print output -----
  if (isTRUE(print)) {
    print.vdat_docker(x = sh_run)
  }
  invisible(sh_run)
}
