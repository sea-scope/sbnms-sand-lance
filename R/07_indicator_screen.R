## 07_indicator_screen.R   (step 07 of run_sandlance.R)  -- Layer A
##
## PURPOSE
## -------
## Each indicator on its own: does it track sand lance presence in the spring
## bank tows? A supporting check; the hypothesis test is layer B, step 08,
## and runs whatever this finds. Every indicator is screened at both lag
## rules of the hypothesis test, lag 3 and lag 4; winter SST and bottom
## temperature are unlagged, so their two rows are the same fit.
##
## THE MODEL, one per indicator and lag rule, on every bank tow the indicator
## reaches:
##     logit P(sand lance present) = a + b * z(indicator) + u(year)
## Binomial GLMM (lme4::glmer, Laplace). z() = the indicator rescaled to mean
## 0 and SD 1 over the tows used, so exp(b) is the odds ratio per SD.
## u(year) is a random intercept per survey year, because every tow in a year
## shares that year's indicator value: the tows are not independent evidence
## about it. A straight line, not a smooth: there are 19 positive tows in all.
## Bottom temperature is the tow's own BOTTEMP (grain "tow" in the lag map);
## every other indicator is its annual value after the lag.
##
## Compared with the null model on the SAME tows:
##     logit P(present) = a + u(year)
##
## THE THREE RULES. An indicator passes if
## all hold:
##   r1  likelihood-ratio p < 0.05 after Holm adjustment over the 17
##       indicators of its lag rule (indicators that could not be fitted are
##       not counted)
##   r2  cross-validation (leave-one-year-out) skill > 0: the held-out
##       log-likelihood of each left-out year's tows, summed over years, is
##       higher with the indicator than without it
##   r3  drop-one-year: no refit with one year left out reverses the sign of
##       b. "One year" is the indicator's own year, removing every
##       response year it feeds. Under a single lag (3 or 4) each source year
##       feeds exactly one response year, so this is the same set of refits
##       as the cross-validation; the left-out year is reported both ways
##       (response year and source year).
##
## REPORTED, NOT RULES: the odds ratio and its 95% Wald interval; AICc of the
## indicator model minus the null; b with the vessel era added (era is not in
## the main fit, as the Grand Manan Basin study's layer A has no era term;
## the direction with era added is the analogue of its year-term check), where the tows span both
## eras; separation (positive and negative tows not overlapping in the
## indicator); singular fits; every warning the fit raised; DHARMa residual
## tests. A fit that fails or separates is reported, not refitted in
## another form.
##
## RUN ORDER: after R/05_build_predictors.R (reads its two lag sheets). About
## 2,000 small model fits, most of them cross-validation refits: a few
## minutes.
##
## INPUTS
##   data/sand_lance/prepared/svsta_tows_with_catch.csv          (R/02_load_svcat.R)
##   data/predictors/predictor_lag_map.csv                       (R/05_build_predictors.R)
##   data/predictors/predictors_lagged_lag{3,4}_with_response.csv (R/05_build_predictors.R)
##
## OUTPUTS
##   summaries/indicator_screen/screen_layerA.csv   one row per lag rule x indicator
##   summaries/indicator_screen/screen_refits.csv   one row per left-out year
##   plots/indicator_screen/screen_layerA_odds_ratios.png
##
## Sectioned. The fits are one loop over lag rule x indicator, written out
## once, step by step; the only helper is fit_binom() (section 0), which keeps
## each fit's warnings instead of printing them.

library(data.table)
library(lme4)
library(DHARMa)
library(ggplot2)


## ===========================================================================
## 0. Setup
## ===========================================================================

out_plots <- "plots/indicator_screen"
out_tabs  <- "summaries/indicator_screen"
for (d in c(out_plots, out_tabs)) if (!dir.exists(d)) dir.create(d, recursive = TRUE)

TOWS_CSV    <- "data/sand_lance/prepared/svsta_tows_with_catch.csv"
LAG_MAP_CSV <- "data/predictors/predictor_lag_map.csv"
LAG3_CSV    <- "data/predictors/predictors_lagged_lag3_with_response.csv"
LAG4_CSV    <- "data/predictors/predictors_lagged_lag4_with_response.csv"

