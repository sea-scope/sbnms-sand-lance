## 06_data_availability.R   (step 06 of run_sandlance.R)
##
## PURPOSE
## -------
## What the response can support, before any model is written: for each
## indicator, after its lag, which spring bank response years it reaches, how
## many tows and how many tows with sand lance those years hold, and how they
## split across the 2009 vessel change. Then the same counts per hypothesis,
## for every pair of indicators, and for the two periods of the model
## comparison (layer B, step 08).
##
## Every count is made twice, once per lag rule of the hypothesis test: lag 3
## and lag 4. Winter SST and bottom temperature are unlagged,
## so they are the same under both.
##
## Fits nothing. It counts, tabulates and draws.
##
## RUN ORDER: after R/05_build_predictors.R.
##
## INPUTS
##   data/sand_lance/prepared/svsta_tows_with_catch.csv   (R/02_load_svcat.R)
##   data/predictors/*.csv                                (R/05_build_predictors.R)
##
## OUTPUTS
##   summaries/availability/availability_by_indicator.csv
##   summaries/availability/availability_by_hypothesis.csv
##   summaries/availability/availability_pairs.csv
##   summaries/availability/availability_periods.csv
##   plots/availability/availability_lagged.png
##   plots/availability/availability_native.png
##   plots/availability/availability_pairs.png
##
## Straight-line and sectioned. Each block prints what it found.

library(data.table)
library(ggplot2)


## ===========================================================================
## 0. Setup
## ===========================================================================

out_plots <- "plots/availability"
out_tabs  <- "summaries/availability"
for (d in c(out_plots, out_tabs)) if (!dir.exists(d)) dir.create(d, recursive = TRUE)

TOWS_CSV     <- "data/sand_lance/prepared/svsta_tows_with_catch.csv"
NATIVE_CSV   <- "data/predictors/predictors_annual_native.csv"
LAG_MAP_CSV  <- "data/predictors/predictor_lag_map.csv"
LAG3_CSV     <- "data/predictors/predictors_lagged_lag3_with_response.csv"
LAG4_CSV     <- "data/predictors/predictors_lagged_lag4_with_response.csv"
STN_OBS_CSV  <- "data/predictors/station_obs_per_year.csv"

for (f in c(TOWS_CSV, NATIVE_CSV, LAG_MAP_CSV, LAG3_CSV, LAG4_CSV, STN_OBS_CSV)) {
  if (!file.exists(f)) stop("missing input: ", f, "  (run R/05_build_predictors.R first)")
}

GEAR_YEAR <- 2009      # Albatross IV -> Henry B. Bigelow

theme_r <- theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(),
        strip.background = element_rect(fill = "grey95", colour = NA),
        strip.text       = element_text(face = "bold", size = 9),
        plot.title       = element_text(face = "bold"))

## The indicator-family palette of 06, so the figures read the same.
FAMILY_COLS <- c(
  "RESPONSE"                 = "grey25",
  "local thermal"            = "#B4654A",
  "upstream prey"            = "#5B8C5A",
  "local prey"               = "#4A9C8C",   # CPR strata 35 + 36, sanctuary included
  "station prey"             = "#8FBC8F",
  "station prey, sampled"    = "#DCEADC",   # WBTS/CMTS years with spring samples (native figure)
  "connectivity"             = "#3E7CB1",
  "supply (prey x conn)"     = "#2F4858"
)


## ===========================================================================
## 1. The response: spring bank tows
## ===========================================================================
## Spring, valid tows starting or ending within 2 km of the 40 m bank polygon
## One row per tow. `has_bottemp` is kept because bottom temperature
## is a tow-level indicator: a tow can only use it if that tow recorded it.

tows <- fread(TOWS_CSV)
cat("\n--- response ---\n")
cat("tows read          :", nrow(tows), "\n")

bank <- tows[tow_valid == TRUE & season == "spring" & bank_2km == TRUE,
             .(tow_key, year,
               sl_present  = sand_lance_catch_num > 0,
               has_bottemp = !is.na(BOTTEMP))]
cat("spring bank tows   :", nrow(bank), " positive:", sum(bank$sl_present),
    " years:", uniqueN(bank$year), "\n")
cat("  before 2009      :", sum(bank$year < GEAR_YEAR), "tows,",
    sum(bank$sl_present & bank$year < GEAR_YEAR), "positive,",
    uniqueN(bank$year[bank$year < GEAR_YEAR]), "years\n")
