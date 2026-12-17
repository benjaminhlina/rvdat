#' Write the location of `vdat.exe` to the environmental variables.
#'
#' @param here location of `vdat.exe`, either a full path name or relative
#'    to the current working directory. Defaults to the value of the "VDAT_EXE"
#'    environment variable
#' @param wine location of `wine.exe`, either a full path name or relative
#'    to the current working directory. Defaults to the value of the "VDAT_EXE"
#'    environment variable. Only used on Linux or Mac operating systems.
#' @param mode a `character` that is either `"auto"`, `"wine"`, or `"docker"`
#'    which controls how this detects if both Wine and Docker are installed.
#'    default is `"auto"`.
#' @export
#' @examplesIf all(skip_example_on_ci(), skip_example_on_runiverse())
#'
#' # Auto-find vdat:
#' vdat_here(mode = "wine")
#'
#' # Provide an explicit location:
#' vdat_here("c:/program files/innovasea/fathom connect/vdat.exe")
vdat_here <- function(
  here = Sys.getenv("RVDAT_EXE"),
  wine = Sys.getenv("RVDAT_WINE_EXE"),
  mode = c("auto", "wine", "docker")
) {
  if (dir.exists(here)) {
    cli::cli_abort(
      c("x" = "Please include the file name in the path.")
    )
  }

  current_os <- Sys.info()["sysname"]
  Sys.unsetenv("RVDAT_MODE")
  # Check for Wine installation on non-Windows OSes
  if (current_os != "Windows") {
    have_wine <- file.exists(wine) ||
      tryCatch(
        {
          find_wine()
          TRUE
        },
        error = function(e) FALSE
      )
    have_docker <- nzchar(Sys.which("docker"))

    if (mode == "auto") {
      mode <- if (have_wine && have_docker) {
        if (interactive()) {
          c("wine", "docker")[
            utils::menu(
              c("Wine", "Docker"),
              title = "Wine and Docker found. Use:"
            )
          ]
        } else {
          "wine"
        }
      } else if (have_docker) {
        "docker"
      } else {
        "wine"
      }
    }

    if (mode == "docker") {
      alert_mode("docker")
      Sys.setenv(RVDAT_MODE = "docker")
      Sys.setenv(RVDAT_WINE_EXE = "")
      return(invisible("docker"))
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

  vdat_env
}
