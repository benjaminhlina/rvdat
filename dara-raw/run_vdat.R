# Bring in pkg
library(rvdat)

# remove docker image
rm_docker_image()
# rm vdat
rm_vdat()
# vdat_sh_bh <-"/Users/benhlina/Library/CloudStorage/Dropbox/GitHub/vdat-docker/vdat_bh.sh"
#
# file.copy(vdat_sh_bh, "/Users/benhlina/Library/CloudStorage/Dropbox/GitHub/rvdat/inst", overwrite = TRUE)

# ---- get dirctory of pkgs

path <- find.package("rvdat") |>
  normalizePath()

fi_path <- "/Users/benhlina/Library/CloudStorage/Dropbox/GitHub/vdat-docker/Fathom_Installer.msi"
file.copy(from = fi_path, path)



vdat_docker()
vdat_docker(what = c("inspect", testfiles[1]))

tes <- sys::exec_internal(
  cmd = sh_path,
  args = c("inspect", testfiles[1]),
  error = FALSE

)

sys::as_text(tes$stdout)