for (f in c(TOWS_CSV, LAG_MAP_CSV, LAG3_CSV, LAG4_CSV)) {
  if (!file.exists(f)) stop("missing input: ", f, "  (run R/05_build_predictors.R first)")
}

GEAR_YEAR <- 2009    # Albatross IV -> Henry B. Bigelow
N_SIM     <- 250     # DHARMa simulations per model
SIM_SEED  <- 123     # DHARMa seed, so the residual tests repeat exactly
P_FLOOR   <- 1e-6    # held-out probabilities are kept inside [P_FLOOR, 1 - P_FLOOR],
                     # so one confident miss costs a large but finite log-likelihood

theme_r <- theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(),
        strip.background = element_rect(fill = "grey95", colour = NA),
        strip.text       = element_text(face = "bold", size = 9),
        plot.title       = element_text(face = "bold"))

## fit_binom(): one binomial GLMM. Warnings (convergence, for example) and
## messages (a singular fit) are collected rather than printed, so they can be
## reported beside the model. A model that cannot be fitted at all returns
## fit = NULL and its error message.
fit_binom <- function(formula, data) {
  notes <- character(0)
  fit <- tryCatch(
    withCallingHandlers(
      glmer(formula, data = data, family = binomial,
            control = glmerControl(optimizer = "bobyqa")),
      warning = function(w) { notes <<- c(notes, conditionMessage(w)); invokeRestart("muffleWarning") },
      message = function(m) { notes <<- c(notes, trimws(conditionMessage(m))); invokeRestart("muffleMessage") }),
    error = function(e) { notes <<- c(notes, paste("ERROR:", conditionMessage(e))); NULL })
  list(fit = fit, notes = paste(unique(notes), collapse = " | "))
}

## AICc from a fitted model and the number of tows.
aicc_of <- function(fit, n) {
  ll <- logLik(fit); k <- attr(ll, "df")
  -2 * as.numeric(ll) + 2 * k + 2 * k * (k + 1) / (n - k - 1)
}


## ===========================================================================
## 1. The response: spring bank tows
## ===========================================================================
## Spring, valid tows starting or ending within 2 km of the 40 m bank polygon
## sl = 1 if the tow caught sand lance.

tows <- fread(TOWS_CSV)
bank <- tows[tow_valid == TRUE & season == "spring" & bank_2km == TRUE,
             .(tow_key, year, sl = as.integer(sand_lance_catch_num > 0), BOTTEMP)]
bank[, era    := factor(ifelse(year >= GEAR_YEAR, "Bigelow", "Albatross IV"),
                        levels = c("Albatross IV", "Bigelow"))]
bank[, year_f := factor(year)]
cat("\n--- response ---\n")
cat("spring bank tows:", nrow(bank), " positive:", sum(bank$sl), " years:", uniqueN(bank$year), "\n")


## ===========================================================================
## 2. Each indicator's value on each tow, per lag rule
## ===========================================================================
## Annual indicators: the value after the lag (step 05's two sheets), joined
## to the bank tows of the response year. Bottom temperature: each tow's own
## BOTTEMP, the same under both lag rules (it is unlagged).

lag_map <- fread(LAG_MAP_CSV)
lag3    <- fread(LAG3_CSV)
lag4    <- fread(LAG4_CSV)

pred_cols <- c("response_year", lag_map$variable)
l3 <- melt(lag3[, ..pred_cols], id.vars = "response_year", variable.name = "variable",
           value.name = "value", variable.factor = FALSE)
l3[, lag_rule := "lag 3"]
l4 <- melt(lag4[, ..pred_cols], id.vars = "response_year", variable.name = "variable",
           value.name = "value", variable.factor = FALSE)
l4[, lag_rule := "lag 4"]
lagged_long <- rbind(l3, l4, use.names = TRUE)
cat("\n--- indicator values ---\n")
cat("lag rule x response year x indicator rows:", nrow(lagged_long))
lagged_long <- lagged_long[!is.na(value)]
cat("  with a value:", nrow(lagged_long), "\n")

