## settings.R -- paths to the inputs, inside and outside the repo
##
## The repo runs on its own. Every input the pipeline reads is a committed copy
## in inputs/ (see inputs/MANIFEST.md for what each file is and where it comes
## from, and inputs/inputs_log.csv for the version of each copy), so a fresh
## clone reproduces the results with no other repos, no data folder and no
## internet.
##
## Three things are optional, and only matter to a maintainer:
##
##   SEASCOPE_DATA                 the sea-scope-data folder that holds the
##                                 MWRA zooplankton workbooks (not redistributed).
##                                 With it, step 03 rebuilds the MWRA index from
##                                 the workbooks; without it, step 03 refits the
##                                 F22 index from the committed sampling events.
##   SEASCOPE_DATA_PRODUCTS_REPO   the gom-plankton-data-products repo
##   SEASCOPE_PARTICLE_TRACKING_REPO  the gom-particle-tracking repo
##                                 Both are read only by R/00_refresh_inputs.R,
##                                 which updates the copies in inputs/. Default:
##                                 sibling folders of this repo.
##
## Set them in ~/.Renviron, e.g.
##   SEASCOPE_DATA="~/NERACOOS Dropbox/<name>/sea-scope-data"


## ---------------------------------------------------------------------------
## NEFSC bottom trawl survey, station (SVSTA) and catch (SVCAT) tables, in the
## repo (R/01_load_svsta.R, R/02_load_svcat.R). Public: NOAA InPort items 22560
## (fall) and 22561 (spring); see inputs/MANIFEST.md.
## ---------------------------------------------------------------------------
SVSTA_FALL_XLSX   <- file.path("inputs", "nefsc_survey", "Fall_22560_UNION_FSCS_SVSTA.xlsx")
SVSTA_SPRING_XLSX <- file.path("inputs", "nefsc_survey", "Spring_22561_UNION_FSCS_SVSTA.xlsx")
SVCAT_FALL_XLSX   <- file.path("inputs", "nefsc_survey", "Original_Fall_22560_UNION_FSCS_SVCAT.xlsx")
SVCAT_SPRING_XLSX <- file.path("inputs", "nefsc_survey", "Original_Spring_22561_UNION_FSCS_SVCAT.xlsx")


## ---------------------------------------------------------------------------
## MWRA zooplankton workbooks, F22 and F29 (R/03_mwra/01_ingest_mwra.R).
## Optional: outside the repo, never committed.
## ---------------------------------------------------------------------------
## DATA_DIR is "" when SEASCOPE_DATA is not set. MWRA_AVAILABLE is TRUE only
## when both workbooks are actually there; run_mwra.R uses it to choose between
## rebuilding from the workbooks and refitting from the committed events.
DATA_DIR <- Sys.getenv("SEASCOPE_DATA")

##   counts by taxon and stage; zeros not included
MWRA_XLSX          <- file.path(DATA_DIR, "sand_lance", "mwra", "zpkton_profile_chl_F22_F29_20251229.xlsx")
##   one row per net sample, with tow depth: the sample list for zero fill
MWRA_CFIN_CTD_XLSX <- file.path(DATA_DIR, "sand_lance", "mwra", "cfin_ctd_20251229.xlsx")

MWRA_AVAILABLE <- DATA_DIR != "" && file.exists(MWRA_XLSX) && file.exists(MWRA_CFIN_CTD_XLSX)


## ---------------------------------------------------------------------------
## Source repos for the copies in inputs/ (R/00_refresh_inputs.R only)
## ---------------------------------------------------------------------------
DATA_PRODUCTS_REPO <- Sys.getenv("SEASCOPE_DATA_PRODUCTS_REPO",
                                 unset = file.path(dirname(getwd()), "gom-plankton-data-products"))
PARTICLE_TRACKING_REPO <- Sys.getenv("SEASCOPE_PARTICLE_TRACKING_REPO",
                                     unset = file.path(dirname(getwd()), "gom-particle-tracking"))
