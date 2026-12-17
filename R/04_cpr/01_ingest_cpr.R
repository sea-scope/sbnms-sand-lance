## 01_ingest_cpr.R  (CPR step 1 of 4; step 04 of run_sandlance.R)
##
## Brings every input the CPR index needs into data/environmental/cpr/raw/, so
## the later steps never reach outside the repo. Run through R/04_cpr/run_cpr.R,
## or on its own from the repo root.
##
## THREE INPUTS
##
##   1. The CPR sample list (ERDDAP, NERACOOS, dataset gom_cpr_zooplankton_full,
##      published by GMRI). One row per CPR sample inside the download box:
##      time, cruise, transect, position. Every sample on ERDDAP carries rows
##      for every C. finmarchicus stage, zeros included (checked when built:
##      1,029 samples in the box, all with C. fin rows). The sample list is kept
##      anyway, so step 2 can check that and stop if a later release differs.
##
##   2. The C. finmarchicus rows for the same box, every stage, abundance per
##      100 m3. Step 2 keeps the CV-CVI aggregate stage code.
##
##   3. The EcoMon strata polygons, copied from the gom-plankton-data-products
##      repo (geography/EMstrata_v4_coords.csv; DATA_PRODUCTS_REPO in
##      settings.R). The sanctuary polygon is already in
##      inputs/data_products/SBNMS.csv (as for 01_load_svsta.R).
##
## The two ERDDAP files are downloaded fresh on every run, so a rerun picks up
## any update to the server. Each is saved exactly as the server sent it (a
## name row, then a units row), and its URL, download time and row count go in
## cpr_download_log.csv.
##
## Writes data/environmental/cpr/raw/:
##   cpr_samples_box.csv, cpr_cfin_box.csv, EMstrata_v4_coords.csv,
##   cpr_download_log.csv

source("settings.R")           # DATA_PRODUCTS_REPO
source("R/04_cpr/cpr_config.R")   # CPR_RAW_DIR, ERDDAP_*, DOWNLOAD_*, CFIN_TAXON
library(dplyr)

if (!dir.exists(CPR_RAW_DIR)) dir.create(CPR_RAW_DIR, recursive = TRUE)
cat("\n===== CPR ingest =====\n")


## ---------------------------------------------------------------------------
## 1. The two ERDDAP queries
## ---------------------------------------------------------------------------
## ERDDAP tabledap syntax: the columns wanted, then "&" constraints. The box
## constraint is the same in both queries. distinct() makes the sample list one
## row per sample (the full table has one row per sample x taxon x stage).
## URLencode() turns the quotes, spaces and "<" ">" into %-codes; it leaves
## "&", "=", "(", ")" and "," alone, which ERDDAP needs as they are.

box_constraint <- paste0("&longitude>=", DOWNLOAD_LON[1], "&longitude<=", DOWNLOAD_LON[2],
                         "&latitude>=",  DOWNLOAD_LAT[1], "&latitude<=",  DOWNLOAD_LAT[2])

samples_query <- paste0("time,cruise,transect_number,latitude,longitude",
                        box_constraint, "&distinct()")
cfin_query    <- paste0("time,cruise,transect_number,latitude,longitude,taxon_stage,abundance",
                        "&taxon=\"", CFIN_TAXON, "\"", box_constraint)

samples_url <- URLencode(paste0(ERDDAP_BASE, ERDDAP_DATASET, ".csv?", samples_query))
cfin_url    <- URLencode(paste0(ERDDAP_BASE, ERDDAP_DATASET, ".csv?", cfin_query))
cat("sample list query:\n ", samples_url, "\n")
cat("C. fin query:\n ", cfin_url, "\n")


## ---------------------------------------------------------------------------
## 2. Download
## ---------------------------------------------------------------------------
## mode = "wb" writes the bytes unchanged on Windows too. A long timeout,
## because ERDDAP builds the distinct() list on the server before it replies.