## Annual indicators onto the tows of their response year.
year_vars  <- lag_map[grain == "year", variable]
annual_tow <- merge(lagged_long[variable %in% year_vars,
                                .(lag_rule, variable, year = response_year, value)],
                    bank, by = "year", allow.cartesian = TRUE)
cat("annual indicators x bank tows (lag rule x indicator x tow):", nrow(annual_tow), "\n")

## The tow-level indicator: each tow's own BOTTEMP.
tow_vars <- lag_map[grain == "tow", variable]
if (!identical(tow_vars, "bottemp_spr")) stop("expected bottemp_spr as the only tow-level indicator")
bank_bt <- bank[!is.na(BOTTEMP)]
bottemp_tow <- rbind(
  bank_bt[, .(lag_rule = "lag 3", variable = "bottemp_spr", year, value = BOTTEMP,
              tow_key, sl, BOTTEMP, era, year_f)],
  bank_bt[, .(lag_rule = "lag 4", variable = "bottemp_spr", year, value = BOTTEMP,
              tow_key, sl, BOTTEMP, era, year_f)])
cat("bank tows with their own BOTTEMP:", nrow(bank_bt), "(x 2 lag rules)\n")

screen_data <- rbind(annual_tow, bottemp_tow, use.names = TRUE)
cat("screen data, lag rule x indicator x tow rows:", nrow(screen_data), "\n")

## One job per lag rule x indicator, in lag-map order.
jobs <- rbind(lag_map[, .(lag_rule = "lag 3", variable, family, hypothesis, lag_lo)],
              lag_map[, .(lag_rule = "lag 4", variable, family, hypothesis, lag_lo)])
cat("models to screen:", nrow(jobs), "(", nrow(lag_map), "indicators x 2 lag rules )\n")


## ===========================================================================
## 3. Fit each indicator alone, with its checks
## ===========================================================================
## For each lag rule x indicator, in order:
##   a. its tows, and whether there is anything to fit
##   b. z-score over those tows
##   c. the null and the indicator model on those tows: odds ratio, p, AICc
##   d. separation, singular fit, warnings
##   e. the same with era added, where the tows span both eras
##   f. DHARMa residual tests of the indicator model
##   g. leave-one-year-out refits: held-out log-likelihood (skill, r2) and the
##      sign of b (drop-one-year, r3)

screen_rows <- list()
refit_rows  <- list()

