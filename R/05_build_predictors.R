## 05_build_predictors.R   (step 05 of run_sandlance.R)
##
## PURPOSE
## -------
## Reduce every candidate explanatory dataset to one value per year, in the
## window its mechanism dictates, and apply each indicator's lag. Every later
## step (data availability, the screen, the hypothesis test) reads the tables
## this writes, so there is one build of each predictor.
##
## RUN ORDER: after R/01_load_svsta.R, R/02_load_svcat.R, R/03_mwra/run_mwra.R and
## R/04_cpr/run_cpr.R. Reads files only; it fits nothing.
##
## OUTPUTS (data/predictors/)
##   predictors_annual_native.csv  one row per year, one column per indicator,
##                                 no lag applied
##   predictor_lag_map.csv         one row per indicator: family, hypothesis,
##                                 grain, lag
##   predictors_lagged.csv         one row per response year, one column per
##                                 indicator, the value after its lag with
##                                 lags 3 and 4 averaged (Suca et al. 2021).
##                                 For reference; later steps read the two
##                                 tables below.
##   predictors_lagged_lag3_with_response.csv
##   predictors_lagged_lag4_with_response.csv
##                                 the two lag rules (lag 3 alone, lag 4
##                                 alone): one row per
##                                 year with the response beside the lagged
##                                 predictors -- bank tows, bank tows with sand
##                                 lance, how many of each recorded bottom
##                                 temperature, and the vessel era. A year with
##                                 no bank tow has 0.
##   station_obs_per_year.csv      WBTS and CMTS observations per year in DOY
##                                 1-175 with a valid Calanus Index (a
##                                 t8). A record of what the sentinel GAMs were
##                                 fitted to; the indices are section 9b)
##
## Straight-line and sectioned. Each block prints what it found.

library(data.table)


## ===========================================================================
## 0. Setup -- paths and the locked choices this script assumes
## ===========================================================================

out_dir <- "data/predictors"
if (!dir.exists(out_dir)) dir.create(out_dir, recursive = TRUE)

TOWS_CSV     <- "data/sand_lance/prepared/svsta_tows_with_catch.csv"     # R/02_load_svcat.R
BACKWARD_CSV <- "inputs/particle_tracking/Backwards_ParticleTrackingConnectivityNormalized.csv"
FORWARD_CSV  <- "inputs/particle_tracking/Forward_ParticleTrackingConnectivityNormalized.csv"
SAT_CSV      <- "inputs/data_products/satellite_daily.csv"
DFO_CSV      <- "inputs/data_products/DFO_biomass_summary.csv"
MWRA_CSV     <- "data/environmental/mwra/prepared/MWRA_F22_index_annual.csv"  # R/03_mwra/run_mwra.R
CPR_CSV      <- "data/environmental/cpr/prepared/CPR_WGoM_index_annual.csv"   # R/04_cpr/run_cpr.R
WBTS_CSV     <- "inputs/data_products/WBTS_prepared_enriched.csv"
CMTS_CSV     <- "inputs/data_products/CMTS_prepared_enriched.csv"
SENT_ANOM_CSV <- "inputs/data_products/sentinel_anomalies_long.csv"
SENT_BASE_CSV <- "inputs/data_products/sentinel_baselines.csv"

for (f in c(TOWS_CSV, BACKWARD_CSV, FORWARD_CSV, SAT_CSV, DFO_CSV, MWRA_CSV, CPR_CSV,
            WBTS_CSV, CMTS_CSV, SENT_ANOM_CSV, SENT_BASE_CSV)) {
  if (!file.exists(f)) stop("missing input: ", f)
}

## Drift durations, locked per source from the transit-time peak in the
## connectivity climatology (06 section 7 regenerates the evidence).
##   backward  S36  DD = 10 d   (conn peaks at 10 d)
##   backward  S40  DD = 30 d   (still rising at 30 d, the maximum available)
##   forward   F22  DD = 15 d   (conn peaks at 15 d)
##   forward   WBTS/CMTS DD = 45 d (still rising at 45 d, maximum available)
DD_S36 <- 10L; DD_S40 <- 30L; DD_F22 <- 15L; DD_STN <- 45L


## ===========================================================================
## 1. Tows -- the bank tows, for bottom temperature
## ===========================================================================
## Bottom temperature is taken on the bank tows themselves (the response set:
## spring, valid, start or end within 2 km of the 40 m bank polygon).

tows <- fread(TOWS_CSV)
cat("\n--- tows ---\n")
cat("tows read                         :", nrow(tows), "\n")

