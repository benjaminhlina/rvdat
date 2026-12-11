
test_that("vdat_docker() errors when docker is not running", {

  expect_error(vdat_docker(), 
    "Docker is not running",
    fixed = TRUE)
})

test_that("vdat_docker() errors when docker is not installed", {
  # empty PATH so Sys.which("docker") returns ""
  withr::local_envvar(PATH = "")

  expect_error(vdat_docker(),
    "Docker is not installed or not in PATH",
    fixed = TRUE)
})
