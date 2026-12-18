## 01_ingest_cpr.R  (CPR step 1 of 4; step 04 of run_sandlance.R)
##
## Checks the committed copies of the CPR inputs before the later steps use
## them. Nothing is downloaded here: the pipeline runs from the copies in the
## repo, so a rerun gives the same index and needs no internet.
## R/00_refresh_inputs.R downloads the CPR data again and replaces the copies
## when asked.
##
## THREE INPUTS
##
##   1. inputs/cpr/cpr_samples_box.csv -- the CPR sample list from the NERACOOS
##      ERDDAP server (dataset gom_cpr_zooplankton_full, published by GMRI),
##      one row per sample inside the download box: time, cruise, transect,
##      position. Every sample on ERDDAP carries rows for every
##      C. finmarchicus stage, zeros included (checked when built: 1,029
##      samples in the box, all with C. fin rows). The sample list is kept so
##      step 2 can check that and stop if a later release differs.
##
##   2. inputs/cpr/cpr_cfin_box.csv -- the C. finmarchicus rows for the same
##      box, every stage, abundance per 100 m3. Step 2 keeps the CV-CVI
##      aggregate stage code.
##
##   Both are saved exactly as the server sent them (a name row, then a units
##   row). Their query URLs and download dates are in inputs/inputs_log.csv.
##
##   3. inputs/data_products/EMstrata_v4_coords.csv -- the EcoMon strata
##      polygons, a copy of gom-plankton-data-products geography/. The
##      sanctuary polygon is inputs/data_products/SBNMS.csv (as for
##      01_load_svsta.R).
##
## Writes nothing; prints what it found.

source("R/04_cpr/cpr_config.R")   # CPR_INPUT_DIR, CPR_STRATA_FILE, CPR_STRATA
library(dplyr)

cat("\n===== CPR inputs =====\n")


## ---------------------------------------------------------------------------
## 1. Are the three files there?
## ---------------------------------------------------------------------------

samples_path <- file.path(CPR_INPUT_DIR, "cpr_samples_box.csv")
cfin_path    <- file.path(CPR_INPUT_DIR, "cpr_cfin_box.csv")
for (f in c(samples_path, cfin_path, CPR_STRATA_FILE)) {
  if (!file.exists(f)) stop("missing input: ", f, " (committed with the repo; R/00_refresh_inputs.R rebuilds it)")
}


## ---------------------------------------------------------------------------
## 2. Read back and look at what is there
## ---------------------------------------------------------------------------
## An ERDDAP .csv has the column names in row 1 and the units in row 2, so the
## data start on row 3.

samples_names <- names(read.csv(samples_path, nrows = 0))
samples_raw   <- read.csv(samples_path, skip = 2, header = FALSE,
                          col.names = samples_names, stringsAsFactors = FALSE)
stopifnot("sample list is missing expected columns" =
            all(c("time", "latitude", "longitude") %in% names(samples_raw)))

cfin_names <- names(read.csv(cfin_path, nrows = 0))
cfin_raw   <- read.csv(cfin_path, skip = 2, header = FALSE,
                       col.names = cfin_names, stringsAsFactors = FALSE)
stopifnot("C. fin rows are missing expected columns" =
            all(c("time", "taxon_stage", "abundance") %in% names(cfin_raw)))

cat("sample list:", nrow(samples_raw), "samples |",
    substr(min(samples_raw$time), 1, 10), "to", substr(max(samples_raw$time), 1, 10), "\n")
cat("C. fin rows:", nrow(cfin_raw), "| stage codes:\n")
print(table(cfin_raw$taxon_stage, useNA = "ifany"))

strata_coords <- read.csv(CPR_STRATA_FILE)
cat("\nEcoMon strata:", n_distinct(strata_coords$stratum_id), "strata |",
    "vertices in strata", paste(CPR_STRATA, collapse = " and "), ":",
    paste(table(strata_coords$stratum_id)[as.character(CPR_STRATA)], collapse = " and "), "\n")


## ---------------------------------------------------------------------------
## 3. Which version of the copies this is
## ---------------------------------------------------------------------------
## inputs/inputs_log.csv records, for every copy, its source and when it was
## taken (written by R/00_refresh_inputs.R).

inputs_log <- read.csv("inputs/inputs_log.csv", stringsAsFactors = FALSE)
cpr_rows <- inputs_log[inputs_log$file %in% c(samples_path, cfin_path, CPR_STRATA_FILE),
                       c("file", "source_version")]
cat("\ncopies used (inputs/inputs_log.csv):\n")
print(cpr_rows, row.names = FALSE)
