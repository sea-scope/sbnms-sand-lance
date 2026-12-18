## 00_refresh_inputs.R   (step 00: run by hand, NOT by run_sandlance.R)
##
## PURPOSE
## -------
## The pipeline always runs from the committed copies in inputs/, so a fresh
## clone reproduces the results with no other repo, no data folder and no
## internet, and a rerun never changes because a server or another repo did.
## This script is how those copies get updated, deliberately:
##
##   1. copies from the two sea-scope source repos, if they are present
##      (gom-plankton-data-products, gom-particle-tracking), taking the version
##      in each repo's LAST COMMIT, never uncommitted edits;
##   2. downloads from ERDDAP (the CPR samples from NERACOOS, the ETOPO
##      bathymetry from NOAA CoastWatch);
##   3. sources that cannot be fetched by script (the NEFSC survey tables, the
##      MWRA workbooks): it says how to update them, and records a copy that
##      was replaced by hand.
##
## For every input it reports one of:
##   unchanged   the source matches the committed copy
##   CHANGED     the source differs: rows before and after are printed
##   kept        the source could not be reached (repo missing, download
##               failed, file not committed in the source repo): the committed
##               copy stays, so the pipeline still runs
##
## TWO PASSES
##   APPLY <- FALSE (the default): check only. Nothing in inputs/ is touched.
##   APPLY <- TRUE: every CHANGED copy is replaced, and its row in
##   inputs/inputs_log.csv gets the new source version, md5 and date.
##   Then rerun run_sandlance.R from the top, and commit inputs/ and the log
##   with the results. A replaced copy can be put back with git
##   (git checkout -- inputs/<file>) until it is committed.
##
## NEEDS: git on the PATH (to read the source repos' last commit), and internet
## for section 2. Settings (repo locations): settings.R.

APPLY <- FALSE

source("settings.R")             # DATA_PRODUCTS_REPO, PARTICLE_TRACKING_REPO, MWRA_*
source("R/04_cpr/cpr_config.R")  # ERDDAP_*, DOWNLOAD_*, CFIN_TAXON, CPR_INPUT_DIR

options(timeout = max(600, getOption("timeout")))   # ERDDAP builds distinct() lists before replying

LOG_CSV <- "inputs/inputs_log.csv"
inputs_log <- read.csv(LOG_CSV, stringsAsFactors = FALSE)
cat("inputs log:", nrow(inputs_log), "committed input copies\n")
cat("mode:", ifelse(APPLY, "APPLY (changed copies will be replaced)", "check only (nothing replaced)"), "\n")

## One row per input checked, filled in by the sections below and printed at
## the end.
report <- data.frame(file = character(), status = character(),
                     rows_before = integer(), rows_after = integer(),
                     note = character(), stringsAsFactors = FALSE)

now_stamp <- format(Sys.time(), "%Y-%m-%d %H:%M %Z")
today     <- format(Sys.Date())


## ===========================================================================
## 1. Copies from the sea-scope source repos
## ===========================================================================
## Each row: the copy here, which repo it comes from, and its path in that
## repo. The version taken is the one in the repo's last commit (git show
## HEAD:<path>), so work in progress in a source repo never leaks in; if the
## source file has uncommitted edits, the report says so.
##
## Rows are counted as lines minus the one header line.

if (Sys.which("git") == "") stop("git is not on the PATH; section 1 needs it")

repo_copies <- data.frame(
  file = c("inputs/data_products/satellite_daily.csv",
           "inputs/data_products/DFO_biomass_summary.csv",
           "inputs/data_products/SBNMS.csv",
           "inputs/data_products/SBNMS_40m_latlon.csv",
           "inputs/data_products/EMstrata_v4_coords.csv",
           "inputs/data_products/WBTS_prepared_enriched.csv",
           "inputs/data_products/CMTS_prepared_enriched.csv",
           "inputs/data_products/sentinel_anomalies_long.csv",
           "inputs/data_products/sentinel_baselines.csv",
           "inputs/particle_tracking/Backwards_ParticleTrackingConnectivityNormalized.csv",
           "inputs/particle_tracking/Forward_ParticleTrackingConnectivityNormalized.csv"),
  repo = c(rep(DATA_PRODUCTS_REPO, 9), rep(PARTICLE_TRACKING_REPO, 2)),
  repo_name = c(rep("gom-plankton-data-products", 9), rep("gom-particle-tracking", 2)),
  path = c("satellite/summaries/satellite_daily.csv",
           "spm_biomass/summaries/DFO_biomass_summary.csv",
           "geography/SBNMS.csv",
           "geography/SBNMS_40m_latlon.csv",
           "geography/EMstrata_v4_coords.csv",
           "sentinel/data/prepared/WBTS_prepared_enriched.csv",
           "sentinel/data/prepared/CMTS_prepared_enriched.csv",
           "sentinel/summaries/anomalies_long.csv",
           "sentinel/summaries/baselines.csv",
           "outputs/connectivity/cpo/Backwards_ParticleTrackingConnectivityNormalized.csv",
           "outputs/connectivity/cpo/Forward_ParticleTrackingConnectivityNormalized.csv"),
  stringsAsFactors = FALSE
)

