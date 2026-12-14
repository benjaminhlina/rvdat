test_that("example CI skipper works on CI.", {
  skip_if_not(
    testthat:::on_ci(),
    "Not on CI"
  )

  # should return F if on CI, T if local/RUniverse
  expect_false(
    skip_example_on_ci()
  )
})

test_that("example CI skipper works when not on CI.", {
  skip_on_ci()

  # should return F if on CI, T if local/RUniverse
  expect_true(
    skip_example_on_ci()
  )
})


test_that("example RUniverse skipper works on RUniverse.", {
  skip_if(
    is.na(Sys.getenv("MY_UNIVERSE", unset = NA)),
    "Not on RUniverse"
  )

  # should return F if on RU, T if local/CI
  expect_false(
    skip_example_on_runiverse()
  )
})

test_that("example RUniverse skipper works when not on RUniverse.", {
  skip_on_cran()

  # should return F if on RU, T if local/CI
  expect_true(
    skip_example_on_runiverse()
  )
})


test_that("errors error", {
  expect_error(
    error_generic_call("abc", "error message"),
    "Call to VDAT failed.*error message"
  )

  expect_error(
    error_generic_call("abc", "error message"),
    "Is abc a valid command\\?"
  )


  expect_error(
    error_too_many_files("csv"),
    "Only one file is allowed at a time\\."
  )
  expect_error(
    error_too_many_files("csv"),
    "Consider using lapply\\(vdata_files, vdat_to_csv\\)\\."
  )
  expect_error(
    error_too_many_files("json"),
    "Only one file is allowed at a time\\."
  )
  expect_error(
    error_too_many_files("json"),
    "Consider using lapply\\(vdata_files, vdat_to_json\\)\\."
  )


  expect_error(
    error_file_location(
      vdata_file = "some_bad_vdat_file",
      error = "some_shell_error"
    ),
    "Call to VDAT failed with error"
  )

  expect_error(
    error_file_location(
      vdata_file = "some_bad_vdat_file",
      error = "some_shell_error"
    ),
    "some_shell_error"
  )

  expect_error(
    error_file_location(
      vdata_file = "some_bad_vdat_file",
      error = "some_shell_error"
    ),
    "Is the location of some_bad_vdat_file correct\\?"
  )
})

# ----- start test for error_docker_running() ----- 
test_that("error_docker_running() errors", {
  expect_error(
   error_docker_start(),
   "Docker is not running", 
   fixed = TRUE
  )
}
)
# ----- end test for error_docker_start() ----- 
# ----- start test for alert_mode() ----- 
test_that("alert_mode() when set to docker returns proper information", {
  start_docker()
  expect_message(
    alert_mode("docker"), 
    "Using Docker mode: EXPERIMENTAL!",
    fixed = TRUE
  )
  quit_docker()
}
)
test_that("alert_mode() when set to wine", {
  find_wine()
  expect_message(
    alert_mode(mode = "wine"), 
    fixed = TRUE, 
    "Using Wine mode: EXPERIMENTAL!")
  }
)
# ----- end test for alert_mode() ----- 
# ------ start test for error_path()----- 
test_that("error_path() errors when path not supplied", {
  expect_error(
    error_path(),
    "is missing or NULL.",
    fixed = TRUE
  )
}
)
test_that("error_path() errors when non-character and more than 1 supplied", {
  expect_error(
    error_path(c("x", "y")), 
    fixed = TRUE, 
    "`path` needs to be a character and has a length greater 1"
  )
}
)
test_that("error_path() errors when path doesn't exisits", {
  expect_error(
    error_path("var/check"), 
    fixed = TRUE, 
    "does not exist."
  )
}
)
test_that("error_path() errors when missing a file", {
  path <- find.package("rvdat") |>
    normalizePath()
  expect_error(
    error_path(path), 
    fixed = TRUE, 
    "Missing file(s) in path"
  )
}
)
# ------ end test for error_path()----- 