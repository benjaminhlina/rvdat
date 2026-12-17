#' Alert functions
#'
#' @param mode a `character` that is either `"docker"` or `"wine". `
#' @name alert_functions
#' @keywords internal

# these could be converted into one function with arg mode that is either
# "wine" or "docker".
alert_mode <- function(mode = c("docker", "wine")) {
  if (mode %in% "docker") {
    docker_info <- is_docker_running()
    status <- docker_info$status
    if (status %in% 0) {
      cli::cli_alert_info("Using Docker mode.")
    }
  }

  if (mode %in% "wine") {
    # if (Sys.getenv("RVDAT_WINE_EXE") != "") {
    cli::cli_alert_info("Using Wine mode.")
    # }
  }
}

#' Miscellaneous functions for package checking, building, and CI
#'
#' `skip_example_on_ci` and `skip_example_on_runiverse` check the environment for
#'    variables called "CI" and "MY_UNIVERSE", respectively, and return `TRUE`
#'    if it does not exist. Used to run examples if the package is being built
#'    locally and there's a chance that `vdat.exe` exists. If the package is being built on
#'    a continuous integration platform like GitHub Actions, the "CI" variable
#'    will be `TRUE` and `skip_example_on_ci` will return `FALSE`. If it is being
#'    built locally, "CI" will be "" and `skip_example_on_ci` will return
#'    `TRUE`. Similarly, if the package is being built on R-Universe, the
#'    "MY_UNIVERSE" variable will have your universe's name.
#'
#' @name CI_utilities
#' @export

skip_example_on_ci <- function() {
  Sys.getenv("CI") == ""
}

#' @rdname CI_utilities
#' @export

skip_example_on_runiverse <- function() {
  Sys.getenv("MY_UNIVERSE") == ""
}

#' Error functions
#'
#' @param x argument
#' @param valid_args vector of valid arguments
#'
#' @keywords internal
#' @name error_functions

error_args <- function(x, valid_args) {
  if (!is.character(x) || !all(x %in% valid_args)) {
    cli::cli_abort(c(
      "Invalid argument(s) passed.",
      "x" = "Got: {.val {x}}",
      "i" = "Valid options are {.val {valid_args}}."
    ))
  }
}

#' @keywords internal
#' @rdname error_functions

error_docker_install <- function() {
  if (Sys.which("docker") == "") {
    # ---- get os and arch
    os <- Sys.info()[["sysname"]]
    arch <- Sys.info()[["machine"]]

    # ---- docker urls based on platform
    docker_url <- list(
      "Darwin" = "https://docs.docker.com/desktop/setup/install/mac-install/",
      "Linux" = "https://docs.docker.com/engine/install/"
    )

    # ---- select the corect url for the right OS
    url <- docker_url[[os]] %||% "https://docs.docker.com/get-docker/"
    # ---- switch out Darwin or "MacOS"
    os_correct <- switch(os, "Darwin" = "macOS", os)
    # ---- error
    cli::cli_abort(
      c(
        "x" = "Docker is not installed or not in PATH",
        "i" = "Install Docker {.val {os_correct}} using the correct architecture {.val {arch}} at {.url {url}}"
      )
    )
  }
}

#' @keywords internal
#' @rdname error_functions

error_docker_start <- function() {
  # ----- run docker info
  docker_info <- is_docker_running()
  # ---- grab error
  std_error <- rawToChar(docker_info$stderr)
  # ---- grab is docker running
  running <- sub(".*\\.\\s*(.*)$", "\\1", std_error) |>
    trimws()
  # if it isn't run depending on OS start application
  if (running == "sock: connect: no such file or directory") {
    cli::cli_abort(
      c(
        "x" = "Docker is not running",
        "i" = "Please start the Docker desktop application if you are on macOS."
      )
    )
  }
}

#' @keywords internal
#' @rdname error_functions

error_file_location <- function(vdata_file, error) {
  cli::cli_abort(
    c(
      "x" = "Call to VDAT failed with error:",
      " " = "{cli::col_red(error)}",
      "i" = "Is the location of {vdata_file} correct?"
    )
  )
}


#' @param error Character. Error from exec_internal(), passed through `rawToChar`
#'
#' @keywords internal
#' @name error_functions

error_generic_call <- function(what, error) {
  cli::cli_abort(
    c(
      "x" = "Call to VDAT failed with error:",
      " " = "{cli::col_red(error)}",
      "i" = "Is {what} a valid command?"
    )
  )
}

#' @param path a `character` string that is a file/folder path.
#' @keywords internal
#' @rdname error_functions