bank_spring <- tows[tow_valid == TRUE & season == "spring" & bank_2km == TRUE]
cat("valid spring bank tows (response) :", nrow(bank_spring),
    "  with BOTTEMP:", sum(!is.na(bank_spring$BOTTEMP)), "\n")


## ===========================================================================
## 2. Satellite: winter SST at SBNMS
## ===========================================================================
## Winter SST stands in for Suca's warm-slope-water term, which he described as
## "an estimate of winter thermal conditions for sand lance" and entered
## UNLAGGED -- the winter immediately preceding the spring survey. Mechanism is
## metabolic cost at the annual energy minimum (lowest lipid reserves in winter).
## Dec-Mar chosen over Oct-Jan: the four candidate windows correlate 0.87-0.99
## with each other, so they are the same signal, but Oct-Jan carries the
## strongest trend with year (r 0.67 vs 0.47) and so collides hardest with era.

sat <- fread(SAT_CSV)
## dates are ISO ("1998-01-01"), so pull the month by position -- much faster
## than as.Date()/format() on ~400k rows, and unambiguous given the format.
sat[, month := as.integer(substr(date, 6, 7))]

## winter year t = Dec(t-1) + Jan/Feb/Mar(t)
sat[, winter_year := ifelse(month == 12, year + 1L, year)]

sst_winter <- sat[polygon_id == "SBNMS" & variable == "sst" &
                    month %in% c(12L, 1L, 2L, 3L) & !is.na(value_mean),
                  .(sst_wint_SBNMS = mean(value_mean), n = .N), by = .(year = winter_year)]
## Dec-Mar is 121 days and the SST record is complete daily, so a full winter
## has ~121 observations. Requiring 110 drops the leading edge year (1982 has
## Jan-Mar only, since the record starts 1982-01-01 and has no preceding Dec).
cat("\n--- satellite ---\n")
cat("winter SST years before the 110-day rule:", nrow(sst_winter))
sst_winter <- sst_winter[n >= 110][, n := NULL]
cat("  after:", nrow(sst_winter), "\n")

## Spring chlorophyll (at SBNMS and in strata 36 and 40) is not built.
## Production reaches sand lance only
## through the copepods it feeds, and those copepods are measured directly (CPR,
## MWRA F22, DFO biomass). The link is possible but unlikely to show through
## that many steps, so it is not pursued at this time.

cat("winter SST (Dec-Mar, SBNMS):", min(sst_winter$year), "-", max(sst_winter$year),
    " n =", nrow(sst_winter), "\n")


## ===========================================================================
## 3. DFO Calanus biomass, Feb-May, upstream strata
## ===========================================================================
## Monthly product, 1999-2024. SBNMS-local biomass is deliberately EXCLUDED
## from supply terms: it sits on the causal path supply -> local stock ->
## response, so including it blocks the effect we are trying to measure (the
## same mediator rule the Grand Manan Basin study applies to its basin biomass).

dfo <- fread(DFO_CSV)
bio_spring <- dfo[polygon %in% c("ecomon_36", "ecomon_40") & month %in% 2:5,
                  .(value = mean(mean_cfin_0_80)), by = .(year = fYear, polygon)]
bio_wide <- dcast(bio_spring, year ~ polygon, value.var = "value")
setnames(bio_wide, c("ecomon_36", "ecomon_40"), c("bio_EM36", "bio_EM40"))

cat("\n--- DFO Calanus (Feb-May, 0-80 m) ---\n")
cat("years:", min(bio_wide$year), "-", max(bio_wide$year), " n =", nrow(bio_wide), "\n")


## ===========================================================================
## 4. Connectivity, backward arm, and supply
## ===========================================================================
## Backward release from SBNMS: the release day tau IS the arrival at SBNMS,
## and the source variable is looked up at tau - DD. Full available release
## window (Mar 2 - Jun 30) is used, which makes both strata ARRIVAL-ALIGNED by
## construction; source occupancy then differs between them because transit
## times differ, which is physically correct.
##   S36 at DD 10 -> source occupancy Feb 20 - Jun 20
##   S40 at DD 30 -> source occupancy Jan 31 - May 31

cb <- fread(BACKWARD_CSV, check.names = FALSE)
cb <- cb[depth == "15m"]

b36 <- cb[Release == "10 days", .(year = Year, doy = DOY, conn = Strata_36)]
b40 <- cb[Release == "30 days", .(year = Year, doy = DOY, conn = Strata_40)]

