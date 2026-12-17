## 02_load_svcat.R  (step 02 of run_sandlance.R)
##
## Joins catch onto the tow table and leaves `tows` in the environment: one row
## per tow, with sand lance, herring and mackerel catch attached and genuine
## zeros where a species was not caught.
##
## Run 01_load_svsta.R first -- this expects `sta` to exist.
##
## Straight-line script, matching 01_load_svsta.R.
##
## WHY THE ZEROS ARE REAL NOW. SVCAT carries one row per species per tow, and
## only for species actually present -- absence of a row means absence of the
## fish. On its own it cannot tell a tow with no sand lance from a tow that
## never happened. With SVSTA we know every tow that happened, so a tow in
## SVSTA with no sand lance row in SVCAT is a true zero.
##
## NOTE: these workbooks are large (fall ~348k rows, 19 MB). The read takes a
## minute or so.

source("settings.R")   # SVCAT_*_XLSX: the NEFSC catch tables, inputs/nefsc_survey/
library(readxl)
library(dplyr)
library(tidyr)

if (!exists("sta")) source("R/01_load_svsta.R")


## ---------------------------------------------------------------------------
## 1. Species of interest
## ---------------------------------------------------------------------------
## SVSPP is the NEFSC species code. These three were confirmed against
## SCIENTIFIC_NAME (printed in section 3).

species_codes <- c("181" = "sand_lance",   # Ammodytes dubius
                   "32"  = "herring",      # Clupea harengus
                   "121" = "mackerel")     # Scomber scombrus


## ---------------------------------------------------------------------------
## 2. Read both catch workbooks
## ---------------------------------------------------------------------------
## Read as text for the same reason as SVSTA: the two files need not agree on
## column types, and coercing explicitly is more predictable than letting
## readxl guess per file.

cat("reading fall catch table (large, be patient)...\n")
fall_cat <- read_excel(SVCAT_FALL_XLSX,
                       sheet = 1, col_types = "text")
cat("reading spring catch table...\n")
spring_cat <- read_excel(SVCAT_SPRING_XLSX,
                         sheet = 1, col_types = "text")

names(fall_cat)   <- toupper(gsub("\\s+", "_", trimws(names(fall_cat))))
names(spring_cat) <- toupper(gsub("\\s+", "_", trimws(names(spring_cat))))

fall_cat$season   <- "fall"
spring_cat$season <- "spring"

cat("fall catch rows  :", nrow(fall_cat), "\n")
cat("spring catch rows:", nrow(spring_cat), "\n")


## ---------------------------------------------------------------------------
## 3. Stack, then cut to the three species
## ---------------------------------------------------------------------------
## Filtering by species first is what makes this manageable -- it takes the
## table from hundreds of thousands of rows to a few thousand.

cat_cols <- c("CRUISE6", "STRATUM", "TOW", "STATION", "SVSPP", "CATCHSEX",
              "EXPCATCHNUM", "EXPCATCHWT", "SCIENTIFIC_NAME", "season")

catch <- rbind(fall_cat[, cat_cols], spring_cat[, cat_cols])
catch <- catch[catch$SVSPP %in% names(species_codes), ]

catch$species     <- species_codes[catch$SVSPP]
catch$catch_num   <- suppressWarnings(as.numeric(catch$EXPCATCHNUM))
catch$catch_wt    <- suppressWarnings(as.numeric(catch$EXPCATCHWT))
catch$tow_key     <- paste(catch$CRUISE6, catch$STRATUM, catch$TOW, sep = "_")

cat("rows for the three target species:", nrow(catch), "\n")
print(table(catch$season, catch$species))

## Which scientific names actually sit behind each SVSPP code?
##
## Species are selected on SVSPP == 181. If code 181 covers Ammodytes more
## broadly -- American sand lance, or unidentified sand lance -- the table
## below shows it, and the switch after it keeps A. dubius only.
cat("\nSVSPP code vs scientific name:\n")
print(table(catch$SVSPP, catch$SCIENTIFIC_NAME))

## If 181 turns out to cover both Ammodytes species, restrict to A. dubius,
## northern sand lance, the species of the analysis.
RESTRICT_TO_DUBIUS <- TRUE
if (RESTRICT_TO_DUBIUS) {
  is_sl <- catch$species == "sand_lance"
  is_dubius <- grepl("dubius", catch$SCIENTIFIC_NAME, ignore.case = TRUE)
  n_drop <- sum(is_sl & !is_dubius)
  if (n_drop > 0) {
    cat("\ndropping", n_drop, "sand lance rows that are not A. dubius:\n")
    print(table(catch$SCIENTIFIC_NAME[is_sl & !is_dubius]))
    catch <- catch[!(is_sl & !is_dubius), ]
  } else {
    cat("\nall sand lance rows are A. dubius -- nothing dropped\n")
  }
}


## ---------------------------------------------------------------------------
## 4. Collapse CATCHSEX
## ---------------------------------------------------------------------------
## Some tows record a species split across sex rows. Summing gives the tow
## total. The effect is reported.

n_before <- nrow(catch)
catch_tow <- catch %>%
  group_by(tow_key, season, species) %>%
  summarise(catch_num = sum(catch_num, na.rm = TRUE),
            catch_wt  = sum(catch_wt,  na.rm = TRUE),
            n_sex_rows = n(),
            .groups = "drop")
cat("CATCHSEX collapse:", n_before, "->", nrow(catch_tow),
    "rows;", sum(catch_tow$n_sex_rows > 1), "tows had multiple sex rows\n")


