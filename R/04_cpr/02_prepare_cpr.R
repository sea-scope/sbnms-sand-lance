## 02_prepare_cpr.R  (CPR step 2 of 4; step 04 of run_sandlance.R)
##
## One row per CPR sample in the download box: C. finmarchicus CV-CVI
## abundance, which area it falls in (stratum 35, stratum 36, the sanctuary),
## day / night / twilight from the sun's elevation, and the biological year.
## A `use` flag marks the samples the index is fitted on (inside the area, not
## twilight). Every sample stays in the file so the flags can be checked.
##
## Reads  data/environmental/cpr/raw/cpr_samples_box.csv, cpr_cfin_box.csv,
##          EMstrata_v4_coords.csv
##        inputs/data_products/SBNMS.csv
## Writes data/environmental/cpr/prepared/CPR_WGoM_samples.csv

source("R/04_cpr/cpr_config.R")
library(dplyr)
library(sf)
sf::sf_use_s2(FALSE)   # planar geometry, as in 01_load_svsta.R and the data-products strata loader

if (!dir.exists(CPR_PREPARED_DIR)) dir.create(CPR_PREPARED_DIR, recursive = TRUE)
cat("\n===== CPR prepare =====\n")


## ---------------------------------------------------------------------------
## 1. Read the raw files
## ---------------------------------------------------------------------------
## ERDDAP .csv: names in row 1, units in row 2. Time is UTC, as
## "1961-07-16T05:00:00Z". A sample is identified by its time and position
## (sample_id below); cruise and transect are kept for reading.

samples_names <- names(read.csv(file.path(CPR_RAW_DIR, "cpr_samples_box.csv"), nrows = 0))
samples_raw   <- read.csv(file.path(CPR_RAW_DIR, "cpr_samples_box.csv"), skip = 2, header = FALSE,
                          col.names = samples_names, stringsAsFactors = FALSE)

cfin_names <- names(read.csv(file.path(CPR_RAW_DIR, "cpr_cfin_box.csv"), nrows = 0))
cfin_raw   <- read.csv(file.path(CPR_RAW_DIR, "cpr_cfin_box.csv"), skip = 2, header = FALSE,
                       col.names = cfin_names, stringsAsFactors = FALSE)

samples_raw$sample_id <- paste(samples_raw$time, samples_raw$latitude, samples_raw$longitude)
cfin_raw$sample_id    <- paste(cfin_raw$time,    cfin_raw$latitude,    cfin_raw$longitude)

cat("samples in the download box:", nrow(samples_raw), "\n")
cat("C. fin rows:", nrow(cfin_raw), "| samples with any C. fin row:", n_distinct(cfin_raw$sample_id), "\n")


## ---------------------------------------------------------------------------
## 2. Check the two files describe the same samples
## ---------------------------------------------------------------------------
## ERDDAP lists every stage for every sample, zeros included, so a sample with
## no C. fin row at all would be a gap in the release, not a counted zero. The
## step stops rather than guess. Each sample must also be listed once.

stopifnot("a sample is listed twice in the sample list" =
            !any(duplicated(samples_raw$sample_id)))

no_cfin_rows   <- setdiff(samples_raw$sample_id, cfin_raw$sample_id)
cfin_unlisted  <- setdiff(cfin_raw$sample_id, samples_raw$sample_id)
cat("samples with no C. fin rows:", length(no_cfin_rows),
    "| C. fin samples missing from the sample list:", length(cfin_unlisted), "\n")
stopifnot("some samples have no C. fin rows: ERDDAP release differs from the one the index was built on" =
            length(no_cfin_rows) == 0, length(cfin_unlisted) == 0)


## ---------------------------------------------------------------------------
## 3. C. finmarchicus CV-CVI, one value per sample
## ---------------------------------------------------------------------------
## The aggregate stage codes in CFIN_STAGES carry the CV-CVI count. The
## separate "copepodite v" and "copepodite vi" rows are NOT added on top
## (cpr_config.R). Exactly one aggregate row per sample is expected.

cv_rows <- cfin_raw %>% filter(taxon_stage %in% CFIN_STAGES)
cat("\nCV-CVI aggregate rows (", paste(CFIN_STAGES, collapse = ", "), "):", nrow(cv_rows), "\n")

cv_per_sample <- cv_rows %>%
  group_by(sample_id) %>%
  summarise(n_rows = n(),
            cfin   = sum(abundance),
            .groups = "drop")