## attach the source-side biomass at tau - DD (month resolution, since DFO is
## monthly), then form the three annual scalars:
##   conn_yr  = mean_tau conn(tau)
##   bio_yr   = mean_tau var(tau - DD)
##   accum_yr = mean_tau [ var(tau - DD) x conn(tau) ]      <- the supply term
bio_lookup <- dfo[polygon %in% c("ecomon_36", "ecomon_40"),
                  .(src_year = fYear, src_month = month, polygon, bio = mean_cfin_0_80)]

## Source date = release day minus the drift duration. Written out twice rather
## than looped, so each source's DD is visible on the line that uses it.
b36[, src_date  := as.Date(paste0(year, "-01-01")) + (doy - DD_S36 - 1L)]
b36[, src_year  := as.integer(format(src_date, "%Y"))]
b36[, src_month := as.integer(format(src_date, "%m"))]

b40[, src_date  := as.Date(paste0(year, "-01-01")) + (doy - DD_S40 - 1L)]
b40[, src_year  := as.integer(format(src_date, "%Y"))]
b40[, src_month := as.integer(format(src_date, "%m"))]

## Left joins: every release day is kept; days before the DFO record (1999)
## get no biomass, so those years have connectivity but no supply.
cat("\n--- connectivity, backward (SBNMS release, 15 m) ---\n")
cat("release days S36:", nrow(b36), " S40:", nrow(b40))
b36 <- merge(b36, bio_lookup[polygon == "ecomon_36"], by = c("src_year", "src_month"),
             all.x = TRUE)
b40 <- merge(b40, bio_lookup[polygon == "ecomon_40"], by = c("src_year", "src_month"),
             all.x = TRUE)
cat("  after the biomass join S36:", nrow(b36), " S40:", nrow(b40),
    "(with biomass:", sum(!is.na(b36$bio)), "and", sum(!is.na(b40$bio)), ")\n")

sup36 <- b36[, .(conn_S36 = mean(conn),
                 accum_S36 = if (all(is.na(bio))) NA_real_ else mean(bio * conn, na.rm = TRUE)),
             by = year]
sup40 <- b40[, .(conn_S40 = mean(conn),
                 accum_S40 = if (all(is.na(bio))) NA_real_ else mean(bio * conn, na.rm = TRUE)),
             by = year]

cat("years:", min(sup36$year), "-", max(sup36$year), "\n")
cat("conn_S36 mean", round(mean(sup36$conn_S36), 1), "% CV",
    round(sd(sup36$conn_S36) / mean(sup36$conn_S36), 3), "\n")
cat("conn_S40 mean", round(mean(sup40$conn_S40), 1), "% CV",
    round(sd(sup40$conn_S40) / mean(sup40$conn_S40), 3), "\n")


## ===========================================================================
## 5. Connectivity, forward arm
## ===========================================================================
## Forward release from a station: tau is the SOURCE occupancy and arrival at
## SBNMS is tau + DD. Mirror image of the backward arm.
##
## NOTE, and it matters for how these terms are specified: the station
## zooplankton indices are ANNUAL SCALARS by construction, so
##   mean_tau[index(tau) x conn(tau)] == index_yr x conn_yr
## exactly. The forward arm is a PRODUCT (an interaction), not a within-year
## integral. Call it that. index_yr, conn_yr and their product are three terms
## in an exact algebraic relationship -- enter the product alone, or all three,
## never a mix.


cf <- fread(FORWARD_CSV, check.names = FALSE)
cf <- cf[depth == "15m"]
cf[, station := ifelse(timeseries == "MWRA", Zone, timeseries)]

fwd <- rbind(
  cf[station == "F22"  & Release == "15 days", .(station, year = Year, conn = `Stellwagen Bank`)],
  cf[station == "WBTS" & Release == "45 days", .(station, year = Year, conn = `Stellwagen Bank`)],
  cf[station == "CMTS" & Release == "45 days", .(station, year = Year, conn = `Stellwagen Bank`)]
)
## One value per station and year: the mean over the release days that have a
## value. The forward file misses a few days in some years (F22: 1-6 of 120 in
## 1986, 1989, 1992, 2009 and 2014); a mean that did not skip them would lose
## those years. The missing days are printed as a check; nothing is filtered.
fwd_days <- fwd[, .(n_days    = .N,
                    n_missing = sum(is.na(conn)),
                    conn      = mean(conn, na.rm = TRUE)), by = .(station, year)]

cat("\n--- connectivity, forward (station -> SBNMS, 15 m) ---\n")
cat("station-years:", nrow(fwd_days), " with missing release days:",
    sum(fwd_days$n_missing > 0), "\n")