cat("  2009 on          :", sum(bank$year >= GEAR_YEAR), "tows,",
    sum(bank$sl_present & bank$year >= GEAR_YEAR), "positive,",
    uniqueN(bank$year[bank$year >= GEAR_YEAR]), "years\n")

response_years <- sort(unique(bank$year))


## ===========================================================================
## 2. The predictor tables, at lag 3 and at lag 4
## ===========================================================================
## Step 05 writes one sheet per lag rule, the predictors beside the response
## per year. Only the predictor columns are taken here: the response is
## counted from the tows themselves (section 1). The two sheets are stacked
## with a `lag_rule` column, so every count below is made per lag rule.

lag_map <- fread(LAG_MAP_CSV)
pred_yr <- fread(NATIVE_CSV)
stn_obs <- fread(STN_OBS_CSV)
lag3    <- fread(LAG3_CSV)
lag4    <- fread(LAG4_CSV)

pred_cols <- c("response_year", lag_map$variable)
lag3_long <- melt(lag3[, ..pred_cols], id.vars = "response_year", variable.name = "variable",
                  value.name = "value", variable.factor = FALSE)
lag3_long[, lag_rule := "lag 3"]
lag4_long <- melt(lag4[, ..pred_cols], id.vars = "response_year", variable.name = "variable",
                  value.name = "value", variable.factor = FALSE)
lag4_long[, lag_rule := "lag 4"]

lagged_long <- rbind(lag3_long, lag4_long, use.names = TRUE)
cat("\n--- predictors ---\n")
cat("indicators in the lag map                       :", nrow(lag_map), "\n")
cat("lag rule x response year x indicator rows       :", nrow(lagged_long))
lagged_long <- lagged_long[!is.na(value)]
cat("  with a value after the lag:", nrow(lagged_long), "\n")


## ===========================================================================
## 3. Per indicator: the bank tows each one reaches
## ===========================================================================
## Join each indicator's response years to the bank tows of those years. The
## result has one row per lag rule x tow x indicator the tow can use. For
## bottom temperature, a tow is kept only if it recorded BOTTEMP itself.

tow_use <- merge(lagged_long[, .(lag_rule, variable, year = response_year)], bank,
                 by = "year", allow.cartesian = TRUE)
cat("\n--- tows reached ---\n")
cat("lag rule x indicator x tow rows after joining to the bank tows :", nrow(tow_use), "\n")
tow_use <- tow_use[!(variable == "bottemp_spr" & has_bottemp == FALSE)]
cat("  after dropping bank tows without their own BOTTEMP           :", nrow(tow_use), "\n")

tow_use <- merge(tow_use, lag_map[, .(variable, family, hypothesis)], by = "variable")
cat("rows after attaching family and hypothesis                     :", nrow(tow_use), "\n")

coverage_counts <- tow_use[, .(
  years           = uniqueN(year),
  tows            = .N,
  positives       = sum(sl_present),
  years_pre2009   = uniqueN(year[year < GEAR_YEAR]),
  tows_pre2009    = sum(year < GEAR_YEAR),
  pos_pre2009     = sum(sl_present & year < GEAR_YEAR),
  years_2009on    = uniqueN(year[year >= GEAR_YEAR]),
  tows_2009on     = sum(year >= GEAR_YEAR),
  pos_2009on      = sum(sl_present & year >= GEAR_YEAR),
  first_resp_year = min(year),
  last_resp_year  = max(year)), by = .(lag_rule, variable)]

## Native coverage, before any lag: span, number of years, interior gaps.
native_long <- melt(pred_yr, id.vars = "year", variable.name = "variable",
                    value.name = "value", variable.factor = FALSE)[!is.na(value)]
native_span <- native_long[, .(
  native_years = paste0(min(year), "-", max(year)),
  n_native     = .N,
  native_gaps  = paste(setdiff(seq(min(year), max(year)), year), collapse = ",")),
  by = variable]

## One row per indicator and lag rule, in lag-map order. The lag column is the
## lag actually applied: 0 for the thermal terms, else the rule's lag.
rows_lag3 <- lag_map[, .(lag_rule = "lag 3", variable, family, hypothesis, grain,
                         lag = ifelse(lag_lo == 0, 0L, 3L))]
rows_lag4 <- lag_map[, .(lag_rule = "lag 4", variable, family, hypothesis, grain,
                         lag = ifelse(lag_hi == 0, 0L, 4L))]
indicator_rows <- rbind(rows_lag3, rows_lag4, use.names = TRUE)