error_path <- function(path) {
  # if not supplied error
  if (missing(path) || is.null(path)) {
    cli::cli_abort("Argument {.var path} is missing or NULL.")
  }
  # if not character or length 1 error
  if (!is.character(path) || length(path) != 1) {
    cli::cli_abort("`path` needs to be a character and has a length greater 1")
  }
  # if path doesn't exist that path exists
  if (!dir.exists(path)) {
    cli::cli_abort("Directory {.val {path}} does not exist.")
  }

  files <- c("vdat.sh")

  file_paths <- file.path(path, files)
  missing_files <- files[lengths(lapply(file_paths, Sys.glob)) == 0]

  if (length(missing_files)) {
    cli::cli_abort(c(
      "Missing file(s) in path {.path {path}}:",
      paste0("path ", missing_files, collapse = ", ")
    ))
  }
}
#' @param pkg a `character` string that is a package name.
#' @param site a `character` string that the website to the package
#' @keywords internal
#' @rdname error_functions

error_package <- function(pkg, site) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    cli::cli_abort(
      "The {.href [{.pkg {pkg}} package]({site})}
      must be installed to use this function.",
      wrap = TRUE
    )
  }
}

#' @keywords internal
#' @rdname error_functions

error_too_many_files <- function(output_format) {
  cli::cli_abort(
    c(
      "x" = "Only one file is allowed at a time.",
      "i" = "Consider using lapply(vdata_files, {paste0('vdat_to_', output_format)})."
    )
  )
}

#' @keywords internal
#' @rdname error_functions

error_vdat_cmd <- function(x) {
  cmds <- c(
    "-h",
    "--help",
    "--help-all",
    "-v",
    "--version",
    "--app-id",
    "convert",
    "inspect",
    "template"
  )

  if (!is.character(x) || !x %in% cmds) {
    cli::cli_abort(
      "`{x}` is not a valid cmd, use one of the following: {.val {cmds}}."
    )
  }
}

#' @keywords internal
#' @rdname error_functions

error_vdat_sub_cmd <- function(x) {
  sub_cmds <- c(
    "--format",
    "--output",
    "--timec",
    " --detection-filter",
    "--offset-hours",
    " --segment-hours",
    "--progress"
  )

  if (!is.character(x) || !x %in% sub_cmds) {
    cli::cli_abort(
      "`{x}` must be a charcter and one of the following {.val {sub_cmds}}."
    )
  }
}

#' Find Wine installation on non-Windows systems
#'
#' @keywords internal
find_wine <- function() {
  # Wine locations in order of preference
  wine_locations <- c(
    "/usr/bin/wine",
    "/usr/local/bin/wine",
    # Mac (homebrew)
    "/opt/homebrew/bin/wine"
  )

  wine_exists <- file.exists(wine_locations)

  # Error if Wine can't be found automatically
  if (!any(wine_exists)) {
    cli::cli_abort(
      c(
        "x" = "Not on Windows and unable to find a Wine installation.
            Please provide an explicit location of the Wine executable to
            `vdat_here(wine = ...)`."
      )
    )
  }

  # Select the "preferred" (lowest index) Wine
  Sys.setenv(RVDAT_WINE_EXE = wine_locations[min(which(wine_exists))])
}


#' Methods
#'
#' Methods for VDAT responses
#' @param x an object
#' @param image_size a vector containing the size of the image
#'
#' @keywords internal
#' @name sys_outputs
#' @export
print.vdat_docker <- function(x, image_size = NULL, ...) {
  dots <- list(...)
  args <- dots$args

  # ---- get sh run output
  stderr_text <- rawToChar(x$stderr)

  stdout_text <- rawToChar(x$stdout)

  # Print stderr first, in red
  if (nchar(stderr_text) > 0) {
    if (!is.null(image_size)) {
      cli::cli_h1("Downloading Docker Image")
      cat(cli::col_red(stderr_text), "\n")
      cli::cli_alert_success(paste(
        "Docker image download size:",
        image_size$download_size,
        "Mb"
      ))
      cli::cli_alert_success(paste(
        "Docker image unpacked size:",
        image_size$unpacked_size,
        "Mb"
      ))
    } else {
      cli::cli_h1("{.file vdat.exe} has errored see below")
      cat(cli::col_red(stderr_text), "\n")
    }
  }

  # Print stdout second, in green
  if (nchar(stdout_text) > 0) {
    cat(cli::col_green(stdout_text), "\n")
  }

  # Optional: final separator
  cli::cli_rule(left = "End of Output")
}


#' @keywords internal
#' @name sys_outputs
#' @export

print.vdat_resp <- function(x, ...) {
  rawToChar(x$stdout) |>
    cat()

  invisible(x)
}
#' Interact with Docker functions
#'
#' @param image_name docker image name
#' @param type is either `"download_size"` or `"unpacked_size"`.
#'
#' @keywords internal
#' @name interact_docker

get_image_size <- function(image_name, type) {
  error_args(type, valid_args = c("download_size", "unpacked_size"))

  if (type %in% "download_size") {
    image_size <- sys::exec_internal(
      "docker",
      c(
        "image",
        "inspect",
        image_name,
        "--format",
        "{{.Size}}"
      )
    )
  }

  if (type %in% "unpacked_size") {
    image_size <- sys::exec_internal(
      "docker",
      c(
        "images",
        image_name,
        "--format",
        "{{.Size}}"
      )
    )
  }
  return(image_size)
}

