## 01_load_svsta.R  (step 01 of run_sandlance.R)
##
## Reads the NEFSC bottom trawl survey station tables (inputs/nefsc_survey/)
## and leaves a tidy tow table called `sta` in the environment.
##
## Written as a straight-line script rather than a function: this runs once,
## and stepping through it line by line is easier to follow than a wrapper.
##
## WHAT THIS IS. SVSTA = UNION_FSCS_SVSTA, the survey's station table. One row
## per tow actually occupied, regardless of what was caught, so it is the
## complete list of tows: the effort. A catch table alone lists only tows that
## caught something.
##
##   SVSTA, strata 1260 + 3610 : fall 517 tows / 62 yr, spring 486 / 56 yr

source("settings.R")   # SVSTA_*_XLSX: the NEFSC station tables, inputs/nefsc_survey/
library(readxl)
library(dplyr)
library(sf)

sf::sf_use_s2(FALSE)   # planar geometry, matching the rest of the pipeline


## ---------------------------------------------------------------------------
## 1. Read both workbooks
## ---------------------------------------------------------------------------
## Everything is read as text. The two files disagree on column types -- STRATUM
## arrives as character from the fall file and numeric from the spring one, which
## is what broke the previous version when the two were stacked. Reading as text
## and coercing explicitly in step 4 removes any dependence on what readxl
## happens to guess per file.

fall_path   <- SVSTA_FALL_XLSX
spring_path <- SVSTA_SPRING_XLSX

fall_raw   <- read_excel(fall_path,   sheet = 1, col_types = "text")
spring_raw <- read_excel(spring_path, sheet = 1, col_types = "text")

names(fall_raw)   <- toupper(gsub("\\s+", "_", trimws(names(fall_raw))))
names(spring_raw) <- toupper(gsub("\\s+", "_", trimws(names(spring_raw))))

cat("fall   :", nrow(fall_raw),   "rows,", ncol(fall_raw),   "cols\n")
cat("spring :", nrow(spring_raw), "rows,", ncol(spring_raw), "cols\n")


## ---------------------------------------------------------------------------
## 2. Keep the columns the analysis uses
## ---------------------------------------------------------------------------
## The workbook has 94 columns. These are the ones that matter here, grouped by
## what they are for.

keep_cols <- c(
  # tow identity -- CRUISE6 + STRATUM + TOW is the join key to the catch tables
  "CRUISE6", "CRUISE", "STRATUM", "TOW", "STATION",
  # condition / validity codes
  "STATUS_CODE", "STATYPE", "HAUL", "GEARCOND", "SHG", "TOGA",
  "TYPE_CODE", "OPERATION_CODE", "GEAR_CODE",
  # vessel and gear -- the 2009 Albatross IV to Henry B. Bigelow change
  "SVVESSEL", "SVGEAR",
  # timing
  "EST_YEAR", "EST_MONTH", "EST_DAY", "EST_JULIAN_DAY",
  # effort and physical setting
  "TOWDUR", "SETDEPTH", "ENDDEPTH", "MINDEPTH", "MAXDEPTH", "AVGDEPTH",
  "DOPDISTB", "DOPDISTW", "AREA",
  # position
  "DECDEG_BEGLAT", "DECDEG_BEGLON", "DECDEG_ENDLAT", "DECDEG_ENDLON",
  # hydrography measured at the tow itself
  "SURFTEMP", "BOTTEMP", "SURFSALIN", "BOTSALIN"
)

# Any column absent from a file is created as NA so the two stack cleanly.
for (cc in setdiff(keep_cols, names(fall_raw)))   fall_raw[[cc]]   <- NA_character_
for (cc in setdiff(keep_cols, names(spring_raw))) spring_raw[[cc]] <- NA_character_

fall_keep   <- fall_raw[, keep_cols]
spring_keep <- spring_raw[, keep_cols]

fall_keep$season   <- "fall"
spring_keep$season <- "spring"


## ---------------------------------------------------------------------------
## 3. Stack the two seasons
## ---------------------------------------------------------------------------
## Safe now: every column is character in both.

sta <- rbind(fall_keep, spring_keep)
cat("stacked:", nrow(sta), "rows\n")


## ---------------------------------------------------------------------------
## 4. Coerce the numeric columns
## ---------------------------------------------------------------------------
## Done explicitly, one list, so it is obvious which columns are numbers and
## which stay as text. Codes stay as text because they are labels, not
## quantities -- SHG 111 is a three-part condition code, not one hundred and
## eleven.