by_indicator <- merge(indicator_rows, native_span, by = "variable", all.x = TRUE)
by_indicator <- merge(by_indicator, coverage_counts, by = c("lag_rule", "variable"), all.x = TRUE)
count_cols <- c("years", "tows", "positives", "years_pre2009", "tows_pre2009", "pos_pre2009",
                "years_2009on", "tows_2009on", "pos_2009on")
setnafill(by_indicator, fill = 0L, cols = count_cols)
by_indicator[, var_order := match(variable, lag_map$variable)]
setorder(by_indicator, lag_rule, var_order)
by_indicator[, var_order := NULL]

cat("\n--- coverage per indicator (spring bank tows reached after the lag) ---\n")
print(by_indicator[, .(lag_rule, variable, hyp = hypothesis, lag, native_years, years, tows, positives,
                       pre2009 = paste0(years_pre2009, "/", tows_pre2009, "/", pos_pre2009),
                       from2009 = paste0(years_2009on, "/", tows_2009on, "/", pos_2009on))],
      row.names = FALSE)
cat("(pre2009 and from2009 = years / tows / positive tows)\n")
cat("\nnative gaps (interior missing years):\n")
print(by_indicator[lag_rule == "lag 3" & native_gaps != "", .(variable, native_years, native_gaps)],
      row.names = FALSE)
cat("(ci_WBTS and ci_CMTS have a value every year: the sentinel GAM fills the years without samples)\n")


## ===========================================================================
## 4. Per hypothesis: tows reached by any of its indicators, and by all
## ===========================================================================
## "Any" is how much of the response the hypothesis can speak to at all.
## "All" is the common ground on which its indicators can be compared on the
## same tows. The last row per lag rule is every indicator at once.

n_per_hyp <- lag_map[, .(n_indicators = .N), by = hypothesis]
tows_per_hyp <- tow_use[, .(n_present = uniqueN(variable)),
                        by = .(lag_rule, hypothesis, tow_key, year, sl_present)]
tows_per_hyp <- merge(tows_per_hyp, n_per_hyp, by = "hypothesis")

hyp_any <- tows_per_hyp[, .(years_any = uniqueN(year), tows_any = .N,
                            pos_any = sum(sl_present),
                            pos_any_pre2009 = sum(sl_present & year < GEAR_YEAR)),
                        by = .(lag_rule, hypothesis)]
hyp_all <- tows_per_hyp[n_present == n_indicators,
                        .(years_all = uniqueN(year), tows_all = .N,
                          pos_all = sum(sl_present),
                          pos_all_pre2009 = sum(sl_present & year < GEAR_YEAR)),
                        by = .(lag_rule, hypothesis)]

by_hypothesis <- merge(hyp_any, n_per_hyp, by = "hypothesis")
by_hypothesis <- merge(by_hypothesis, hyp_all, by = c("lag_rule", "hypothesis"), all.x = TRUE)

## every indicator at once, per lag rule
n_all <- nrow(lag_map)
tows_every <- tow_use[, .(n_present = uniqueN(variable)), by = .(lag_rule, tow_key, year, sl_present)]
tows_every <- tows_every[n_present == n_all]
every_row <- tows_every[, .(hypothesis = "all indicators", n_indicators = n_all,
                            years_all = uniqueN(year), tows_all = .N,
                            pos_all = sum(sl_present),
                            pos_all_pre2009 = sum(sl_present & year < GEAR_YEAR)), by = lag_rule]
by_hypothesis <- rbind(by_hypothesis, every_row, use.names = TRUE, fill = TRUE)
setorder(by_hypothesis, lag_rule, hypothesis)

cat("\n--- coverage per hypothesis ---\n")
print(by_hypothesis, row.names = FALSE)
cat("(an 'all indicators' row is missing for a lag rule if no tow has all", n_all, "indicators)\n")


## ===========================================================================
## 5. Per pair of indicators: the tows both reach
## ===========================================================================
## A model with two indicators can use only the tows where both have a value.
## Self-join the tow table on lag rule and tow: one row per lag rule x tow x
## indicator pair. The diagonal (an indicator with itself) is the indicator
## alone.

pairs_long <- merge(tow_use[, .(lag_rule, tow_key, year, sl_present, v1 = variable)],
                    tow_use[, .(lag_rule, tow_key, v2 = variable)],
                    by = c("lag_rule", "tow_key"), allow.cartesian = TRUE)
cat("\n--- pairs ---\n")
cat("lag rule x tow x indicator-pair rows (both orders, diagonal included):", nrow(pairs_long), "\n")

