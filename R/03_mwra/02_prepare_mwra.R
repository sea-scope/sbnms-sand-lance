## 02_prepare_mwra.R  (MWRA step 2 of 4; step 03 of run_sandlance.R)
##
## One row per sampling event at `station` (set in run_mwra.R; F22 if run
## alone): large-copepod abundance, with counted zeros filled in, and a flag
## for shallow tows.
##
## Reads  data/environmental/mwra/raw/MWRA_<station>_zooplankton.csv, MWRA_samples.csv
## Writes data/environmental/mwra/prepared/MWRA_<station>_events.csv

source("R/03_mwra/mwra_config.R")
library(dplyr)
library(lubridate)

if (!dir.exists(MWRA_PREPARED_DIR)) dir.create(MWRA_PREPARED_DIR, recursive = TRUE)
cat("\n===== MWRA prepare:", station, "=====\n")


## ---------------------------------------------------------------------------
## 1. Read the station's counts and its sample list
## ---------------------------------------------------------------------------

zoo <- read.csv(file.path(MWRA_RAW_DIR, paste0("MWRA_", station, "_zooplankton.csv")),
                stringsAsFactors = FALSE)
zoo$DATE <- as.Date(zoo$DATE)
cat("count rows:", nrow(zoo), "| events:", n_distinct(zoo$EVENT_ID), "\n")

samples_all <- read.csv(file.path(MWRA_RAW_DIR, "MWRA_samples.csv"), stringsAsFactors = FALSE)
samples <- samples_all %>% filter(STAT_ID == station)
samples$DATE <- as.Date(samples$DATE)
cat("samples (cfin_ctd):", nrow(samples), "\n")


## ---------------------------------------------------------------------------
## 2. Check the two sources describe the same events
## ---------------------------------------------------------------------------
## Zero fill in step 5 rests on the sample list being complete: an event
## missing from it would silently vanish, and an event in it with no counts at
## all would be filled as a zero for every taxon. So the event sets must match
## exactly, each event must be one sample, and the dates must agree.

zoo_events <- zoo %>% distinct(EVENT_ID, DATE)

stopifnot("EVENT_ID is not unique in the sample list" =
            !any(duplicated(samples$EVENT_ID)))
stopifnot("an EVENT_ID has more than one date in the counts" =
            !any(duplicated(zoo_events$EVENT_ID)))

in_counts_only  <- setdiff(zoo_events$EVENT_ID, samples$EVENT_ID)
in_samples_only <- setdiff(samples$EVENT_ID, zoo_events$EVENT_ID)
cat("events in counts but not sample list:", length(in_counts_only),
    "| in sample list but not counts:", length(in_samples_only), "\n")
stopifnot("event sets differ between the two MWRA files" =
            length(in_counts_only) == 0, length(in_samples_only) == 0)

date_check <- zoo_events %>%
  inner_join(samples %>% select(EVENT_ID, sample_date = DATE), by = "EVENT_ID")
stopifnot("sampling dates differ between the two MWRA files" =
            all(date_check$DATE == date_check$sample_date))


## ---------------------------------------------------------------------------
## 3. Keep large-copepod rows
## ---------------------------------------------------------------------------

large_rows <- zoo %>% filter(grepl(LARGE_COPEPOD_REGEX, DESCR))
cat("\nlarge-copepod rows:", nrow(large_rows), "of", nrow(zoo), "\n")
print(table(large_rows$DESCR, large_rows$SPEC_QUAL, useNA = "ifany"))

## Life stages: drop anything not in LARGE_COPEPOD_STAGES (nauplii). The
## table above shows what is there; currently no large-copepod nauplii are
## reported at either station, so this drops nothing, but it keeps the
## definition explicit if a later export includes them.
large_staged <- large_rows %>% filter(SPEC_QUAL %in% LARGE_COPEPOD_STAGES)
cat("after stage filter (", paste(LARGE_COPEPOD_STAGES, collapse = ", "), "):",
    nrow(large_staged), "rows\n")


## ---------------------------------------------------------------------------
## 4. Sum to one value per event
## ---------------------------------------------------------------------------

large_by_event <- large_staged %>%
  group_by(EVENT_ID) %>%
  summarise(large_cop = sum(ABUNDANCE_IND_M3), .groups = "drop")
cat("\nevents with any large copepods:", nrow(large_by_event), "\n")


## ---------------------------------------------------------------------------
## 5. Zero fill from the sample list
## ---------------------------------------------------------------------------
## MWRA leaves out a taxon that was not found, so an event with no large
## copepods has no row in large_by_event. The sample list has every event, so
## a left join from it gives those events NA, which are counted zeros.

events_joined <- samples %>%
  select(EVENT_ID, DATE, SAMPLE_ID, GEAR_CODE, TOW_DEPTH_M, ECHO_DEPTH_M) %>%
  left_join(large_by_event, by = "EVENT_ID")
cat("rows before join:", nrow(samples), "| after:", nrow(events_joined), "\n")

zero_filled <- is.na(events_joined$large_cop)
events_joined$large_cop[zero_filled] <- 0
cat("events zero-filled (no large-copepod rows):", sum(zero_filled), "\n")
if (any(zero_filled)) print(events_joined[zero_filled, c("EVENT_ID", "DATE", "TOW_DEPTH_M")])


## ---------------------------------------------------------------------------
## 6. Shallow-tow flag
## ---------------------------------------------------------------------------
## Tows shallower than MIN_TOW_DEPTH_M are flagged and later left out of the
## index (step 3). They stay in this file so the flag is visible.

stopifnot("tow depth missing for an event" = !any(is.na(events_joined$TOW_DEPTH_M)))

events <- events_joined %>%
  mutate(
    station       = station,
    year          = year(DATE),
    day_of_year   = yday(DATE),
    shallow_tow   = TOW_DEPTH_M < MIN_TOW_DEPTH_M,
    use           = !shallow_tow
  ) %>%
  arrange(DATE)

cat("\ntows <", MIN_TOW_DEPTH_M, "m, flagged and not used:", sum(events$shallow_tow), "\n")
if (any(events$shallow_tow)) {
  print(events[events$shallow_tow,
               c("EVENT_ID", "DATE", "day_of_year", "TOW_DEPTH_M", "large_cop")])
}


## ---------------------------------------------------------------------------
## 7. Write
## ---------------------------------------------------------------------------

events_out <- events %>%
  select(station, EVENT_ID, SAMPLE_ID, DATE, year, day_of_year, GEAR_CODE,
         TOW_DEPTH_M, ECHO_DEPTH_M, large_cop, shallow_tow, use)
out_path <- file.path(MWRA_PREPARED_DIR, paste0("MWRA_", station, "_events.csv"))
write.csv(events_out, out_path, row.names = FALSE)
cat("-> wrote", out_path, "(", nrow(events_out), "events )\n")