num_cols <- c("CRUISE6", "CRUISE", "STRATUM", "TOW", "STATION",
              "EST_YEAR", "EST_MONTH", "EST_DAY", "EST_JULIAN_DAY",
              "TOWDUR", "SETDEPTH", "ENDDEPTH", "MINDEPTH", "MAXDEPTH",
              "AVGDEPTH", "DOPDISTB", "DOPDISTW",
              "DECDEG_BEGLAT", "DECDEG_BEGLON", "DECDEG_ENDLAT", "DECDEG_ENDLON",
              "SURFTEMP", "BOTTEMP", "SURFSALIN", "BOTSALIN")

for (cc in num_cols) sta[[cc]] <- suppressWarnings(as.numeric(sta[[cc]]))


## ---------------------------------------------------------------------------
## 5. Filter to the Stellwagen Bank strata
## ---------------------------------------------------------------------------
## The two survey strata that cover Stellwagen Bank. The bank rule (section 7)
## then keeps the tows on the bank itself.

stellwagen_strata <- c(1260, 3610)

cat("strata in full table:", length(unique(sta$STRATUM)), "\n")
sta <- sta[sta$STRATUM %in% stellwagen_strata, ]
cat("after stratum filter:", nrow(sta), "rows\n")


## ---------------------------------------------------------------------------
## 6. Convenience columns
## ---------------------------------------------------------------------------
## The date is rebuilt from the EST_YEAR / MONTH / DAY fields rather than
## parsing BEGIN_EST_TOWDATE, which is stored as an Excel serial and would need
## its own conversion.
##
## NOTE on EST_JULIAN_DAY: despite the name it is NOT day-of-year. It is the
## astronomical Julian Day Number, days elapsed since 4713 BC -- values run
## around 2.44 million, e.g. 2438347 is 11 November 1963. Day-of-year is
## derived from the calendar date instead; EST_JULIAN_DAY is used only as a
## cross-check below.

sta$year    <- sta$EST_YEAR
sta$month   <- sta$EST_MONTH
sta$towdate <- as.Date(paste(sta$EST_YEAR, sta$EST_MONTH, sta$EST_DAY, sep = "-"))
sta$doy     <- as.integer(format(sta$towdate, "%j"))

# A handful of tows have EST_YEAR missing (e.g. cruises 201404, 201802,
# 202404). Left as NA they would silently vanish from any year-based grouping.
# The first four digits of CRUISE6 carry the year, so fill from there.
year_missing <- is.na(sta$year)
if (any(year_missing)) {
  sta$year[year_missing] <- as.integer(substr(sta$CRUISE6[year_missing], 1, 4))
  cat("filled year from CRUISE6 for", sum(year_missing), "tows\n")
}

sta$lat      <- sta$DECDEG_BEGLAT
sta$lon      <- sta$DECDEG_BEGLON
sta$towdur   <- sta$TOWDUR
sta$avgdepth <- sta$AVGDEPTH
sta$vessel   <- sta$SVVESSEL

# Vessel era. SVVESSEL is the authoritative field; the 2009 date rule is a
# readable stand-in used throughout the diagnostics.
sta$era <- ifelse(sta$year >= 2009, "Bigelow", "Albatross")

# Join key to the catch tables. Matches the structure encoded in the ID column
# (year | cruise | stratum | tow), verified unique within every species sheet.
sta$tow_key <- paste(sta$CRUISE6, sta$STRATUM, sta$TOW, sep = "_")

# Cross-check: converting the Julian Day Number back to a calendar date should
# reproduce towdate. JDN 2440588 is 1970-01-01, the R date origin. Any
# disagreement means EST_YEAR/MONTH/DAY and EST_JULIAN_DAY tell different
# stories and the dates need a closer look before being trusted.
jdn_date <- as.Date(sta$EST_JULIAN_DAY - 2440588, origin = "1970-01-01")
date_ok  <- !is.na(jdn_date) & !is.na(sta$towdate)
n_mismatch <- sum(jdn_date[date_ok] != sta$towdate[date_ok])
cat("date cross-check: ", n_mismatch, " of ", sum(date_ok),
    " tows disagree between EST_YEAR/MONTH/DAY and EST_JULIAN_DAY\n", sep = "")
if (n_mismatch > 0) {
  cat("  modal offset (days): ",
      as.numeric(names(sort(table(as.numeric(jdn_date[date_ok] - sta$towdate[date_ok])),
                            decreasing = TRUE))[1]), "\n", sep = "")
}

cat("day-of-year range: ", min(sta$doy, na.rm = TRUE), "-",
    max(sta$doy, na.rm = TRUE), "\n", sep = "")


