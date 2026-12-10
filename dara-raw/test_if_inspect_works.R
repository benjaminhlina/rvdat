test <- sys::exec_internal(vdat_loc,
                           c("--help"),error = FALSE
)




library(sys)
vdata_file = testfiles[1]


as_text(test$stderr)
vdat_loc <- vdat_here()

what <- c(
  "inspect",
  vdata_file
)
what

if (Sys.getenv("RVDAT_WINE_EXE") != "") {
  cli::cli_alert_info("Using Wine mode: EXPERIMENTAL!")

  Sys.setenv(WINEDEBUG = "fixme-all")
  on.exit(Sys.unsetenv("WINEDEBUG"))

  # Wine (often) internally mounts things as "Z:/", fix paths accordingly
  what <- sapply(
    what,
    function(x) {
      if (
        # if ends with vrl or vdat
        grepl("\\.(vrl|vdat)$", x, ignore.case = TRUE) &&
        # ...and doesn't already begin with "Z:/"
        !grepl("^Z:/", x)
      ) {
        file.path("Z:", normalizePath(x))
      } else {
        x
      }
    },
    USE.NAMES = FALSE
  )

  what
  # Move VDAT.exe from the command to an argument
  what <- c(path.expand(vdat_loc), what)
  what
  # Make /usr/bin/wine the command
  vdat_loc <- Sys.getenv("RVDAT_WINE_EXE")
}

what
shell_out <- sys::exec_internal(
  cmd = vdat_loc,
  args = what,
  error = FALSE,
)

paste(vdat_loc,
"/Users/benhlina/.wine/drive_c/Program Files/Innovasea/Fathom Connect/vdat.exe", "inspect", "Z://private/var/folders/50/y3kfnxhx2flbbnvkfmv7h2jw0000gn/T/RtmpFHxQgc/test_files/HR2-180_461396_2021-04-20_173145.vdat")


sys::as_text(shell_out$stdout)

