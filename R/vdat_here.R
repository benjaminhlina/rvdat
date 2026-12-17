#' Write the location of `vdat.exe` to the environmental variables.
#' @export
#' @examplesIf all(skip_example_on_ci(), skip_example_on_runiverse())
#'
#' # Auto-find vdat:
#' vdat_here()
#'
#' # Provide an explicit location:
#' vdat_here("c:/program files/innovasea/fathom connect/vdat.exe")
vdat_here <- function() {
  if (identical(Sys.getenv("RVDAT_MODE"), "docker")) {
    return("docker")
  }
  if (!nzchar(Sys.getenv("RVDAT_EXE"))) {
    return(set_vdat(silent = TRUE))
  }
  Sys.getenv("RVDAT_EXE")
}