print(fwd_days[n_missing > 0, .(station, year, n_days, n_missing)])

fwd_yr <- dcast(fwd_days, year ~ station, value.var = "conn")
setnames(fwd_yr, setdiff(names(fwd_yr), "year"),
         paste0("conn_", setdiff(names(fwd_yr), "year")))

print(fwd[, .(mean_pct = round(mean(conn, na.rm = TRUE), 2),
              CV = round(sd(conn, na.rm = TRUE) / mean(conn, na.rm = TRUE), 2)), by = station])


## ===========================================================================
## 6. MWRA F22
## ===========================================================================
## Large copepod (Centropages + Pseudocalanus + Calanus), growth season
## DOY 30-204, DOY anomaly on the sqrt scale, built by R/03_mwra/. The only
## station index carrying genuine interannual variation -- WBTS and CMTS are
## trend-like by construction (lag-1 autocorrelation 0.78 and 0.82).

mwra <- fread(MWRA_CSV)
mwra_yr <- mwra[station == "F22", .(year, mwra_F22 = large_cop_anom, thin)]

cat("\n--- MWRA F22 ---\n")
cat("years:", min(mwra_yr$year), "-", max(mwra_yr$year), " n =", nrow(mwra_yr),
    " thin years:", paste(mwra_yr$year[mwra_yr$thin], collapse = ", "), "\n")


## ===========================================================================
## 7. WBTS / CMTS sentinel: observations per year
## ===========================================================================
## The stations enter the model as indices (section 9b). This counts the
## observations with a valid Calanus Index in DOY 1-175, a record of what the
## sentinel GAMs were fitted to. Counts are kept out of the predictor tables,
## so they never enter a correlation or a z-score as if they were an index.

wb <- fread(WBTS_CSV); cm <- fread(CMTS_CSV)
stn_obs <- rbind(
  wb[day_of_year >= 1 & day_of_year <= 175 & !is.na(CI), .(n_obs = .N), by = year][, station := "WBTS"],
  cm[day_of_year >= 1 & day_of_year <= 175 & !is.na(CI), .(n_obs = .N), by = year][, station := "CMTS"]
)

cat("\n--- WBTS / CMTS observations in DOY 1-175 with valid CI ---\n")
print(stn_obs[, .(years = .N, obs = sum(n_obs),
                  range = paste0(min(year), "-", max(year))), by = station])


## ===========================================================================
## 8. Bottom temperature, from our own tows
## ===========================================================================
## Herring and mackerel (hypothesis B, intra-guild predation) are not tested.
## The only series was their occurrence in the
## same trawl survey as the response, and herring catchability in that survey
## rose in the mid-1980s (probably the trawl doors) and changed again with the
## 2009 vessel, so it would act partly as an era term. Suca et al. (2021) did
## not use the survey catch for this reason: they used a composite herring
## index (Richardson et al. 2014, 1968-2010), which we cannot get, and they
## did not use mackerel at all (transitory in the region, avoids survey gear).

## Bottom temperature (hypothesis G) is a tow-level term, so its coverage is
## counted on the bank tows themselves: a year has it only if a bank tow
## recorded BOTTEMP. The annual mean
## here is for the native-year table and figures; the availability step
## counts the bank tows that carry their own BOTTEMP.
bottemp_yr <- bank_spring[!is.na(BOTTEMP), .(bottemp_spr = mean(BOTTEMP)), by = year]

cat("\n--- bottom temperature (bank tows) ---\n")
cat("years with a bank tow that recorded BOTTEMP:", nrow(bottemp_yr), "\n")


## ===========================================================================
## 9. Gulf of Maine CPR, C. finmarchicus CV-CVI, strata 35 + 36
## ===========================================================================
## Built by R/04_cpr/run_cpr.R, the Grand Manan Basin treatment of the WSS
## CPR: year as a factor + cyclic seasonal smooth + day/night, Tweedie, level
## read at day 105 at night, LOG scale (cfin_gam_night_log). Area: EcoMon
## strata 35 and 36, with samples inside the sanctuary counted as 36, so this
## is mainly a Stellwagen-local Calanus field ("local prey"), not an upstream
## one. Hypothesis A: the prey the parents feed on, lagged 3 and 4 years.
##
## THE YEAR IS A BIOLOGICAL YEAR: index year y = samples from Aug y-1 to Jul y.
## It is joined to the other predictors on that year, so the 3-4 year lag
## counts from it.
##
## Coverage: 1961-2013 with 1975-77 missing. From 2014 the CPR route runs east
## from Casco Bay and never reaches strata 35-36. Few-sample years (1-3
## samples) and the half-year 1961 are kept, as in GMB; the drop-one-year rule
## of the screen is what guards against them.

