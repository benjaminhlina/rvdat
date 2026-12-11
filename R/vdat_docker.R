#' Run `vdat.exe` in docker
#'
#' Allows the ability to pull GitHub Container of vdat-docker using `vdat.sh`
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
  path <- find.package("rvdat") |>
    normalizePath()
  
  error_path(path)

  vdat_path <- file.path(Sys.getenv("HOME"), "vdat") |>
    normalizePath()

  vdat_exists <- file.exists(file.path(vdat_path, "vdat.exe"))

  # ---- path to shell file -----
  sh_path <- file.path(path, "vdat.sh") |>
    normalizePath()

  # ---- make it excutable -----
  sys::exec_internal("chmod", c("+x", sh_path))

 
  # ----- run extraction of vdat if needed -----
  if (vdat_exists == FALSE) {
    installer_name <- "Install-Fathom-Connect-*"

    what <- file.path(path, installer_name) |> 
      Sys.glob() |> 
      normalizePath(mustWork = FALSE)
  }
  # ---- run vdat ------
  if (vdat_exists == TRUE) {
    if (length(what) == 1) {
      what <- strsplit(what, " +")[[1]]
    } else {
       what <- what
    } 
    # what[1] <- sprintf(" %s", what[1])
}
  sh_run <- sys::exec_internal(
    cmd = sh_path,
    args = what,
    error = FALSE, 
    ...
    )

  # ----- git docker image size ----


  image_size <- image_size()

  # ----- print output -----
  print.vdat_docker(x = sh_run, image_size = image_size)
}