stopifnot("a sample has more than one CV-CVI aggregate row" = all(cv_per_sample$n_rows == 1))
stopifnot("a sample has no CV-CVI aggregate row" =
            nrow(cv_per_sample) == nrow(samples_raw))

## A missing value on ERDDAP (two WSS samples had one) leaves that sample out
## of the index; it is not set to zero.
n_missing <- sum(is.na(cv_per_sample$cfin))
cat("CV-CVI missing on ERDDAP:", n_missing, "| zero:", sum(cv_per_sample$cfin == 0, na.rm = TRUE),
    "| positive:", sum(cv_per_sample$cfin > 0, na.rm = TRUE), "\n")

samples_cv <- samples_raw %>%
  left_join(cv_per_sample %>% select(sample_id, cfin), by = "sample_id")
cat("rows before join:", nrow(samples_raw), "| after:", nrow(samples_cv), "\n")


## ---------------------------------------------------------------------------
## 4. Which area each sample falls in
## ---------------------------------------------------------------------------
## Strata 35 and 36 from the EcoMon polygons, and the sanctuary. A sample
## inside the sanctuary counts as stratum 36, wherever the
## stratum line runs. Rings are closed if the file does not repeat the first
## vertex.

strata_coords <- read.csv(file.path(CPR_RAW_DIR, "EMstrata_v4_coords.csv"))

s35_xy <- strata_coords %>% filter(stratum_id == 35) %>% select(lon, lat)
if (any(s35_xy[1, ] != s35_xy[nrow(s35_xy), ])) s35_xy <- rbind(s35_xy, s35_xy[1, ])
s35_poly <- st_sfc(st_polygon(list(as.matrix(s35_xy))), crs = 4326)

s36_xy <- strata_coords %>% filter(stratum_id == 36) %>% select(lon, lat)
if (any(s36_xy[1, ] != s36_xy[nrow(s36_xy), ])) s36_xy <- rbind(s36_xy, s36_xy[1, ])
s36_poly <- st_sfc(st_polygon(list(as.matrix(s36_xy))), crs = 4326)

sbnms_xy <- read.csv("inputs/data_products/SBNMS.csv", header = FALSE, col.names = c("lon", "lat"))
if (any(sbnms_xy[1, ] != sbnms_xy[nrow(sbnms_xy), ])) sbnms_xy <- rbind(sbnms_xy, sbnms_xy[1, ])
sbnms_poly <- st_sfc(st_polygon(list(as.matrix(sbnms_xy))), crs = 4326)

pts <- st_as_sf(samples_cv, coords = c("longitude", "latitude"), crs = 4326, remove = FALSE)
samples_cv$in_stratum_35 <- lengths(st_intersects(pts, s35_poly)) > 0
samples_cv$in_stratum_36 <- lengths(st_intersects(pts, s36_poly)) > 0
samples_cv$in_sbnms      <- lengths(st_intersects(pts, sbnms_poly)) > 0

samples_cv$stratum <- ifelse(samples_cv$in_sbnms | samples_cv$in_stratum_36, 36L,
                      ifelse(samples_cv$in_stratum_35, 35L, NA_integer_))
samples_cv$in_area <- samples_cv$stratum %in% CPR_STRATA

cat("\narea membership (download box):\n")
print(table(stratum_35 = samples_cv$in_stratum_35, stratum_36 = samples_cv$in_stratum_36,
            sbnms = samples_cv$in_sbnms))
cat("sanctuary samples:", sum(samples_cv$in_sbnms),
    "| of them inside stratum 35 by the polygon, counted as 36:",
    sum(samples_cv$in_sbnms & samples_cv$in_stratum_35 & !samples_cv$in_stratum_36), "\n")
cat("samples in the area (strata", paste(CPR_STRATA, collapse = " + "), "with the sanctuary):",
    sum(samples_cv$in_area), "of", nrow(samples_cv), "\n")


## ---------------------------------------------------------------------------
## 5. Sun elevation at each sample, and day / night / twilight
## ---------------------------------------------------------------------------
## Low-precision solar position from the Astronomical Almanac (good to about
## 0.01 degree for 1950-2050, far finer than the +-20 degree band). Inputs are
## the UTC time and the sample position. Steps:
##   days since J2000.0 -> the sun's mean longitude and mean anomaly
##   -> ecliptic longitude -> right ascension and declination
##   -> Greenwich sidereal time -> local hour angle -> elevation.