for (k in seq_len(nrow(jobs))) {

  job <- jobs[k]
  lag_used <- if (job$lag_lo == 0L) 0L else as.integer(sub("lag ", "", job$lag_rule))
  cat(sprintf("[%2d/%d] %s  %-15s", k, nrow(jobs), job$lag_rule, job$variable))

  ## a. the tows this indicator reaches under this lag rule
  d <- screen_data[lag_rule == job$lag_rule & variable == job$variable]
  row <- data.table(lag_rule = job$lag_rule, variable = job$variable, family = job$family,
                    hypothesis = job$hypothesis, lag = lag_used,
                    n_tows = nrow(d), n_pos = sum(d$sl), n_years = uniqueN(d$year),
                    first_year = min(d$year), last_year = max(d$year),
                    tows_2009on = sum(d$year >= GEAR_YEAR),
                    pos_2009on  = sum(d$sl == 1 & d$year >= GEAR_YEAR))

  if (row$n_pos == 0 || row$n_pos == row$n_tows) {
    row[, status := ifelse(n_pos == 0, "not fitted: no positive tow", "not fitted: no negative tow")]
    cat("  ", row$status, "\n")
    screen_rows[[k]] <- row
    next
  }
  if (sd(d$value) == 0) {
    row[, status := "not fitted: indicator constant over its tows"]
    cat("  ", row$status, "\n")
    screen_rows[[k]] <- row
    next
  }

  ## b. z-score over the tows used. A linear rescaling: it changes the units
  ## of b, not the fitted probabilities, so the cross-validation below is not
  ## affected by computing it on all tows.
  d[, z := (value - mean(value)) / sd(value)]

  ## c. null and indicator model on the same tows
  f0 <- fit_binom(sl ~ 1 + (1 | year_f), d)
  f1 <- fit_binom(sl ~ z + (1 | year_f), d)
  if (is.null(f0$fit) || is.null(f1$fit)) {
    row[, `:=`(status = "not fitted: model error", notes = paste(f0$notes, f1$notes))]
    cat("  ", row$status, "\n")
    screen_rows[[k]] <- row
    next
  }
  m0 <- f0$fit
  m1 <- f1$fit
  ## summary() can warn that the Hessian is not positive definite (a
  ## separated fit); the warning is kept with the fit's notes
  coef_notes <- character(0)
  co <- withCallingHandlers(summary(m1)$coefficients,
                            warning = function(w) {
                              coef_notes <<- c(coef_notes, conditionMessage(w))
                              invokeRestart("muffleWarning")
                            })
  b  <- co["z", "Estimate"]
  se <- co["z", "Std. Error"]
  ll0 <- as.numeric(logLik(m0))
  ll1 <- as.numeric(logLik(m1))
  p_lrt <- pchisq(max(0, 2 * (ll1 - ll0)), df = 1, lower.tail = FALSE)

  ## d. separation: with one indicator, complete separation means the
  ## positive and negative tows do not overlap in z; quasi-complete means
  ## they meet at one value.
  z_pos <- d[sl == 1, z]
  z_neg <- d[sl == 0, z]
  separation <- if (max(z_pos) < min(z_neg) || min(z_pos) > max(z_neg)) "complete" else
                if (max(z_pos) <= min(z_neg) || min(z_pos) >= max(z_neg)) "quasi-complete" else "none"

  ## e. b with era added, only where the tows span both eras. Era separates
  ## when every tow of one era has the same outcome (all present or all
  ## absent): its coefficient then runs off and b with era is not
  ## interpretable.
  era_separates <- NA
  if (uniqueN(d$era) == 2) {
    era_separates <- d[, uniqueN(sl), by = era][, any(V1 == 1)]
    fe <- fit_binom(sl ~ era + z + (1 | year_f), d)
    b_era    <- if (is.null(fe$fit)) NA_real_ else fixef(fe$fit)[["z"]]
    era_note <- fe$notes
  } else {
    b_era    <- NA_real_
    era_note <- "one era only: era not estimable"
  }

  ## f. DHARMa: simulated residuals of the indicator model
  sim    <- suppressMessages(simulateResiduals(m1, n = N_SIM, seed = SIM_SEED))
  p_unif <- testUniformity(sim, plot = FALSE)$p.value
  p_disp <- testDispersion(sim, plot = FALSE)$p.value

  ## g. leave one year out: refit both models without the year, predict that
  ## year's tows with the year effect set to zero (re.form = NA), and keep
  ## the sign of b. A year whose removal leaves no positive tow cannot be
  ## refitted; it is recorded and skipped.
  job_refits <- list()
  for (y in sort(unique(d$year))) {
    train <- d[year != y]
    test  <- d[year == y]
    ok <- FALSE; ll_null <- NA_real_; ll_ind <- NA_real_; b_k <- NA_real_; note_k <- ""
    if (sum(train$sl) == 0) {
      note_k <- "no positive tow without this year"
    } else {
      r0 <- fit_binom(sl ~ 1 + (1 | year_f), train)
      r1 <- fit_binom(sl ~ z + (1 | year_f), train)
      note_k <- paste(r0$notes, r1$notes)
      if (!is.null(r0$fit) && !is.null(r1$fit)) {
        ok <- TRUE
        p_null <- predict(r0$fit, newdata = test, type = "response", re.form = NA)
        p_ind  <- predict(r1$fit, newdata = test, type = "response", re.form = NA)
        p_null <- pmin(pmax(p_null, P_FLOOR), 1 - P_FLOOR)
        p_ind  <- pmin(pmax(p_ind,  P_FLOOR), 1 - P_FLOOR)
        ll_null <- sum(dbinom(test$sl, 1, p_null, log = TRUE))
        ll_ind  <- sum(dbinom(test$sl, 1, p_ind,  log = TRUE))
        b_k     <- fixef(r1$fit)[["z"]]
      }
    }
    job_refits[[length(job_refits) + 1]] <- data.table(
      lag_rule = job$lag_rule, variable = job$variable,
      left_out_year = y, left_out_source_year = y - lag_used,
      tows_left_out = nrow(test), pos_left_out = sum(test$sl),
      refit_ok = ok, coef_z = b_k, reversed = ok && sign(b_k) != sign(b),
      ll_null = ll_null, ll_ind = ll_ind, notes = trimws(note_k))
  }
  rf <- rbindlist(job_refits)
  refit_rows[[k]] <- rf

  row[, `:=`(
    status        = "fitted",
    coef_z        = b,
    se_z          = se,
    odds_ratio    = exp(b),
    or_lo95       = exp(b - 1.96 * se),
    or_hi95       = exp(b + 1.96 * se),
    p_lrt         = p_lrt,
    aicc_null     = aicc_of(m0, nrow(d)),
    aicc_ind      = aicc_of(m1, nrow(d)),
    loyo_years_ok = sum(rf$refit_ok),
    loyo_years_failed = sum(!rf$refit_ok),
    loyo_ll_null  = sum(rf$ll_null, na.rm = TRUE),
    loyo_ll_ind   = sum(rf$ll_ind,  na.rm = TRUE),
    drop_reverse_n = sum(rf$reversed),
    drop_reverse_years        = paste(rf[reversed == TRUE, left_out_year], collapse = " "),
    drop_reverse_source_years = paste(rf[reversed == TRUE, left_out_source_year], collapse = " "),
    coef_z_with_era = b_era,
    same_direction_with_era = if (is.na(b_era)) NA else sign(b_era) == sign(b),
    era_note      = era_note,
    era_separates = era_separates,
    separation    = separation,
    singular      = isSingular(m1),
    year_sd       = as.data.frame(VarCorr(m1))$sdcor[1],
    notes         = paste(c(f1$notes[f1$notes != ""], unique(coef_notes)), collapse = " | "),
    dharma_uniformity_p = p_unif,
    dharma_dispersion_p = p_disp)]
  row[, d_aicc     := aicc_ind - aicc_null]
  row[, loyo_skill := loyo_ll_ind - loyo_ll_null]

  cat(sprintf("  OR %-9s  p %.3f  skill %+.2f  reversals %d%s\n", format(signif(row$odds_ratio, 3)), row$p_lrt,
              row$loyo_skill, row$drop_reverse_n,
              ifelse(separation == "none", "", paste0("  [", separation, " separation]"))))
  screen_rows[[k]] <- row
}