cat("\n===== 1. Source repos =====\n")
cat("gom-plankton-data-products:", DATA_PRODUCTS_REPO,
    ifelse(dir.exists(file.path(DATA_PRODUCTS_REPO, ".git")), "(found)", "(NOT FOUND)"), "\n")
cat("gom-particle-tracking     :", PARTICLE_TRACKING_REPO,
    ifelse(dir.exists(file.path(PARTICLE_TRACKING_REPO, ".git")), "(found)", "(NOT FOUND)"), "\n")

for (i in seq_len(nrow(repo_copies))) {
  here <- repo_copies$file[i]
  repo <- repo_copies$repo[i]
  src  <- repo_copies$path[i]
  rows_before <- length(readLines(here)) - 1L

  ## (a) No source repo: keep the committed copy.
  if (!dir.exists(file.path(repo, ".git"))) {
    report[nrow(report) + 1, ] <- list(here, "kept", rows_before, NA, paste(repo_copies$repo_name[i], "not found"))
    next
  }

  ## (b) The source file as of the repo's last commit, into a temporary file.
  tmp <- tempfile(fileext = ".csv")
  exit_code <- system2("git", c("-C", shQuote(repo), "show", shQuote(paste0("HEAD:", src))),
                       stdout = tmp, stderr = FALSE)
  if (exit_code != 0) {
    report[nrow(report) + 1, ] <- list(here, "kept", rows_before, NA, "not in the source repo's last commit")
    next
  }

  ## (c) Provenance: the last commit that changed the source file, and whether
  ##     it has uncommitted edits (which are NOT used).
  src_commit  <- system2("git", c("-C", shQuote(repo), "log", "-1", shQuote("--format=%h %cs"), "--", shQuote(src)),
                         stdout = TRUE)
  uncommitted <- system2("git", c("-C", shQuote(repo), "status", "--porcelain", "--", shQuote(src)),
                         stdout = TRUE)
  note <- paste0(repo_copies$repo_name[i], " ", src_commit,
                 ifelse(length(uncommitted) > 0, "; source has uncommitted edits (not used)", ""))

  ## (d) Compare with the committed copy.
  if (unname(tools::md5sum(tmp)) == unname(tools::md5sum(here))) {
    report[nrow(report) + 1, ] <- list(here, "unchanged", rows_before, rows_before, note)
    next
  }
  rows_after <- length(readLines(tmp)) - 1L
  report[nrow(report) + 1, ] <- list(here, "CHANGED", rows_before, rows_after, note)

  ## (e) Replace, only when applying.
  if (APPLY) {
    file.copy(tmp, here, overwrite = TRUE)
    k <- which(inputs_log$file == here)
    inputs_log$source_version[k] <- src_commit
    inputs_log$md5[k]            <- unname(tools::md5sum(here))
    inputs_log$bytes[k]          <- file.size(here)
    inputs_log$recorded_on[k]    <- today
  }
}


## ===========================================================================
## 2. Downloads from ERDDAP
## ===========================================================================
## The CPR queries are built from the settings in R/04_cpr/cpr_config.R (the
## dataset, the download box and the taxon), so they stay in step with the CPR
## step. ERDDAP tabledap syntax: the columns wanted, then "&" constraints.
## distinct() makes the sample list one row per sample. URLencode() turns
## quotes, spaces and "<" ">" into %-codes and leaves "&", "=", "(", ")" and
## "," alone, which ERDDAP needs as they are.
##
## Every ERDDAP .csv has a name row and a units row, so rows are lines minus 2.
## A server error comes back as a short text page; checking for the expected
## first column catches that, and the committed copy is then kept.

box_constraint <- paste0("&longitude>=", DOWNLOAD_LON[1], "&longitude<=", DOWNLOAD_LON[2],
                         "&latitude>=",  DOWNLOAD_LAT[1], "&latitude<=",  DOWNLOAD_LAT[2])

cpr_samples_url <- URLencode(paste0(ERDDAP_BASE, ERDDAP_DATASET, ".csv?",
                                    "time,cruise,transect_number,latitude,longitude",
                                    box_constraint, "&distinct()"))
cpr_cfin_url    <- URLencode(paste0(ERDDAP_BASE, ERDDAP_DATASET, ".csv?",
                                    "time,cruise,transect_number,latitude,longitude,taxon_stage,abundance",
                                    "&taxon=\"", CFIN_TAXON, "\"", box_constraint))
etopo_url       <- paste0("https://coastwatch.pfeg.noaa.gov/erddap/griddap/etopo180.csv?",
                          "altitude%5B(41.7):1:(43.1)%5D%5B(-71.2):1:(-69.6)%5D")