pairs <- pairs_long[, .(years       = uniqueN(year),
                        tows        = .N,
                        positives   = sum(sl_present),
                        pos_pre2009 = sum(sl_present & year < GEAR_YEAR),
                        pos_2009on  = sum(sl_present & year >= GEAR_YEAR)),
                    by = .(lag_rule, v1, v2)]

## Keep each pair once for the table (v1 before v2 in lag-map order).
pairs[, i1 := match(v1, lag_map$variable)]
pairs[, i2 := match(v2, lag_map$variable)]
pairs_table <- pairs[i1 <= i2]
pairs_table <- merge(pairs_table, lag_map[, .(v1 = variable, hyp1 = hypothesis)], by = "v1")
pairs_table <- merge(pairs_table, lag_map[, .(v2 = variable, hyp2 = hypothesis)], by = "v2")
setorder(pairs_table, lag_rule, i1, i2)
pairs_table <- pairs_table[, .(lag_rule, v1, v2, hyp1, hyp2, years, tows, positives,
                               pos_pre2009, pos_2009on)]
print(pairs_table[, .(distinct_pairs_with_diagonal = .N,
                      pairs_under_10_positive = sum(positives < 10 & v1 != v2),
                      pairs_off_diagonal = sum(v1 != v2)), by = lag_rule], row.names = FALSE)
cat("(pairs with no tow in common are absent)\n")


## ===========================================================================
## 6. The periods of the model comparison (layer B, step 08)
## ===========================================================================
## The tows each period's models can use: bank tows inside the period's years
## that have a value for EVERY term the period's fullest models carry (AICc
## compares models only on the same tows). Era needs no data, so it is not
## listed as a term.
##
##   Period 1, 1983-2016: winter SST, CPR, the five connectivity terms, era.
##             Every combination: 2^8 = 256 models.
##   Period 2, 1983-2008: the same without era: 2^7 = 128 models; the check
##             on period 1.
## A third period (2004-2016, one set per upstream source) is not counted: it
## reached 5 or fewer positive tows per source set (docs/methods.md). The
## source column is kept ("-").

P12_TERMS <- c("sst_wint_SBNMS", "cpr_cfin_WGoM",
               "conn_S36", "conn_S40", "conn_F22", "conn_WBTS", "conn_CMTS")

periods_def <- rbind(
  data.table(period = "1", years = "1983-2016", source = "-",        models = 256L,
             first_year = 1983L, last_year = 2016L, variable = P12_TERMS),
  data.table(period = "2", years = "1983-2008", source = "-",        models = 128L,
             first_year = 1983L, last_year = 2008L, variable = P12_TERMS)
)
stopifnot(all(periods_def$variable %in% lag_map$variable))
period_sets <- unique(periods_def[, .(period, years, source, models, first_year, last_year)])
period_sets <- merge(period_sets, periods_def[, .(n_terms = .N), by = .(period, source)],
                     by = c("period", "source"))
cat("\n--- periods (layer B) ---\n")
cat("period x source sets:", nrow(period_sets), "  period x source x term rows:", nrow(periods_def), "\n")

## (a) Every bank tow inside each period's years, whatever the terms: every
## period set paired with every bank tow (a join on a constant column), then
## keep the tows inside the years. Shows how many tows the terms then cost.
sets_x   <- period_sets[, .(period, source, first_year, last_year, cross = 1L)]
bank_x   <- bank[, .(tow_key, year, sl_present, cross = 1L)]
in_years <- merge(sets_x, bank_x, by = "cross", allow.cartesian = TRUE)
cat("period sets x bank tows (every pairing):", nrow(in_years))
in_years <- in_years[year >= first_year & year <= last_year]
cat("  inside the period's years:", nrow(in_years), "\n")
in_years_n <- in_years[, .(tows_in_years = .N, pos_in_years = sum(sl_present)),
                       by = .(period, source)]

## (b) The tows with every term: join each period set's terms to the tows
## each term reaches (section 3), keep the tows inside the years, and count
## the terms present per tow.
term_tows <- merge(periods_def[, .(period, source, first_year, last_year, variable)],
                   tow_use[, .(lag_rule, variable, tow_key, year, sl_present)],
                   by = "variable", allow.cartesian = TRUE)
cat("period term x tow rows (both lag rules):", nrow(term_tows))
term_tows <- term_tows[year >= first_year & year <= last_year]
cat("  inside the period's years:", nrow(term_tows), "\n")