screen <- rbindlist(screen_rows, use.names = TRUE, fill = TRUE)
refits <- rbindlist(refit_rows,  use.names = TRUE)
cat("\nscreen rows:", nrow(screen), " fitted:", sum(screen$status == "fitted"),
    " | refit rows:", nrow(refits), " failed:", sum(!refits$refit_ok), "\n")


## ===========================================================================
## 4. Holm adjustment and the three rules
## ===========================================================================
## Holm over the indicators of each lag rule that could be fitted (p.adjust
## counts only the non-missing p values).

screen[, p_holm := p.adjust(p_lrt, method = "holm"), by = lag_rule]
screen[, r1_holm := p_holm < 0.05]
screen[, r2_skill := loyo_skill > 0]
screen[, r3_drop_one_year := drop_reverse_n == 0]
screen[, passes := r1_holm & r2_skill & r3_drop_one_year]

cat("\n--- layer A: each indicator alone (OR per SD; skill = held-out log-likelihood vs the null) ---\n")
print(screen[, .(lag_rule, variable, hyp = hypothesis, tows = paste0(n_pos, "/", n_tows),
                 OR = signif(odds_ratio, 3), lo = signif(or_lo95, 3), hi = signif(or_hi95, 3),
                 p = signif(p_lrt, 2), p_holm = signif(p_holm, 2),
                 dAICc = round(d_aicc, 1), skill = round(loyo_skill, 2),
                 rev = drop_reverse_n, r1 = r1_holm, r2 = r2_skill, r3 = r3_drop_one_year,
                 passes)], row.names = FALSE)
cat("(an indicator that could not be fitted shows NA; its reason is in the problems table)\n")

cat("\n--- problems to report ---\n")
print(screen[status != "fitted" | separation != "none" | singular == TRUE | loyo_years_failed > 0 |
               (!is.na(notes) & notes != ""),
             .(lag_rule, variable, status, separation, singular, loyo_years_failed,
               notes = substr(notes, 1, 80))], row.names = FALSE)

