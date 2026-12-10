# Download Fathom Connect

Downloads the Fathom Connect installer from Innovasea

## Usage

``` r
download_fathom(
  outdir = getwd(),
  timeout = 30,
  extract_vdat = TRUE,
  wine_prefix = NULL
)
```

## Arguments

- outdir:

  output directory for the Fathom Connect installer. Defaults to the
  current working directory.

- timeout:

  how long to wait for the websites to respond in seconds. Defaults to
  30 seconds.

- extract_vdat:

  Extract `vdat.exe` from the downloaded Fathom Connect installer?
  Defaults to TRUE.

- wine_prefix:

  Currently unused. Eventually will allow installation into a custom
  Wine prefix.