#' @keywords internal
#' @name interact_docker
image_name <- function(image_name = NULL) {
  if (is.null(image_name)) {
    image_name <- "ghcr.io/trackyverse/vdat:latest"
  }
  return(image_name)
}

#' @keywords internal
#' @name interact_docker

image_size <- function(image_name = NULL) {
  image_name <- image_name()

  download_size <- get_image_size(
    image_name = image_name,
    type = "download_size"
  )

  unpacked_size <- get_image_size(
    image_name = image_name,
    type = "unpacked_size"
  )

  image_size <- list(
    download_size = rawToChar(download_size$stdout),
    unpacked_size = rawToChar(unpacked_size$stdout)
  )

  image_size <- lapply(image_size, function(x) {
    x <- as.numeric(gsub("[^0-9.]", "", x))
    round(x, 2)
  })
  image_size$download_size <- round(image_size$download_size / (1024^2), 2)
  return(image_size)
}

#' @keywords internal
#' @name interact_docker
is_docker_running <- function() {
  docker_info <- sys::exec_internal("docker", "info", error = FALSE)
  return(docker_info)
}

#' @name interact_docker

start_docker <- function() {
  # ----- run docker info
  docker_info <- is_docker_running()
  # ---- grab error
  std_error <- rawToChar(docker_info$stderr)
  # ---- grab is docker running
  running <- sub(".*\\.\\s*(.*)$", "\\1", std_error) |>
    trimws()
  # if it isn't run depending on OS start application
  if (
    running %in%
      c(
        "Is the docker daemon running?",
        "sock: connect: no such file or directory"
      )
  ) {
    os <- Sys.info()[["sysname"]]

    if (os == "Darwin") {
      sys::exec_internal("open", c("-a", "docker"))
    }
    if (os == "Linux") {
      sys::exec_internal(
        "systemctl",
        c(
          "--user",
          "start",
          "docker-desktop"
        )
      )
    }
    cli::cli_alert_info("Starting Docker desktop application.")
  } else {
    cli::cli_alert_info("Docker desktop application is running.")
  }
}
#' @name interact_docker
quit_docker <- function() {
  cli::cli_alert_info("Quitting Docker desktop application.")
  sys::exec_internal("docker", c("desktop", "stop"))
  cli::cli_alert("Docker desktop application has been closed.")
}
#' Clean up after extracting
#'
#' Remove docker image or `vdat.exe`
#'
#' @export
#' @rdname clean_up

rm_docker_image <- function() {
  error_docker_start()
  tryCatch(
    {
      x <- sys::exec_internal("docker", c("rmi", image_name()))
      print.vdat_resp(x)
    },
    error = function(e) {
      cli::cli_alert_info("Docker image has already been removed.")
    }
  )
}
#' Remove `vdat.exe`
#' @export
#' @name clean_up

rm_vdat <- function() {
  vdat_path <- file.path(Sys.getenv("HOME"), "vdat/vdat.exe") |>
    normalizePath()
  file.remove(vdat_path)
}

#' Remove `Install-Fathom-Connect-*.msi`
#' @export
#' @name clean_up
rm_fathom_connect <- function() {
  path <- fathom_path()
  if (!dir.exists(path)) {
    cli::cli_alert_info("No Fathom Connect download to remove.")
    return(invisible(FALSE))
  }

  unlink(path, recursive = TRUE)
  options(rvdat.fathom_dir = NULL)

  cli::cli_alert_success("Removed Fathom Connect download.")
  invisible(TRUE)
}


#' File path functions
#' @keywords internal
#' @name path
fathom_path <- function() {
  path <- fathom_dir()
  if (is.null(path) || !dir.exists(path)) {
    cli::cli_abort(
      "No Fathom Connect download found. Run {.code download_fathom(extract_vdat = FALSE, docker = TRUE)} to download."
    )
  }
  return(path)
}

#' @keywords internal
#' @name path
fathom_dir <- function() {
  dir <- getOption(
    "rvdat.fathom_dir",
    default = tools::R_user_dir("rvdat", "cache")
  )
  return(dir)
}

#' @param path a string contianing a path
#' @keywords internal
#' @name path
vdat_exists <- function(path) {
  vdat_exists <- file.exists(file.path(path, "vdat.exe"))
  return(vdat_exists)
}
#' @keywords internal
#' @name path
vdat_sh_path <- function() {
  vdat_sh_path <- system.file("vdat.sh", package = "rvdat")
  return(vdat_sh_path)
}
#' @keywords internal
#' @name path
vdat_path <- function() {
  vdat_location <- file.path(Sys.getenv("HOME"), "vdat") |>
    normalizePath()
  return(vdat_location)
}