cpr <- fread(CPR_CSV)
cpr_yr <- cpr[!is.na(cfin_gam_night_log),
              .(year = bio_year, cpr_cfin_WGoM = cfin_gam_night_log, few_samples, partial_year)]

cat("\n--- CPR strata 35 + 36 (biological year) ---\n")
cat("years:", min(cpr_yr$year), "-", max(cpr_yr$year), " n =", nrow(cpr_yr),
    " missing inside:", paste(setdiff(min(cpr_yr$year):max(cpr_yr$year), cpr_yr$year), collapse = ", "),
    "\n  few samples (1-3):", paste(cpr_yr$year[cpr_yr$few_samples], collapse = ", "),
    " | half-year:", paste(cpr_yr$year[cpr_yr$partial_year], collapse = ", "), "\n")


## ===========================================================================
## 9b. WBTS and CMTS spring Calanus Index, from the sentinel pipeline
## ===========================================================================
## The sentinel's own spring anomaly, used as it is. One value per year: the sentinel's spring GAM for each station
## (sqrt(CI) ~ s(day of year) + s(year, k = 4)) read at day 110, minus the mean
## of its reference years (WBTS 2004-2010, CMTS 2008-2010), on the natural
## scale (CI, individuals per m2). Years with no samples get the value of the
## GAM's year smooth. Hypothesis A, upstream production, lagged 3 and 4 like
## the other prey terms.
##
## Both spring CI models fail the sentinel's own gate (year term not
## significant), so the sentinel website shows them as Not Available. They are
## used anyway, and that is reported. The gate columns are printed.
##
## Accumulation needs a level, not an anomaly: a negative anomaly times a
## connectivity fraction is not a supply. So accum = (baseline + anomaly), the
## GAM's own level at day 110, times the station's forward connectivity to
## SBNMS (section 5) in the same year, as the backward supply terms are
## biomass times connectivity. Hypothesis E.

anom <- fread(SENT_ANOM_CSV)
base <- fread(SENT_BASE_CSV)
cat("\n--- sentinel spring CI (WBTS, CMTS) ---\n")
cat("anomaly rows read:", nrow(anom), "  baseline rows read:", nrow(base), "\n")

## Spring CI only.
sent_spr <- anom[season == "spring" & variable == "CI",
                 .(station, year, anomaly, model_pass, gate_reason)]
cat("spring CI anomaly rows:", nrow(sent_spr), "\n")
print(sent_spr[, .(years = .N, first = min(year), last = max(year)), by = station])
cat("sentinel gate:\n")
print(sent_spr[, .N, by = .(station, model_pass, gate_reason)])

## Each station's spring CI baseline, joined on station.
base_spr <- base[season == "spring" & variable == "CI",
                 .(station, baseline_mean, reference_start, reference_end)]
print(base_spr)
sent_spr <- merge(sent_spr, base_spr[, .(station, baseline_mean)], by = "station")
cat("after attaching the baseline:", nrow(sent_spr), "rows (none should be lost)\n")
sent_spr[, level := baseline_mean + anomaly]

## The index terms: one column per station.
sent_ci_yr <- dcast(sent_spr, year ~ station, value.var = "anomaly")
setnames(sent_ci_yr, c("WBTS", "CMTS"), c("ci_WBTS", "ci_CMTS"))
cat("index table:", nrow(sent_ci_yr), "years,", min(sent_ci_yr$year), "-", max(sent_ci_yr$year), "\n")

## The accumulation terms: inner join with the forward connectivity of the
## same station and year (section 5), so a year has a value only where both
## exist (connectivity ends in 2016).
fwd_stn <- fwd_days[station %in% c("WBTS", "CMTS"), .(station, year, conn)]
sent_acc <- merge(sent_spr[, .(station, year, level)], fwd_stn, by = c("station", "year"))
cat("index years x forward connectivity years, inner join:", nrow(sent_acc), "station-years\n")
sent_acc[, accum := level * conn]
sent_acc_yr <- dcast(sent_acc, year ~ station, value.var = "accum")
setnames(sent_acc_yr, c("WBTS", "CMTS"), c("accum_WBTS", "accum_CMTS"))
cat("accumulation table:", nrow(sent_acc_yr), "years,", min(sent_acc_yr$year), "-", max(sent_acc_yr$year), "\n")