samples_cv$time_utc <- as.POSIXct(samples_cv$time, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
stopifnot("a sample time did not parse" = !any(is.na(samples_cv$time_utc)))

deg <- pi / 180
n_days        <- as.numeric(samples_cv$time_utc) / 86400 + 2440587.5 - 2451545.0
mean_lon_deg  <- (280.460 + 0.9856474 * n_days) %% 360
mean_anom_rad <- ((357.528 + 0.9856003 * n_days) %% 360) * deg
ecl_lon_rad   <- (mean_lon_deg + 1.915 * sin(mean_anom_rad) + 0.020 * sin(2 * mean_anom_rad)) * deg
obliquity_rad <- (23.439 - 0.0000004 * n_days) * deg
right_asc_deg <- atan2(cos(obliquity_rad) * sin(ecl_lon_rad), cos(ecl_lon_rad)) / deg
declin_rad    <- asin(sin(obliquity_rad) * sin(ecl_lon_rad))
gmst_hours    <- (18.697374558 + 24.06570982441908 * n_days) %% 24
hour_angle    <- (gmst_hours * 15 + samples_cv$longitude - right_asc_deg) * deg
lat_rad       <- samples_cv$latitude * deg

samples_cv$sun_elev <- asin(sin(lat_rad) * sin(declin_rad) +
                            cos(lat_rad) * cos(declin_rad) * cos(hour_angle)) / deg

samples_cv$day_night <- ifelse(samples_cv$sun_elev > DAY_MIN_ELEV, "day",
                        ifelse(samples_cv$sun_elev < NIGHT_MAX_ELEV, "night", "twilight"))

cat("\nday / night / twilight, samples in the area:\n")
print(table(samples_cv$day_night[samples_cv$in_area]))


## ---------------------------------------------------------------------------
## 6. Dates and the biological year
## ---------------------------------------------------------------------------
## Biological year = Aug 1 of the year before to Jul 31: an August-December
## sample counts toward the NEXT year.

samples_cv <- samples_cv %>%
  mutate(date     = as.Date(time_utc),
         year     = as.integer(format(date, "%Y")),
         month    = as.integer(format(date, "%m")),
         doy      = as.integer(format(date, "%j")),
         bio_year = ifelse(month >= BIO_YEAR_START_MONTH, year + 1L, year))


## ---------------------------------------------------------------------------
## 7. The samples the index uses
## ---------------------------------------------------------------------------
## In the area, day or night (not twilight), and a CV-CVI value present.

samples_cv$use <- samples_cv$in_area &
                  samples_cv$day_night != "twilight" &
                  !is.na(samples_cv$cfin)

cat("\nsamples in the area:", sum(samples_cv$in_area),
    "| twilight, left out:", sum(samples_cv$in_area & samples_cv$day_night == "twilight"),
    "| CV-CVI missing, left out:", sum(samples_cv$in_area & is.na(samples_cv$cfin)),
    "| used:", sum(samples_cv$use), "\n")

used_per_year <- samples_cv %>%
  filter(use) %>%
  count(bio_year, name = "n_used")
cat("biological years with used samples:", nrow(used_per_year),
    "(", min(used_per_year$bio_year), "-", max(used_per_year$bio_year), ")\n")
cat("biological years inside that span with none:",
    paste(setdiff(min(used_per_year$bio_year):max(used_per_year$bio_year), used_per_year$bio_year),
          collapse = ", "), "\n")
cat("last used sample:", format(max(samples_cv$date[samples_cv$use])),
    "(the route moved north of the area in 2014)\n")


## ---------------------------------------------------------------------------
## 8. Write
## ---------------------------------------------------------------------------

samples_out <- samples_cv %>%
  select(sample_id, time, cruise, transect_number, latitude, longitude,
         date, year, month, doy, bio_year,
         in_stratum_35, in_stratum_36, in_sbnms, stratum, in_area,
         sun_elev, day_night, cfin, use) %>%
  arrange(time)
out_path <- file.path(CPR_PREPARED_DIR, "CPR_WGoM_samples.csv")
write.csv(samples_out, out_path, row.names = FALSE)
cat("-> wrote", out_path, "(", nrow(samples_out), "samples,", sum(samples_out$use), "used )\n")