cat("\n--- direction with era added, and residual checks ---\n")
print(screen[status == "fitted",
             .(lag_rule, variable, coef_z = round(coef_z, 2), with_era = round(coef_z_with_era, 2),
               same_dir = same_direction_with_era, era_sep = era_separates,
               year_sd = round(year_sd, 2), rev_years = drop_reverse_years,
               unif = round(dharma_uniformity_p, 2), disp = round(dharma_dispersion_p, 2))],
      row.names = FALSE)
cat("(era_sep: every tow of one era has the same outcome, so the slope with era is not interpretable;",
    "\n year_sd: SD of the year random effect in the indicator model, 0 = singular)\n")

cat("\npassing all three rules (none listed = none pass):\n")
print(screen[passes == TRUE, .(lag_rule, variable, hypothesis)], row.names = FALSE)


## ===========================================================================
## 5. Figure: odds ratio per SD, with its 95% interval
## ===========================================================================
## One panel per lag rule. Filled point: passes all three rules. Intervals
## are cut at the plotted range (0.05 to 20). Labelled, above the line: a
## separated fit, an estimate outside the plotted range (its point is not
## drawn), and an indicator that was not fitted.

fig <- copy(screen)
fig[, variable := factor(variable, levels = rev(lag_map$variable))]
fig[, off_scale := status == "fitted" & (odds_ratio < 0.05 | odds_ratio > 20)]
fig[, label := fifelse(status != "fitted", status,
               fifelse(separation != "none", paste(separation, "separation"),
               fifelse(off_scale, paste0("estimate off scale (", format(signif(odds_ratio, 2)), ")"), "")))]
fig[, x_label := fifelse(status == "fitted", 20, 1)]
## Interval ends beyond the plotted range are drawn at its edge (a separated
## fit can have an upper end that overflows to Inf).
fig[, or_lo_plot := pmax(or_lo95, 0.05)]
fig[, or_hi_plot := pmin(or_hi95, 20)]

p_or <- ggplot(fig[status == "fitted"], aes(odds_ratio, variable, colour = hypothesis)) +
  geom_vline(xintercept = 1, colour = "grey60") +
  geom_errorbar(aes(xmin = or_lo_plot, xmax = or_hi_plot), width = 0.25, orientation = "y") +
  geom_point(aes(shape = passes), size = 2.4, fill = "white") +
  geom_text(data = fig[label != ""], aes(x = x_label, y = variable, label = label),
            inherit.aes = FALSE, hjust = 1, vjust = -0.6, size = 2.6, colour = "grey35") +
  facet_wrap(~ lag_rule, ncol = 2) +
  scale_x_log10() +
  coord_cartesian(xlim = c(0.05, 20)) +
  scale_shape_manual(values = c(`TRUE` = 16, `FALSE` = 21), name = "passes all\nthree rules") +
  labs(title = "Layer A: each indicator alone, spring bank tows",
       subtitle = paste0("Odds ratio of sand lance presence per SD of the indicator, 95% Wald interval. ",
                         "Binomial GLMM with a year random effect, on the tows each indicator reaches.\n",
                         "Rules: Holm p < 0.05 (17 per lag rule), cross-validation (leave-one-year-out) ",
                         "skill > 0, no left-out year reverses the sign."),
       x = "odds ratio per SD (log scale)", y = NULL, colour = "hypothesis") +
  theme_r + theme(legend.position = "bottom")

ggsave(file.path(out_plots, "screen_layerA_odds_ratios.png"), p_or, width = 13, height = 7.5, dpi = 200)


## ===========================================================================
## 6. Write
## ===========================================================================

fwrite(screen, file.path(out_tabs, "screen_layerA.csv"))
fwrite(refits, file.path(out_tabs, "screen_refits.csv"))
cat("\nwrote screen_layerA.csv (", nrow(screen), "rows ) and screen_refits.csv (", nrow(refits),
    "rows ) ->", out_tabs, "\n")
cat("wrote screen_layerA_odds_ratios.png ->", out_plots, "\n")
