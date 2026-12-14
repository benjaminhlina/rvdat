#!/usr/bin/env bash
set -euo pipefail

##### Set up necessary directories and variables #####
# Set the directory where vdat.exe is/will be stored. Default is $HOME/vdat.
VDAT_DIR="${VDAT_DIR:-$HOME/vdat}"
mkdir -p "$VDAT_DIR"

# vdat-docker image name. Default is untagged name from the registry
VDAT_DOCKER="${VDAT_DOCKER:-ghcr.io/trackyverse/vdat}"

# we need to ID host arch to get the correct build
HOST_ARCH=$(uname -m)
# Default docker platform option empty
DOCKER_PLATFORM=""

# If host is arm64 (Macs: M1, etc.), force amd64 since vdat is x86-64
if [ "$HOST_ARCH" = "aarch64" ] || [ "$HOST_ARCH" = "arm64" ]; then
  DOCKER_PLATFORM="--platform linux/amd64"
fi
#####

echo "Extracting $1"

  # Get the full .msi path
MSI_PATH="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"

  # Pull out vdat.exe from the Fathom Connect installer
  ## --rm -> remove container after run
  ## -v _> mount the .msi file to /tmp/fathom_connect.msi in container
  ## -v -> mount the ~/vdat directory to /VDAT in container
  ## $VDAT_DOCKER -c -> run the following commands in a shell
  ##    within the container
  ## msiextract fathom_connect.msi > /dev/null -> extract the .msi file and 
  ##    suppress output
  ## mv Innovasea/Fathom\ Connect/vdat.exe /VDAT/vdat.exe -> move the extracted
  ##    vdat.exe file to the mounted ~/vdat directory

docker run --rm $DOCKER_PLATFORM \
    -v $MSI_PATH:/tmp/fathom_connect.msi \
    -v $VDAT_DIR:/VDAT \
    -w /tmp \
    "$VDAT_DOCKER" sh -c \
      "msiextract /tmp/fathom_connect.msi > /dev/null && \
      mv Innovasea/Fathom\ Connect/vdat.exe /VDAT/vdat.exe"

  echo "vdat.exe extracted to $VDAT_DIR/vdat.exe"
