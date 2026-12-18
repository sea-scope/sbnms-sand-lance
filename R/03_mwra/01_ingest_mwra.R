## 01_ingest_mwra.R  (MWRA step 1 of 4; step 03 of run_sandlance.R)
##
## Reads the two MWRA workbooks and writes plain CSV copies, so the later steps
## never touch Excel. Run through R/03_mwra/run_mwra.R, or on its own from the
## repo root.
##
## TWO SOURCES, BOTH FROM MWRA (EM&MS database export, 2025-12-29)
##
##   zpkton_profile_chl_F22_F29_20251229.xlsx
##     Sheets zooplankton_F22 and zooplankton_F29: one row per taxon x life
##     stage x sampling event, abundance in individuals per m3. The workbook's
##     COLUMN HEADERS sheet says: "zeroes are NOT included - if a species was
##     not present in that sample, there is no record in this table." So an
##     event with no large copepods has no large-copepod rows at all.
##
##   cfin_ctd_20251229.xlsx
##     Sheet cfin_ctd: one row per net sample, with tow depth and the CTD
##     averages. This is the list of samples actually taken, and it carries the
##     tow depth the zooplankton sheets do not have. Step 2 uses it for both:
##     zero fill (an event in this list with no large-copepod rows is a counted
##     zero) and the shallow-tow QC.
##
##   The two files list exactly the same events (F22: 185, F29: 127), checked
##   on EVENT_ID in step 2.
##
## STATIONS
##   F22  MWRA BWQM survey, Massachusetts Bay, 102 um net, 2000-2024
##   F29  Center for Coastal Studies (PCCS) survey, Cape Cod Bay, 333 um net,
##        2010-2024. Built the same way for comparison; not a model input.
##
## Writes data/environmental/mwra/raw/:
##   MWRA_F22_zooplankton.csv, MWRA_F29_zooplankton.csv, MWRA_samples.csv

source("settings.R")             # MWRA_XLSX, MWRA_CFIN_CTD_XLSX: outside the repo
source("R/03_mwra/mwra_config.R")   # MWRA_RAW_DIR

## The workbooks are not in the repo. Without them this step cannot run; run_mwra.R
## then refits F22 from the committed events instead (see run_mwra.R).
if (!MWRA_AVAILABLE) {
  stop("MWRA workbooks not found. Set SEASCOPE_DATA in ~/.Renviron (settings.R), ",
       "or run R/03_mwra/run_mwra.R, which refits F22 from the committed events.")
}
library(readxl)
library(dplyr)

if (!dir.exists(MWRA_RAW_DIR)) dir.create(MWRA_RAW_DIR, recursive = TRUE)


## ---------------------------------------------------------------------------
## 1. Zooplankton counts, one sheet per station
## ---------------------------------------------------------------------------
## Read as they come. DAY arrives as a date-time with no clock time; it is
## turned into a Date here so later joins compare dates, not date-times.

zoo_f22_raw <- read_excel(MWRA_XLSX, sheet = "zooplankton_F22")
zoo_f29_raw <- read_excel(MWRA_XLSX, sheet = "zooplankton_F29")

cat("zooplankton_F22:", nrow(zoo_f22_raw), "rows,",
    n_distinct(zoo_f22_raw$EVENT_ID), "events\n")
cat("zooplankton_F29:", nrow(zoo_f29_raw), "rows,",
    n_distinct(zoo_f29_raw$EVENT_ID), "events\n")

zoo_f22 <- zoo_f22_raw %>% mutate(DATE = as.Date(DAY)) %>% select(-DAY)
zoo_f29 <- zoo_f29_raw %>% mutate(DATE = as.Date(DAY)) %>% select(-DAY)


## ---------------------------------------------------------------------------
## 2. Sample list with tow depth (cfin_ctd), F22 and F29 only
## ---------------------------------------------------------------------------
## The sheet covers about 30 MWRA stations; only F22 and F29 are kept.
## STAT_ARRIV is the station arrival time (EST); its date is the sampling date.

samples_raw <- read_excel(MWRA_CFIN_CTD_XLSX, sheet = "cfin_ctd")
cat("\ncfin_ctd:", nrow(samples_raw), "rows, all stations\n")

samples_f22_f29 <- samples_raw %>%
  filter(STAT_ID %in% c("F22", "F29"))
cat("  F22 + F29:", nrow(samples_f22_f29), "rows\n")

## Keep the sample columns only; the CTD averages are not used here.
## F22 sample WF01E2B3 (2001-10-25) appears twice: same net sample, tow depth
## and Calanus counts, paired with two different CTD casts (the CTD columns
## differ). Once the CTD columns are dropped the two rows are identical, and
## distinct() keeps one. distinct() only removes rows identical in every kept
## column, so a real second net sample on an event would survive and stop the
## EVENT_ID check in step 2.
samples <- samples_f22_f29 %>%
  mutate(DATE = as.Date(STAT_ARRIV)) %>%
  select(STUDY_ID, EVENT_ID, STAT_ID, DATE, STAT_ARRIV, GEAR_CODE, SAMPLE_ID,
         ECHO_DEPTH_M, TOW_DEPTH_M) %>%
  distinct()
cat("  after removing duplicate sample rows:", nrow(samples), "rows\n")
print(table(samples$STAT_ID))


## ---------------------------------------------------------------------------
## 3. Write
## ---------------------------------------------------------------------------

write.csv(zoo_f22, file.path(MWRA_RAW_DIR, "MWRA_F22_zooplankton.csv"), row.names = FALSE)
write.csv(zoo_f29, file.path(MWRA_RAW_DIR, "MWRA_F29_zooplankton.csv"), row.names = FALSE)
write.csv(samples, file.path(MWRA_RAW_DIR, "MWRA_samples.csv"),         row.names = FALSE)
cat("\n-> wrote", MWRA_RAW_DIR, "\n")