tow_terms <- term_tows[, .(n_present = uniqueN(variable)),
                       by = .(lag_rule, period, source, tow_key, year, sl_present)]
tow_terms <- merge(tow_terms, period_sets[, .(period, source, n_terms)], by = c("period", "source"))
usable <- tow_terms[n_present == n_terms]
cat("tows with every term (both lag rules):", nrow(usable), "\n")

usable_n <- usable[, .(years_used = uniqueN(year), tows = .N, positives = sum(sl_present),
                       tows_2009on = sum(year >= GEAR_YEAR),
                       pos_2009on  = sum(sl_present & year >= GEAR_YEAR),
                       first_resp_year = min(year), last_resp_year = max(year)),
                   by = .(lag_rule, period, source)]

## One row per lag rule x period set, including any set that reaches no tow.
by_period <- rbind(copy(period_sets)[, lag_rule := "lag 3"],
                   copy(period_sets)[, lag_rule := "lag 4"], use.names = TRUE)
by_period <- merge(by_period, in_years_n, by = c("period", "source"), all.x = TRUE)
by_period <- merge(by_period, usable_n, by = c("lag_rule", "period", "source"), all.x = TRUE)
setnafill(by_period, fill = 0L,
          cols = c("tows_in_years", "pos_in_years", "years_used", "tows", "positives",
                   "tows_2009on", "pos_2009on"))
setorder(by_period, lag_rule, period, source)
by_period <- by_period[, .(lag_rule, period, years_span = years, source, n_terms, models,
                           tows_in_years, pos_in_years, years_used, tows, positives,
                           tows_2009on, pos_2009on, first_resp_year, last_resp_year)]

print(by_period[, .(lag_rule, period, years_span, source, models,
                    in_years = paste0(pos_in_years, "/", tows_in_years),
                    used     = paste0(positives, "/", tows),
                    years_used, from2009 = paste0(pos_2009on, "/", tows_2009on))],
      row.names = FALSE)
cat("(in_years: positive tows / tows inside the period's years; used: those with every term;",
    "\n from2009: positive / tows from 2009, the years era is estimated from)\n")


## ===========================================================================
## 7. Figure: availability by response year, after each indicator's lag
## ===========================================================================
## (06 figure 03.) One panel per lag rule. A filled cell means the indicator
## has a value for that spring survey year. A dot marks a year that also has
## spring bank tows, i.e. a year the indicator could be tested on.

avail_df <- merge(lagged_long[, .(lag_rule, variable, year = response_year)],
                  lag_map[, .(variable, family)], by = "variable")
avail_df[, kind := "predictor"]

response_row <- "RESPONSE spring, bank (polygon + 2 km)"
response_df <- rbind(
  data.table(lag_rule = "lag 3", variable = response_row, family = "RESPONSE",
             year = response_years, kind = "response"),
  data.table(lag_rule = "lag 4", variable = response_row, family = "RESPONSE",
             year = response_years, kind = "response"))
## use.names = TRUE: the pieces have their columns in different orders.
avail_df <- rbind(avail_df, response_df, use.names = TRUE)

## Row order: ggplot draws the first factor level at the bottom, so the
## response goes last (top).
avail_df[, variable := factor(variable, levels = c(rev(lag_map$variable), response_row))]
overlap_df <- avail_df[kind == "predictor" & year %in% response_years]

p_avail <- ggplot(avail_df, aes(year, variable, fill = family)) +
  geom_tile(height = 0.8, width = 1) +
  geom_point(data = overlap_df, aes(year, variable), inherit.aes = FALSE,
             size = 0.6, colour = "grey15") +
  geom_vline(xintercept = GEAR_YEAR - 0.5, linetype = 2, colour = "firebrick", linewidth = 0.7) +
  facet_wrap(~ lag_rule, ncol = 1) +
  scale_x_continuous(breaks = seq(1965, 2030, 5), expand = expansion(add = 0.5)) +
  scale_fill_manual(values = FAMILY_COLS) +
  labs(title = "Spring data availability by response year, after each indicator's lag",
       subtitle = paste("A filled cell: the indicator has a value for that spring survey year.",
                        "Dots: years that also have spring bank tows.",
                        "Dashed line: 2009 vessel change.",
                        "\nPrey, connectivity and supply terms at lag 3 (top) and lag 4 (bottom).",
                        "Thermal terms: unlagged.",
                        "\ncpr_cfin_WGoM: biological year (Aug-Jul), no samples after 2013.",
                        "ci_WBTS / ci_CMTS: sentinel spring CI anomaly.",
                        "conn_*: transport only."),
       x = "spring survey year", y = NULL, fill = NULL) +
  theme_r + theme(legend.position = "bottom",
                  panel.grid.major.y = element_blank(),
                  axis.text.y = element_text(size = 7))

