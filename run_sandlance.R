## run_sandlance.R
##
## Runs the sand lance pipeline for Stellwagen Bank, start to finish. Open
## sbnms-sand-lance.Rproj first so paths resolve from the repo root, and set
## SEASCOPE_DATA in ~/.Renviron (settings.R): the MWRA workbooks live outside
## the repo.
##
## Each step reads the files written by the steps before it, so any step can
## also be opened and run on its own. Steps 03 and 04 are small pipelines of
## their own (ingest, prepare, fit, plot), each with a run script and a config
## file in its folder.
##
## Step 04, part 1, downloads the CPR samples from the NERACOOS ERDDAP server
## on every run, so it needs internet access and the data-products repo next to
## this one (or SEASCOPE_DATA_PRODUCTS_REPO set; settings.R).
##
## Step 07 (layer A) fits about 2,000 small models; step 08 (layer B) about
## 770 plus its drop-one-year refits: a few minutes each.

rm(list = ls())   # a stale `sta` or `tows` would otherwise be reused by 02

source("R/01_load_svsta.R")            # NEFSC station tables -> tow list with depth, sanctuary and bank flags
source("R/02_load_svcat.R")            # catch joined to the tows -> the response, real zeros
source("R/03_mwra/run_mwra.R")         # MWRA F22 (and F29) large-copepod index
source("R/04_cpr/run_cpr.R")           # CPR C. finmarchicus CV-CVI index, strata 35 + 36
source("R/05_build_predictors.R")      # every indicator as one value per year, and after its lag
source("R/06_data_availability.R")     # what each indicator, hypothesis and pair reaches on the bank tows
source("R/07_indicator_screen.R")      # layer A: each indicator alone, lag 3 and lag 4, three rules
source("R/08_hypothesis_test.R")       # layer B: every combination over P1 (P2 its check), AICc, lag 3 and lag 4
source("R/09_figures.R")               # figures of the response: the bank map, spring bank catches

cat("\nPipeline complete.\n")