## ---------------------------------------------------------------------------
## 5. Widen to one row per tow
## ---------------------------------------------------------------------------

catch_wide <- catch_tow %>%
  select(tow_key, season, species, catch_num, catch_wt) %>%
  pivot_wider(names_from = species,
              values_from = c(catch_num, catch_wt),
              names_glue = "{species}_{.value}")


## ---------------------------------------------------------------------------
## 6. Check SVCAT actually covers the SVSTA tows
## ---------------------------------------------------------------------------
## Before trusting absence-means-zero, confirm the catch table knows about our
## tows at all. A tow in SVSTA that appears nowhere in the FULL catch table
## would mean either it caught literally nothing, or the two tables do not
## align -- and we would not be able to tell those apart.

all_cat_keys <- unique(c(
  paste(fall_cat$CRUISE6,   fall_cat$STRATUM,   fall_cat$TOW,   sep = "_"),
  paste(spring_cat$CRUISE6, spring_cat$STRATUM, spring_cat$TOW, sep = "_")
))
sta_in_cat <- sta$tow_key %in% all_cat_keys
cat("\nSVSTA tows appearing in the full catch table:",
    sum(sta_in_cat), "of", nrow(sta),
    paste0("(", round(100 * mean(sta_in_cat)), "%)\n"))
if (any(!sta_in_cat)) {
  cat("Tows absent from the catch table (caught nothing at all, or a join problem):\n")
  print(head(sta[!sta_in_cat, c("season", "year", "CRUISE6", "STRATUM", "TOW")], 20))
}


## ---------------------------------------------------------------------------
## 7. Join catch onto the tow table
## ---------------------------------------------------------------------------
## Left join from SVSTA, so every tow survives whether or not it caught
## anything. Unmatched species columns become 0 -- the real zeros.

tows <- sta %>%
  left_join(catch_wide, by = c("tow_key", "season"))

catch_cols <- grep("_catch_(num|wt)$", names(tows), value = TRUE)
for (cc in catch_cols) tows[[cc]][is.na(tows[[cc]])] <- 0

cat("\njoined:", nrow(tows), "tows\n")
print(as.data.frame(
  tows %>% group_by(season) %>%
    summarise(tows = n(),
              sl_positive   = sum(sand_lance_catch_num > 0),
              herr_positive = sum(herring_catch_num > 0),
              mack_positive = sum(mackerel_catch_num > 0),
              sl_zero_pct   = round(100 * mean(sand_lance_catch_num == 0)),
              .groups = "drop")))


## ---------------------------------------------------------------------------
## 7b. Validity flag
## ---------------------------------------------------------------------------
## A tow that caught NOTHING AT ALL -- absent from the full catch table, not
## merely missing our three species -- is treated as a failed tow rather than a
## genuine zero. 18 such tows exist, and 17 of them independently carry a bad
## condition code (SHG > 136), so gear failure is much the better explanation
## than empty water. Left in, they would count as sand lance absences and bias
## occurrence downward.
##
## Why not a condition-code screen instead. The obvious alternatives are far
## broader and badly imbalanced across the 2009 vessel change, which would put
## a step in the series exactly where the gear change already sits:
##
##   screen           removed   Albatross   Bigelow
##   SHG > 136        112 (11%)     7%        18%     mostly tows that fished fine
##   GEARCOND > 1     235 (23%)    19%        31%     removes a quarter of the data
##   towdur < 10       41 (4%)      0%        10%     catches only 9 of the 18
##   caught nothing    18 (1.8%)  1.2%       3.1%     <- used here
##
## NOTE this conditions on the outcome, which is normally unsafe. It is
## defensible only because the condition codes corroborate the failure
## independently. Had those 18 tows carried clean codes they would stay in as
## genuine zeros.
##
## Flags, not a filter: nothing is dropped here. Downstream code filters on
## `tow_valid` explicitly so the choice stays visible and can be tested both
## ways.

tows$caught_nothing <- !(tows$tow_key %in% all_cat_keys)
tows$tow_valid      <- !tows$caught_nothing

cat("\nvalidity flag (nothing dropped -- filter on tow_valid downstream):\n")
print(as.data.frame(
  tows %>% group_by(season) %>%
    summarise(tows = n(),
              caught_nothing = sum(caught_nothing),
              valid = sum(tow_valid),
              .groups = "drop")))

cat("\neffect on sand lance occurrence:\n")
cat("  all tows  :", sum(tows$sand_lance_catch_num > 0), "positive of",
    nrow(tows), "=",
    paste0(round(100 * mean(tows$sand_lance_catch_num > 0), 1), "%\n"))
cat("  valid only:", sum(tows$sand_lance_catch_num > 0 & tows$tow_valid),
    "positive of", sum(tows$tow_valid), "=",
    paste0(round(100 * mean(tows$sand_lance_catch_num[tows$tow_valid] > 0), 1), "%\n"))
cat("  (small, as expected -- none of the 18 caught sand lance, so this only\n")
cat("   shrinks the denominator. It is a principled tidy-up, not a big change.)\n")


## ---------------------------------------------------------------------------
## 8. Write the prepared tow-with-catch table
## ---------------------------------------------------------------------------

prepared_dir <- "data/sand_lance/prepared"
if (!dir.exists(prepared_dir)) dir.create(prepared_dir, recursive = TRUE)

out_path <- file.path(prepared_dir, "svsta_tows_with_catch.csv")
write.csv(tows, out_path, row.names = FALSE)
cat("\nwrote ", out_path, " (", nrow(tows), " rows x ", ncol(tows), " cols)\n", sep = "")