ggsave(file.path(out_plots, "availability_lagged.png"), p_avail,
       width = 13, height = 13, dpi = 200)


## ===========================================================================
## 8. Figure: native coverage, before any lag
## ===========================================================================
## (06 figure 04.) What each dataset covers on its own years. ci_WBTS and
## ci_CMTS have a value every year (the sentinel GAM fills years without
## samples), so the years that actually have spring samples (DOY 1-175, step
## 05 section 7) are drawn as a pale row under each.

native_df <- merge(native_long[, .(variable, year)], lag_map[, .(variable, family)], by = "variable")
sampled_df <- rbind(
  data.table(variable = "WBTS, years sampled", family = "station prey, sampled",
             year = stn_obs[station == "WBTS", year]),
  data.table(variable = "CMTS, years sampled", family = "station prey, sampled",
             year = stn_obs[station == "CMTS", year]))
native_df <- rbind(native_df, sampled_df, use.names = TRUE)

native_order <- append(lag_map$variable, c("WBTS, years sampled", "CMTS, years sampled"),
                       after = which(lag_map$variable == "ci_CMTS"))
native_df[, variable := factor(variable, levels = rev(native_order))]

p_native <- ggplot(native_df, aes(year, variable, fill = family)) +
  geom_tile(height = 0.8, width = 1) +
  geom_vline(xintercept = GEAR_YEAR - 0.5, linetype = 2, colour = "firebrick") +
  scale_x_continuous(breaks = seq(1960, 2025, 5)) +
  scale_fill_manual(values = FAMILY_COLS) +
  labs(title = "Native coverage of each explanatory dataset (no lag applied)",
       x = "year", y = NULL, fill = NULL) +
  theme_r + theme(legend.position = "bottom", panel.grid.major.y = element_blank())

ggsave(file.path(out_plots, "availability_native.png"), p_native,
       width = 12, height = 8, dpi = 200)


## ===========================================================================
## 9. Figure: what each pair of indicators shares
## ===========================================================================
## One panel per lag rule. Each cell: the positive tows and tows both
## indicators reach (positives / tows). The diagonal is the indicator alone.
## Shading is the positive tows, because a binomial model is limited by its
## rarer outcome. Blank cells: no tow in common.

pairs_plot <- copy(pairs)
pairs_plot[, v1 := factor(v1, levels = lag_map$variable)]
pairs_plot[, v2 := factor(v2, levels = rev(lag_map$variable))]

p_pairs <- ggplot(pairs_plot, aes(v1, v2, fill = positives)) +
  geom_tile(colour = "white") +
  geom_text(aes(label = paste0(positives, "/", tows)), size = 1.9) +
  facet_wrap(~ lag_rule, ncol = 2) +
  scale_fill_gradient(low = "grey95", high = "#3E7CB1", name = "positive tows\nin common") +
  labs(title = "Spring bank tows that both indicators reach, after their lags",
       subtitle = paste0("Cell: positive tows / tows. Diagonal: the indicator alone. ",
                         "The response has ", sum(bank$sl_present), " positive tows in ",
                         nrow(bank), " (", uniqueN(bank$year), " years)."),
       x = NULL, y = NULL) +
  theme_r +
  theme(axis.text.x = element_text(angle = 45, hjust = 1, size = 7),
        axis.text.y = element_text(size = 7), panel.grid = element_blank())

ggsave(file.path(out_plots, "availability_pairs.png"), p_pairs,
       width = 20, height = 10, dpi = 200)


## ===========================================================================
## 10. Write the tables
## ===========================================================================

fwrite(by_indicator,  file.path(out_tabs, "availability_by_indicator.csv"))
fwrite(by_hypothesis, file.path(out_tabs, "availability_by_hypothesis.csv"))
fwrite(pairs_table,   file.path(out_tabs, "availability_pairs.csv"))
fwrite(by_period,     file.path(out_tabs, "availability_periods.csv"))

cat("\nwrote", length(list.files(out_tabs, pattern = "^availability")), "tables ->", out_tabs, "\n")
cat("wrote", length(list.files(out_plots, pattern = "^availability")), "figures ->", out_plots, "\n")