options(timeout = max(600, getOption("timeout")))

samples_path <- file.path(CPR_RAW_DIR, "cpr_samples_box.csv")
cfin_path    <- file.path(CPR_RAW_DIR, "cpr_cfin_box.csv")

samples_time <- Sys.time()
download.file(samples_url, samples_path, mode = "wb", quiet = TRUE)
cfin_time <- Sys.time()
download.file(cfin_url, cfin_path, mode = "wb", quiet = TRUE)


## ---------------------------------------------------------------------------
## 3. Read back and look at what came
## ---------------------------------------------------------------------------
## An ERDDAP .csv has the column names in row 1 and the units in row 2, so the
## data start on row 3. A server error comes back as a short text page instead,
## which would show here as missing columns.

samples_names <- names(read.csv(samples_path, nrows = 0))
samples_raw   <- read.csv(samples_path, skip = 2, header = FALSE,
                          col.names = samples_names, stringsAsFactors = FALSE)
stopifnot("sample list did not download as expected (check the URL above in a browser)" =
            all(c("time", "latitude", "longitude") %in% names(samples_raw)))

cfin_names <- names(read.csv(cfin_path, nrows = 0))
cfin_raw   <- read.csv(cfin_path, skip = 2, header = FALSE,
                       col.names = cfin_names, stringsAsFactors = FALSE)
stopifnot("C. fin rows did not download as expected (check the URL above in a browser)" =
            all(c("time", "taxon_stage", "abundance") %in% names(cfin_raw)))

cat("\nsample list:", nrow(samples_raw), "samples |",
    substr(min(samples_raw$time), 1, 10), "to", substr(max(samples_raw$time), 1, 10), "\n")
cat("C. fin rows:", nrow(cfin_raw), "| stage codes:\n")
print(table(cfin_raw$taxon_stage, useNA = "ifany"))


## ---------------------------------------------------------------------------
## 4. EcoMon strata polygons from the data-products repo
## ---------------------------------------------------------------------------
## Copied, not linked, so the run records which polygons it used. The file
## has one row per ring vertex: stratum_id, lon, lat.

strata_source <- file.path(DATA_PRODUCTS_REPO, "geography", "EMstrata_v4_coords.csv")
if (!file.exists(strata_source)) {
  stop("EcoMon strata file not found at ", strata_source,
       " -- set SEASCOPE_DATA_PRODUCTS_REPO in ~/.Renviron (see settings.R).")
}
strata_path <- file.path(CPR_RAW_DIR, "EMstrata_v4_coords.csv")
file.copy(strata_source, strata_path, overwrite = TRUE)

strata_coords <- read.csv(strata_path)
cat("\nEcoMon strata copied from", strata_source, "\n")
cat("  strata:", n_distinct(strata_coords$stratum_id),
    "| vertices in strata", paste(CPR_STRATA, collapse = " and "), ":",
    paste(table(strata_coords$stratum_id)[as.character(CPR_STRATA)], collapse = " and "), "\n")


## ---------------------------------------------------------------------------
## 5. Download log
## ---------------------------------------------------------------------------

download_log <- data.frame(
  file       = c("cpr_samples_box.csv", "cpr_cfin_box.csv", "EMstrata_v4_coords.csv"),
  source     = c(samples_url, cfin_url, strata_source),
  fetched_at = format(c(samples_time, cfin_time, Sys.time()), "%Y-%m-%d %H:%M:%S %Z"),
  n_rows     = c(nrow(samples_raw), nrow(cfin_raw), nrow(strata_coords))
)
write.csv(download_log, file.path(CPR_RAW_DIR, "cpr_download_log.csv"), row.names = FALSE)
cat("\n-> wrote", CPR_RAW_DIR, ": cpr_samples_box.csv, cpr_cfin_box.csv,",
    "EMstrata_v4_coords.csv, cpr_download_log.csv\n")