## ---------------------------------------------------------------------------
## 7. Spatial flags: is each tow inside the sanctuary, and on the bank?
## ---------------------------------------------------------------------------
## Planar point-in-polygon tests against the sanctuary polygon and the 40 m
## bank polygon (inputs/data_products/).

sbnms_xy <- read.csv("inputs/data_products/SBNMS.csv",
                     header = FALSE, col.names = c("lon", "lat"))
# Close the ring if the file does not already repeat the first vertex.
if (sbnms_xy$lon[1] != sbnms_xy$lon[nrow(sbnms_xy)] ||
    sbnms_xy$lat[1] != sbnms_xy$lat[nrow(sbnms_xy)]) {
  sbnms_xy <- rbind(sbnms_xy, sbnms_xy[1, ])
}
sbnms_poly <- st_sfc(st_polygon(list(as.matrix(sbnms_xy[, c("lon", "lat")]))),
                     crs = 4326)

bank_xy <- read.csv("inputs/data_products/SBNMS_40m_latlon.csv",
                    header = FALSE, col.names = c("lon", "lat"))
if (bank_xy$lon[1] != bank_xy$lon[nrow(bank_xy)] ||
    bank_xy$lat[1] != bank_xy$lat[nrow(bank_xy)]) {
  bank_xy <- rbind(bank_xy, bank_xy[1, ])
}
bank_poly <- st_sfc(st_polygon(list(as.matrix(bank_xy[, c("lon", "lat")]))),
                    crs = 4326)

# Tows run about 2.6 km (mean DOPDISTB 1.41 nm), so a tow can start outside a
# polygon and finish inside it. Testing the begin position alone would class
# that tow as outside. Both ends are tested and combined into an "_either"
# flag; the begin-only versions keep their original names so earlier results
# stay reproducible.
#
# Only tows with coordinates can be tested; the rest stay NA.
has_beg <- !is.na(sta$lat) & !is.na(sta$lon)
has_end <- !is.na(sta$DECDEG_ENDLAT) & !is.na(sta$DECDEG_ENDLON)

pts_beg <- st_as_sf(data.frame(lon = sta$lon[has_beg], lat = sta$lat[has_beg]),
                    coords = c("lon", "lat"), crs = 4326)
pts_end <- st_as_sf(data.frame(lon = sta$DECDEG_ENDLON[has_end],
                               lat = sta$DECDEG_ENDLAT[has_end]),
                    coords = c("lon", "lat"), crs = 4326)

# --- begin position (original flags, unchanged) ---
sta$within_SBNMS <- NA
sta$within_SBNMS[has_beg] <- lengths(st_intersects(pts_beg, sbnms_poly)) > 0
sta$within_stellwagen_bank <- NA
sta$within_stellwagen_bank[has_beg] <- lengths(st_intersects(pts_beg, bank_poly)) > 0

# --- end position ---
sta$within_SBNMS_end <- NA
sta$within_SBNMS_end[has_end] <- lengths(st_intersects(pts_end, sbnms_poly)) > 0
sta$within_stellwagen_bank_end <- NA
sta$within_stellwagen_bank_end[has_end] <- lengths(st_intersects(pts_end, bank_poly)) > 0

# --- either end inside. NA is treated as FALSE so a tow with only a begin
#     position still resolves, rather than becoming NA. ---
sta$within_SBNMS_either <-
  (sta$within_SBNMS %in% TRUE) | (sta$within_SBNMS_end %in% TRUE)
sta$within_stellwagen_bank_either <-
  (sta$within_stellwagen_bank %in% TRUE) | (sta$within_stellwagen_bank_end %in% TRUE)

cat("end coordinates present:", sum(has_end), "of", nrow(sta), "tows\n")
cat("tows gained by testing both ends:\n")
cat("  SBNMS: ", sum(sta$within_SBNMS_either) - sum(sta$within_SBNMS %in% TRUE),
    " (", sum(sta$within_SBNMS %in% TRUE), " -> ", sum(sta$within_SBNMS_either),
    ")\n", sep = "")
cat("  bank : ", sum(sta$within_stellwagen_bank_either) -
                 sum(sta$within_stellwagen_bank %in% TRUE),
    " (", sum(sta$within_stellwagen_bank %in% TRUE), " -> ",
    sum(sta$within_stellwagen_bank_either), ")\n", sep = "")

