#' Set the location of `vdat.exe` to the environmental variables.
#'
#' @param here location of `vdat.exe`, either a full path name or relative
#'    to the current working directory. Defaults to the value of the "VDAT_EXE"
#'    environment variable
#' @param wine location of `wine.exe`, either a full path name or relative
#'    to the current working directory. Defaults to the value of the "VDAT_EXE"
#'    environment variable. Only used on Linux or Mac operating systems.
#' @param mode a `character` that is either `"wine"`, or `"docker"`
#'    which controls how this detects if both Wine and Docker are installed.
#'    default is `"wine"`.
#' @param silent a `logical` value that turns on and off if mode messaging.
#'    default is `FALSE`.
#' @export
set_vdat <- function(
  here = Sys.getenv("RVDAT_EXE"),
  wine = Sys.getenv("RVDAT_WINE_EXE"),
  mode = c("wine", "docker"),
  silent = FALSE
) {
  mode <- match.arg(mode)
  if (dir.exists(here)) {
    cli::cli_abort(
      c("x" = "Please include the file name in the path.")
    )
  }
  current_os <- Sys.info()["sysname"]
  Sys.unsetenv("RVDAT_MODE")
  # Check for Wine installation on non-Windows OSes
  if (current_os != "Windows") {
    if (mode == "docker") {
      error_docker_install()
      if (isFALSE(silent)) {
        alert_mode("docker")
      }
      Sys.setenv(RVDAT_MODE = "docker")
      Sys.setenv(RVDAT_WINE_EXE = "")
      return(invisible("docker"))
    }
    if (isFALSE(silent)) {
      alert_mode("wine")
    }
    if (file.exists(wine)) {
      Sys.setenv(RVDAT_WINE_EXE = wine)
    } else {
      find_wine()
    }
  }
  if (file.exists(here)) {
    Sys.setenv(RVDAT_EXE = here)
  } else {
    if (current_os == "Windows") {
      standard_location <- "C:/Program Files/Innovasea/Fathom Connect/vdat.exe"
    } else if (current_os %in% c("Darwin", "Linux")) {
      standard_location <-
        "~/.wine/drive_c/Program Files/Innovasea/Fathom Connect/vdat.exe"

      ## These no longer exist, but keeping them around in case Innovasea
      ##  provides Linux/Mac versions
      # Linux
      # "/usr/local/Innovasea/Fathom Connect/vdat"
      # Mac
      # "~/Applications/Innovasea/Fathom Connect/vdat"
    } else {
      cli::cli_abort(
        c("x" = "Unable to identify operating system.")
      )
    }

    if (file.exists(standard_location)) {
      Sys.setenv(RVDAT_EXE = standard_location)

      if (current_os %in% c("Linux", "Darwin")) {
        cli::cli_alert_info("VDAT detected in Wine installation.")
      }
    } else {
      cli::cli_abort(
        c("x" = "Unable to find vdat, please provide an explicit location.")
      )
    }
  }

  vdat_env <- Sys.getenv("RVDAT_EXE")

  if (here != vdat_env && here != "") {
    cli::cli_warn("vdat.exe not found at {here}, but at {vdat_env}.")
  }

  invisible(vdat_env)
}
