## run_mwra.R  -- MWRA large-copepod index, stations F22 and F29
##
## Open sbnms-sand-lance.Rproj and source this file from the repo root.
##
## Steps (each also runs on its own, building F22):
##   1  R/03_mwra/01_ingest_mwra.R    workbooks -> CSV (both stations at once)
##   2  R/03_mwra/02_prepare_mwra.R   one row per event, zero fill, shallow-tow flag
##   3  R/03_mwra/03_fit_mwra_index.R seasonal curve, event anomalies, annual index
##   4  R/03_mwra/04_plot_mwra.R      seasonal-curve and annual-index figures
## Shared settings: R/03_mwra/mwra_config.R
##
## Step 03 of run_sandlance.R. F22 is the model input: R/05_build_predictors.R reads
## data/environmental/mwra/prepared/MWRA_F22_index_annual.csv (large_cop_anom).
## F29 is built the same way for comparison and is not a model input.
##
## TWO WAYS TO RUN
##   The MWRA workbooks are not redistributed, so they are not in the repo (settings.R).
##   - Workbooks found (SEASCOPE_DATA set): the full build, steps 1-4, for both
##     stations.
##   - Workbooks not found: F22 is refitted from its committed sampling events
##     (data/environmental/mwra/prepared/MWRA_F22_events.csv, the output of
##     steps 1-2), steps 3-4 only. That reproduces the F22 seasonal curve,
##     event anomalies and annual index exactly. F29 is skipped: its tables are
##     not committed (only its figures are).

rm(list = ls())

source("settings.R")   # MWRA_AVAILABLE: are both workbooks there?

if (MWRA_AVAILABLE) {

  cat("\nMWRA workbooks found: full build, steps 1-4, F22 and F29.\n")

  ## Step 1: both stations
  source("R/03_mwra/01_ingest_mwra.R")

  ## Steps 2-4: F22
  station <- "F22"
  source("R/03_mwra/02_prepare_mwra.R")
  source("R/03_mwra/03_fit_mwra_index.R")
  source("R/03_mwra/04_plot_mwra.R")

  ## Steps 2-4: F29
  station <- "F29"
  source("R/03_mwra/02_prepare_mwra.R")
  source("R/03_mwra/03_fit_mwra_index.R")
  source("R/03_mwra/04_plot_mwra.R")

} else {

  cat("\nMWRA workbooks not found (SEASCOPE_DATA not set, or the files are not there).\n")
  cat("Refitting F22 from the committed sampling events, steps 3-4. F29 skipped.\n")

  events_file <- "data/environmental/mwra/prepared/MWRA_F22_events.csv"
  if (!file.exists(events_file)) stop("missing ", events_file, ": it is committed with the repo")

  ## Steps 3-4: F22
  station <- "F22"
  source("R/03_mwra/03_fit_mwra_index.R")
  source("R/03_mwra/04_plot_mwra.R")
}