## Bank habitat rule: a tow is on Stellwagen Bank if its start
## OR end position lies within 2 km of the 40 m bank polygon. The polygon is the
## habitat definition; the buffer allows for where a tow is recorded. Positions
## are single points on a tow that runs about 1.9 km (median, tows with both
## ends), and many tows have only a start position (203 of 478 valid spring
## tows), so a tow that fished the bank edge can plot just outside the outline.
## 2 km is about one tow length.
##
## The buffer is built in UTM zone 19N (EPSG 32619, metres) so 2 km is 2 km,
## and the points are tested there. The buffered ring is written in section 8
## so the maps draw exactly the boundary the flag uses.
BANK_BUFFER_M <- 2000
bank_buffer_utm <- st_buffer(st_transform(bank_poly, 32619), BANK_BUFFER_M)

pts_beg_utm <- st_transform(pts_beg, 32619)
pts_end_utm <- st_transform(pts_end, 32619)

sta$bank_2km_beg <- NA
sta$bank_2km_beg[has_beg] <- lengths(st_intersects(pts_beg_utm, bank_buffer_utm)) > 0
sta$bank_2km_end <- NA
sta$bank_2km_end[has_end] <- lengths(st_intersects(pts_end_utm, bank_buffer_utm)) > 0

# Either end within the buffer. NA counts as FALSE, as for the "_either" flags,
# so a tow with only a start position is decided by its start.
sta$bank_2km <- (sta$bank_2km_beg %in% TRUE) | (sta$bank_2km_end %in% TRUE)

cat("bank rule, 40 m polygon + 2 km, start or end:", sum(sta$bank_2km), "tows",
    "(start alone:", sum(sta$bank_2km_beg %in% TRUE),
    "| polygon, either end, no buffer:", sum(sta$within_stellwagen_bank_either), ")\n")

# Buffered ring as lon/lat, for the maps.
bank_buffer_xy <- as.data.frame(st_coordinates(st_transform(bank_buffer_utm, 4326))[, c("X", "Y")])
names(bank_buffer_xy) <- c("lon", "lat")

## Shallow-bank index. Sand lance bury in coarse sand on the bank itself, so
## depth is the strongest habitat discriminator we have. Two versions, because
## they disagree:
##   within_stellwagen_bank  inside the drawn 40 m isobath polygon
##   shallow_40m             AVGDEPTH < 40 m, whatever the polygon says
## The depth version is broader and catches more sand lance -- 78 tows holding
## 39 positives against 44 holding 20 -- because shallow ground outside the
## drawn outline still holds fish. Kept as flags, not filters.
sta$shallow_40m <- !is.na(sta$avgdepth) & sta$avgdepth < 40

cat("tows with begin coords :", sum(has_beg), "of", nrow(sta), "\n")
cat("within SBNMS          :", sum(sta$within_SBNMS, na.rm = TRUE), "\n")
cat("within 40m bank polygon:", sum(sta$within_stellwagen_bank, na.rm = TRUE), "\n")
cat("avgdepth < 40 m       :", sum(sta$shallow_40m), "\n")
cat("  (both)              :", sum(sta$shallow_40m & sta$within_stellwagen_bank,
                                   na.rm = TRUE), "\n")


## ---------------------------------------------------------------------------
## 8. Write the prepared tow table
## ---------------------------------------------------------------------------
## Goes to data/sand_lance/prepared/ rather than summaries/, following the
## project's data-layer convention: ingest and preparation write here, and the
## analysis layer reads from here and never touches the raw workbooks.
##
## This file supersedes the reconstructed effort universe that load_sand_lance.R
## built by unioning the species catch sheets. Anything downstream that needs a
## tow list should read this.

prepared_dir <- "data/sand_lance/prepared"
if (!dir.exists(prepared_dir)) dir.create(prepared_dir, recursive = TRUE)

out_path <- file.path(prepared_dir, "svsta_tows.csv")
write.csv(sta, out_path, row.names = FALSE)
cat("wrote ", out_path, " (", nrow(sta), " rows x ", ncol(sta), " cols)\n", sep = "")

# The 2 km bank buffer from section 7, so maps draw the boundary the flag uses.
buffer_path <- file.path(prepared_dir, "bank_40m_buffer_2km.csv")
write.csv(bank_buffer_xy, buffer_path, row.names = FALSE)
cat("wrote ", buffer_path, " (", nrow(bank_buffer_xy), " vertices)\n", sep = "")


## ---------------------------------------------------------------------------
## 9. Done -- `sta` is the tow table
## ---------------------------------------------------------------------------

cat("\nfinal: ", nrow(sta), " tows | years ",
    min(sta$year, na.rm = TRUE), "-", max(sta$year, na.rm = TRUE), "\n", sep = "")
print(table(sta$season, sta$era))