downloads <- data.frame(
  file  = c(file.path(CPR_INPUT_DIR, "cpr_samples_box.csv"),
            file.path(CPR_INPUT_DIR, "cpr_cfin_box.csv"),
            "inputs/bathymetry/etopo1_sbnms_71.2W_69.6W_41.7N_43.1N.csv"),
  url   = c(cpr_samples_url, cpr_cfin_url, etopo_url),
  first_column = c("time", "time", "latitude"),
  stringsAsFactors = FALSE
)

cat("\n===== 2. ERDDAP downloads =====\n")
for (i in seq_len(nrow(downloads))) {
  here <- downloads$file[i]
  rows_before <- length(readLines(here)) - 2L
  cat("downloading", basename(here), "...\n")

  ## (a) Download into a temporary file; a failure keeps the committed copy.
  tmp <- tempfile(fileext = ".csv")
  ok <- tryCatch({ download.file(downloads$url[i], tmp, mode = "wb", quiet = TRUE); TRUE },
                 error = function(e) FALSE, warning = function(w) FALSE)
  if (!ok || !file.exists(tmp) || file.size(tmp) == 0) {
    report[nrow(report) + 1, ] <- list(here, "kept", rows_before, NA, "download failed")
    next
  }
  first_line <- readLines(tmp, n = 1)
  if (!startsWith(first_line, downloads$first_column[i])) {
    report[nrow(report) + 1, ] <- list(here, "kept", rows_before, NA, "server did not return the expected table")
    next
  }

  ## (b) Compare with the committed copy.
  if (unname(tools::md5sum(tmp)) == unname(tools::md5sum(here))) {
    report[nrow(report) + 1, ] <- list(here, "unchanged", rows_before, rows_before, paste("downloaded", now_stamp))
    next
  }
  rows_after <- length(readLines(tmp)) - 2L
  report[nrow(report) + 1, ] <- list(here, "CHANGED", rows_before, rows_after, paste("downloaded", now_stamp))

  ## (c) Replace, only when applying.
  if (APPLY) {
    file.copy(tmp, here, overwrite = TRUE)
    k <- which(inputs_log$file == here)
    inputs_log$source[k]         <- downloads$url[i]
    inputs_log$source_version[k] <- paste("downloaded", now_stamp)
    inputs_log$md5[k]            <- unname(tools::md5sum(here))
    inputs_log$bytes[k]          <- file.size(here)
    inputs_log$recorded_on[k]    <- today
  }
}


## ===========================================================================
## 3. Sources that cannot be fetched by script
## ===========================================================================
## NEFSC survey tables: NOAA's public data (InPort 22560 fall, 22561 spring),
## but the extract used here came by request (M. Ferguson, WHOI, 2026-08-04).
## To update: replace the four files in inputs/nefsc_survey/ with a new extract
## of the same tables, then run this script. A file whose md5 no longer matches
## the log is reported as "replaced by hand"; with APPLY its log row gets the
## new md5 and date. Edit its source_version in the log by hand (who sent it,
## when).
##
## MWRA workbooks: not redistributed, never in the repo. They come from MWRA on
## request; settings.R points at them (SEASCOPE_DATA). Step 03 rebuilds the
## MWRA index from them when they are found, and otherwise refits F22 from the
## committed events. Nothing to copy here.

cat("\n===== 3. Sources updated by hand =====\n")
manual_files <- inputs_log$file[inputs_log$source_type == "manual"]
for (here in manual_files) {
  k <- which(inputs_log$file == here)
  if (unname(tools::md5sum(here)) == inputs_log$md5[k]) {
    report[nrow(report) + 1, ] <- list(here, "unchanged", NA, NA, inputs_log$source_version[k])
    next
  }
  report[nrow(report) + 1, ] <- list(here, "CHANGED", NA, NA, "replaced by hand; edit source_version in the log")
  if (APPLY) {
    inputs_log$md5[k]         <- unname(tools::md5sum(here))
    inputs_log$bytes[k]       <- file.size(here)
    inputs_log$recorded_on[k] <- today
  }
}
cat("MWRA workbooks:", ifelse(MWRA_AVAILABLE, "found (step 03 rebuilds from them)",
                              "not found (step 03 refits F22 from the committed events)"), "\n")


## ===========================================================================
## 4. Report, and write the log when applying
## ===========================================================================

cat("\n===== Summary =====\n")
report$file <- sub("^inputs/", "", report$file)
print(report, row.names = FALSE, right = FALSE)
cat("\n", sum(report$status == "unchanged"), "unchanged |",
    sum(report$status == "CHANGED"), "changed |",
    sum(report$status == "kept"), "kept (source not reachable)\n")

if (APPLY) {
  write.csv(inputs_log, LOG_CSV, row.names = FALSE)
  cat("\nReplaced the changed copies and updated", LOG_CSV, "\n")
  cat("Next: source(\"run_sandlance.R\") from the top, check the results, then commit inputs/ with them.\n")
} else if (any(report$status == "CHANGED")) {
  cat("\nCheck only: nothing was replaced. Look at the changed rows above; to replace them,\n")
  cat("set APPLY <- TRUE at the top and run this script again.\n")
}
