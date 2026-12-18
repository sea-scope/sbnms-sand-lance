## run_cpr.R  -- Gulf of Maine CPR C. finmarchicus CV-CVI index, strata 35 + 36
##
## Open sbnms-sand-lance.Rproj and source this file from the repo root.
##
## Steps (each also runs on its own):
##   1  R/04_cpr/01_ingest_cpr.R     checks the committed inputs: the ERDDAP sample
##                                list and C. fin rows (inputs/cpr/) and the
##                                EcoMon strata (inputs/data_products/)
##   2  R/04_cpr/02_prepare_cpr.R    one row per sample: CV-CVI, area, day / night,
##                                biological year, `use` flag
##   3  R/04_cpr/03_fit_cpr_index.R  GAM (year factor + cyclic season + day/night,
##                                Tweedie), annual index at day 105, night
##   4  R/04_cpr/04_plot_cpr.R       sample map, seasonal curve, annual index
## Shared settings: R/04_cpr/cpr_config.R
##
## Runs from the committed copies: no internet, no other repo. To update the
## CPR data from ERDDAP, run R/00_refresh_inputs.R first.
##
## Step 04 of run_sandlance.R. R/05_build_predictors.R reads
## data/environmental/cpr/prepared/CPR_WGoM_index_annual.csv (cfin_gam_night_log)
## as the indicator cpr_cfin_WGoM, lagged 3 and 4 years (hypothesis A).

rm(list = ls())

source("R/04_cpr/01_ingest_cpr.R")
source("R/04_cpr/02_prepare_cpr.R")
source("R/04_cpr/03_fit_cpr_index.R")
source("R/04_cpr/04_plot_cpr.R")