## ===========================================================================
## 10. One table of every annual predictor on its native years
## ===========================================================================
## Full outer joins on year, one source at a time, so every year any source
## covers is kept. The row count after each join is the number of distinct
## years seen so far.

cat("\n--- assembling the native-year table (full joins on year) ---\n")
pred_yr <- sst_winter
cat("winter SST              :", nrow(pred_yr), "years\n")
pred_yr <- merge(pred_yr, bio_wide, by = "year", all = TRUE)
cat("+ DFO biomass           :", nrow(pred_yr), "\n")
pred_yr <- merge(pred_yr, sup36, by = "year", all = TRUE)
cat("+ backward S36 + supply :", nrow(pred_yr), "\n")
pred_yr <- merge(pred_yr, sup40, by = "year", all = TRUE)
cat("+ backward S40 + supply :", nrow(pred_yr), "\n")
pred_yr <- merge(pred_yr, fwd_yr, by = "year", all = TRUE)
cat("+ forward connectivity  :", nrow(pred_yr), "\n")
pred_yr <- merge(pred_yr, mwra_yr[, .(year, mwra_F22)], by = "year", all = TRUE)
cat("+ MWRA F22              :", nrow(pred_yr), "\n")
pred_yr <- merge(pred_yr, cpr_yr[, .(year, cpr_cfin_WGoM)], by = "year", all = TRUE)
cat("+ CPR                   :", nrow(pred_yr), "\n")
pred_yr <- merge(pred_yr, sent_ci_yr, by = "year", all = TRUE)
cat("+ WBTS, CMTS index      :", nrow(pred_yr), "\n")
pred_yr <- merge(pred_yr, sent_acc_yr, by = "year", all = TRUE)
cat("+ WBTS, CMTS accum      :", nrow(pred_yr), "\n")
pred_yr <- merge(pred_yr, bottemp_yr, by = "year", all = TRUE)
cat("+ bottom temperature    :", nrow(pred_yr), " years,",
    min(pred_yr$year), "-", max(pred_yr$year), "\n")
setorder(pred_yr, year)


## ===========================================================================
## 11. The lag map -- one row per indicator
## ===========================================================================
## Mechanism -> lag. Anything standing in for Calanus gets Suca's parental-
## condition lag (3 and 4): survey fish are age 2-3, and their parents fed the
## year before spawning. Later steps fit lag 3 and lag 4 separately. Connectivity inherits it because it
## weights the same prey delivery. Winter SST is UNLAGGED (Suca's own choice, and
## his cross-correlation found only lag 0 significant). Bottom temperature is
## measured at the tow, so also lag 0. Suca deliberately did NOT scan lags.
##
## Hypothesis letters:
##   A  parental condition (the prey the parents ate)
##   E  advective supply (transport, and prey weighted by transport)
##   F  overwinter thermal cost (winter SST)
##   G  behavioural threshold (bottom temperature at the tow)
## Not built: spring chlorophyll (section 2) and B, intra-guild predation by
## herring and mackerel (section 8).
##
## WBTS and CMTS enter as indices (ci_*, upstream prey) and accumulation
## (accum_*, supply; section 9b).
##
## Row order is deliberate and is what the figures inherit: the CONNECTIVITY
## terms (conn_*) are one block and the SUPPLY terms (accum_* = biomass x
## connectivity) a separate block after them. conn_* is transport alone,
## accum_* is transport weighting a prey field.

