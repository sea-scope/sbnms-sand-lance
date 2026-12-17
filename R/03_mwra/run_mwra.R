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

rm(list = ls())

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
