## run_sandlance.R
##
## Runs the sand lance pipeline for Stellwagen Bank, start to finish. Open
## sbnms-sand-lance.Rproj first so paths resolve from the repo root.
##
## It runs from the committed copies in inputs/ (inputs/MANIFEST.md says what
## each is and where it comes from; inputs/inputs_log.csv gives each copy's
## version), so a fresh clone needs no other repo, no data folder and no
## internet, and reproduces the committed results.
##
## Optional: with SEASCOPE_DATA set (settings.R), step 03 rebuilds the MWRA
## index from the MWRA workbooks, which are not public; without it, step 03
## refits the F22 index from the committed sampling events.
##
## Updating the inputs is a separate, deliberate step: R/00_refresh_inputs.R
## checks the source repos and ERDDAP, reports what changed, and replaces the
## copies only when asked. Then rerun this script from the top.
##
## Each step reads the files written by the steps before it, so any step can
## also be opened and run on its own. Steps 03 and 04 are small pipelines of
## their own (ingest, prepare, fit, plot), each with a run script and a config
## file in its folder.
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