lag_map <- data.table(
  variable = c(# --- local, unlagged ---
               "sst_wint_SBNMS", "bottemp_spr",
               # --- upstream prey field: DFO biomass, sentinel stations ---
               "bio_EM36", "bio_EM40", "ci_WBTS", "ci_CMTS",
               # --- local prey field: CPR strata 35 + 36 with the sanctuary ---
               "cpr_cfin_WGoM",
               # --- station prey field ---
               "mwra_F22",
               # --- CONNECTIVITY: transport alone, no prey term ---
               "conn_S36", "conn_S40", "conn_F22", "conn_WBTS", "conn_CMTS",
               # --- SUPPLY: prey field weighted by transport ---
               "accum_S36", "accum_S40", "accum_WBTS", "accum_CMTS"),
  family   = c("local thermal", "local thermal",
               "upstream prey", "upstream prey", "upstream prey", "upstream prey",
               "local prey",
               "station prey",
               "connectivity", "connectivity", "connectivity", "connectivity",
               "connectivity",
               "supply (prey x conn)", "supply (prey x conn)",
               "supply (prey x conn)", "supply (prey x conn)"),
  hypothesis = c("F", "G",
                 "A", "A", "A", "A",
                 "A",
                 "A",
                 "E", "E", "E", "E", "E",
                 "E", "E", "E", "E"),
  grain    = c("year", "tow",
               "year", "year", "year", "year",
               "year",
               "year",
               "year", "year", "year", "year", "year",
               "year", "year", "year", "year"),
  ## one entry per variable above: local (2), upstream prey (4), CPR (1),
  ## MWRA (1), connectivity (5), supply (4) = 17
  lag_lo   = c(0L, 0L,  3L, 3L, 3L, 3L,  3L,  3L,  3L, 3L, 3L, 3L, 3L,  3L, 3L, 3L, 3L),
  lag_hi   = c(0L, 0L,  4L, 4L, 4L, 4L,  4L,  4L,  4L, 4L, 4L, 4L, 4L,  4L, 4L, 4L, 4L)
)

## Every predictor column must have exactly one lag_map row, and the reverse.
pred_cols <- setdiff(names(pred_yr), "year")
if (!setequal(pred_cols, lag_map$variable) || anyDuplicated(lag_map$variable)) {
  stop("lag_map and the predictor table do not match.\n  in the table only: ",
       paste(setdiff(pred_cols, lag_map$variable), collapse = ", "),
       "\n  in lag_map only: ", paste(setdiff(lag_map$variable, pred_cols), collapse = ", "))
}
cat("\nlag_map:", nrow(lag_map), "indicators, matching the", length(pred_cols),
    "predictor columns\n")


## ===========================================================================
## 12. Apply each indicator's lag
## ===========================================================================
## The rule (unchanged from 06): the value at response year y is the mean of
## the source values at y - lag_lo and y - lag_hi, and BOTH must exist. For an
## unlagged indicator (lag 0 and 0) the two are the same year, so the value is
## the source value itself.
##
## Done as joins rather than a loop: each source value is placed at the
## response year it reaches by the shorter lag and by the longer lag, and an
## inner join on (indicator, response year) keeps only the response years that
## both lags reach.

native_long <- melt(pred_yr, id.vars = "year", variable.name = "variable",
                    value.name = "value", variable.factor = FALSE)
cat("\n--- lagging ---\n")
cat("native year x indicator rows           :", nrow(native_long))
native_long <- native_long[!is.na(value)]
cat("  with a value:", nrow(native_long), "\n")

native_long <- merge(native_long, lag_map[, .(variable, lag_lo, lag_hi)], by = "variable")
cat("after attaching each indicator's lag   :", nrow(native_long), "(no rows should be lost)\n")

at_lag_lo <- native_long[, .(variable, response_year = year + lag_lo, value_lo = value)]
at_lag_hi <- native_long[, .(variable, response_year = year + lag_hi, value_hi = value)]

lagged_long <- merge(at_lag_lo, at_lag_hi, by = c("variable", "response_year"))
lagged_long[, value := (value_lo + value_hi) / 2]
cat("response year x indicator, both lags   :", nrow(lagged_long), "\n")

pred_lagged <- dcast(lagged_long, response_year ~ variable, value.var = "value")
setcolorder(pred_lagged, c("response_year", lag_map$variable))
cat("lagged table:", nrow(pred_lagged), "response years,",
    min(pred_lagged$response_year), "-", max(pred_lagged$response_year), "\n")

## Lag 3 alone and lag 4 alone: the later steps fit lag 3, then lag 4,
## rather than their average. The survey catches
## age-2 and age-3 fish together: lag 3 is when the age-2s' parents fed (and
## the age-3s were larvae), lag 4 when the age-3s' parents fed.
## Every lagged indicator has lag_lo = 3 and lag_hi = 4, and every unlagged
## one 0 and 0, so lag 3 alone is at_lag_lo above and lag 4 alone is
## at_lag_hi, each without the other lag.
pred_lagged_lag3 <- dcast(at_lag_lo, response_year ~ variable, value.var = "value_lo")
setcolorder(pred_lagged_lag3, c("response_year", lag_map$variable))
cat("lag 3 alone :", nrow(pred_lagged_lag3), "response years,",
    min(pred_lagged_lag3$response_year), "-", max(pred_lagged_lag3$response_year), "\n")

