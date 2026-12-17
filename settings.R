## settings.R -- where the MWRA workbooks live (outside the repo)
##
## The repo holds the code, the NEFSC survey tables and the inputs copied from
## the other sea-scope repos (inputs/, see inputs/MANIFEST.md), the prepared
## data, tables and figures the pipeline writes, and the documentation (docs/).
## The MWRA zooplankton workbooks are not public and are never committed: they
## live in a data folder outside the repo, and R/03_mwra/01_ingest_mwra.R reads
## them from there.
##
## To point at the data folder, set SEASCOPE_DATA in ~/.Renviron, e.g.
##   SEASCOPE_DATA="C:/Users/camer/NERACOOS Dropbox/Cameron Thompson/sea-scope-data"
## On Windows the line below falls back to that folder; on any other system
## SEASCOPE_DATA must be set.
##
## Data folder layout (subfolder used by this repo):
##   sand_lance/mwra/   MWRA zooplankton workbook and the cfin_ctd sample list
##                      with tow depths (not public)

if (.Platform$OS.type == "windows") {
  DATA_DIR <- Sys.getenv("SEASCOPE_DATA",
                         unset = "C:/Users/camer/NERACOOS Dropbox/Cameron Thompson/sea-scope-data")
} else {
  DATA_DIR <- Sys.getenv("SEASCOPE_DATA")
  if (DATA_DIR == "") stop("Set SEASCOPE_DATA in ~/.Renviron to the sea-scope-data folder (see settings.R).")
}

SAND_LANCE_DIR <- file.path(DATA_DIR, "sand_lance")

## NEFSC bottom trawl survey, station (SVSTA) and catch (SVCAT) tables, in the
## repo (R/01_load_svsta.R, R/02_load_svcat.R). Public: NOAA InPort items 22560
## (fall) and 22561 (spring); see inputs/MANIFEST.md.
SVSTA_FALL_XLSX   <- file.path("inputs", "nefsc_survey", "Fall_22560_UNION_FSCS_SVSTA.xlsx")
SVSTA_SPRING_XLSX <- file.path("inputs", "nefsc_survey", "Spring_22561_UNION_FSCS_SVSTA.xlsx")
SVCAT_FALL_XLSX   <- file.path("inputs", "nefsc_survey", "Original_Fall_22560_UNION_FSCS_SVCAT.xlsx")
SVCAT_SPRING_XLSX <- file.path("inputs", "nefsc_survey", "Original_Spring_22561_UNION_FSCS_SVCAT.xlsx")

## MWRA zooplankton, F22 and F29 (R/03_mwra/01_ingest_mwra.R)
##   counts by taxon and stage; zeros not included
MWRA_XLSX          <- file.path(SAND_LANCE_DIR, "mwra", "zpkton_profile_chl_F22_F29_20251229.xlsx")
##   one row per net sample, with tow depth: the sample list for zero fill
MWRA_CFIN_CTD_XLSX <- file.path(SAND_LANCE_DIR, "mwra", "cfin_ctd_20251229.xlsx")

## The gom-plankton-data-products repo, for inputs pulled straight from it
## (R/04_cpr/01_ingest_cpr.R copies the EcoMon strata polygons from geography/).
## Default: a sibling folder of this repo. Set SEASCOPE_DATA_PRODUCTS_REPO in
## ~/.Renviron if it lives elsewhere.
DATA_PRODUCTS_REPO <- Sys.getenv("SEASCOPE_DATA_PRODUCTS_REPO",
                                 unset = file.path(dirname(getwd()), "gom-plankton-data-products"))