pred_lagged_lag4 <- dcast(at_lag_hi, response_year ~ variable, value.var = "value_hi")
setcolorder(pred_lagged_lag4, c("response_year", lag_map$variable))
cat("lag 4 alone :", nrow(pred_lagged_lag4), "response years,",
    min(pred_lagged_lag4$response_year), "-", max(pred_lagged_lag4$response_year), "\n")


## ===========================================================================
## 13. The response per year, beside the lagged predictors
## ===========================================================================
## Many gaps in the predictor tables are years when the survey
## made no bank tow, so the response is shown beside the predictors. One row
## per year from the first to the last year of either table; a year with no
## bank tow has 0 tows. Bottom temperature is a tow-level term, so the tows
## and positive tows that recorded their own BOTTEMP are counted too. Written
## as separate tables so predictors_lagged.csv keeps its shape.

## The response: spring bank tows (section 1), sand lance present or absent.
bank_spring[, sl_present  := sand_lance_catch_num > 0]
bank_spring[, has_bottemp := !is.na(BOTTEMP)]
response_yr <- bank_spring[, .(bank_tows             = .N,
                               bank_positive         = sum(sl_present),
                               bank_tows_bottemp     = sum(has_bottemp),
                               bank_positive_bottemp = sum(sl_present & has_bottemp)),
                           by = .(response_year = year)]
cat("\n--- response beside the lagged predictors ---\n")
cat("years with a bank tow:", nrow(response_yr), " tows:", sum(response_yr$bank_tows),
    " positive:", sum(response_yr$bank_positive),
    " with BOTTEMP:", sum(response_yr$bank_tows_bottemp), "tows,",
    sum(response_yr$bank_positive_bottemp), "positive\n")

## Every year from the earliest to the latest of the three tables.
first_year <- min(response_yr$response_year, pred_lagged_lag3$response_year, pred_lagged_lag4$response_year)
last_year  <- max(response_yr$response_year, pred_lagged_lag3$response_year, pred_lagged_lag4$response_year)
response_full <- data.table(response_year = first_year:last_year)
response_full <- merge(response_full, response_yr, by = "response_year", all.x = TRUE)
cat("all years", first_year, "-", last_year, ":", nrow(response_full), "rows\n")

## A year with no bank tow has no row in response_yr: its counts are 0.
count_cols <- c("bank_tows", "bank_positive", "bank_tows_bottemp", "bank_positive_bottemp")
setnafill(response_full, fill = 0L, cols = count_cols)
cat("years with no bank tow:", sum(response_full$bank_tows == 0), "\n")

## The survey vessel: the Henry B. Bigelow from spring 2009, the Albatross IV
## before (the spring survey starts in 1968; earlier rows have no tows).
response_full[, era := fifelse(response_year >= 2009, "Bigelow (2009 on)", "Albatross IV (before 2009)")]

## The predictors beside it, one sheet per lag rule. Left joins on the full
## year list, so the row count must not change.
lagged_resp_3 <- merge(response_full, pred_lagged_lag3, by = "response_year", all.x = TRUE)
lagged_resp_4 <- merge(response_full, pred_lagged_lag4, by = "response_year", all.x = TRUE)
cat("with lag 3:", nrow(lagged_resp_3), "rows | with lag 4:",
    nrow(lagged_resp_4), "rows (both should be", nrow(response_full), ")\n")


## ===========================================================================
## 14. Write
## ===========================================================================

fwrite(pred_yr,     file.path(out_dir, "predictors_annual_native.csv"))
fwrite(lag_map,     file.path(out_dir, "predictor_lag_map.csv"))
fwrite(pred_lagged, file.path(out_dir, "predictors_lagged.csv"))
fwrite(lagged_resp_3, file.path(out_dir, "predictors_lagged_lag3_with_response.csv"))
fwrite(lagged_resp_4, file.path(out_dir, "predictors_lagged_lag4_with_response.csv"))
fwrite(stn_obs,     file.path(out_dir, "station_obs_per_year.csv"))

cat("\nwrote to", out_dir, ":\n",
    " predictors_annual_native.csv (", nrow(pred_yr), "years x", length(pred_cols), "indicators )\n",
    " predictor_lag_map.csv        (", nrow(lag_map), "indicators )\n",
    " predictors_lagged.csv        (", nrow(pred_lagged), "response years )\n",
    " predictors_lagged_lag3_with_response.csv (", nrow(lagged_resp_3), "years, lag 3 )\n",
    " predictors_lagged_lag4_with_response.csv (", nrow(lagged_resp_4), "years, lag 4 )\n",
    " station_obs_per_year.csv     (", nrow(stn_obs), "station-years )\n")
