## 03_fit_cpr_index.R  (CPR step 3 of 4; step 04 of run_sandlance.R)
##
## The annual C. finmarchicus CV-CVI index for strata 35 + 36 (sanctuary
## included): one level per biological year from a GAM with year as a factor,
## the GMB treatment (gom-plankton-data-products cpr/R/cpr_03_annual_index.R).
##
## WHY THIS MODEL (same reasons as GMB):
##   - Year as a FACTOR: one free level per year, no smoothing across years. A
##     year smooth would mostly carry the long-term trend (as the WBTS/CMTS and
##     MWRA k = 4-5 year smooths do).
##   - s(doy, cyclic): one seasonal cycle shared by all years, so a year sampled
##     mostly in May is not "high" just because May is the peak. Cyclic is
##     right here because the biological year covers all twelve months: day 366
##     really does run into day 1. (MWRA uses "cr" because its window is DOY
##     30-204 only.) knots = c(0.5, 366.5) put the join at the turn of the year.
##   - day_night: C. fin CV-CVI migrate, so night tows catch more (1.63x in the
##     WSS). One shift for all years.
##   - Tweedie, log link, on raw ind / 100 m3: zeros are allowed and the few
##     enormous samples do not need a transform.
##   - The index is each year's level read at day 105 (mid-April) at night, on
##     the log (link) scale. The year level shifts the whole seasonal curve, so
##     the day and the day/night state only set the reported level; every year
##     moves by the same factor.
##
## WHAT IT ASSUMES, AND THE KNOWN LIMITS:
##   - One seasonal shape for every year. A year with an early or late bloom is
##     read as a higher or lower level, depending on when it was sampled.
##   - Samples from one crossing are not independent (no cruise random effect,
##     as in GMB), so the standard errors are too narrow. They are reported,
##     not used.
##   - Years before 1978 rest on 2-15 samples, and 1975-77 have none. Years
##     with 1-3 samples are flagged and kept.
##   - The first biological year (1961) is a half-year: the record starts in
##     July 1961. It is flagged.
##
## Reads  data/environmental/cpr/prepared/CPR_WGoM_samples.csv
## Writes data/environmental/cpr/prepared/
##          CPR_WGoM_index_annual.csv    one row per biological year (read by step 05)
##          CPR_WGoM_seasonal_curve.csv  the shared seasonal cycle, for the figure
##          CPR_WGoM_fit.csv             fit and diagnostics
##        plots/cpr/diagnostics/CPR_WGoM_{dharma, gamcheck}.png

source("R/04_cpr/cpr_config.R")
library(dplyr)
library(mgcv)
library(DHARMa)

diag_dir <- file.path(CPR_PLOT_DIR, "diagnostics")
if (!dir.exists(diag_dir)) dir.create(diag_dir, recursive = TRUE)
cat("\n===== CPR index =====\n")


## ---------------------------------------------------------------------------
## 1. Read the samples and keep the ones the index uses
## ---------------------------------------------------------------------------

samples_all <- read.csv(file.path(CPR_PREPARED_DIR, "CPR_WGoM_samples.csv"), stringsAsFactors = FALSE)
samples_all$date <- as.Date(samples_all$date)
cat("samples in the download box:", nrow(samples_all), "\n")

samples <- samples_all %>% filter(use)
cat("used (area, day or night, CV-CVI present):", nrow(samples), "\n")

samples$bio_year_f <- factor(samples$bio_year)
samples$day_night  <- factor(samples$day_night, levels = c("day", "night"))
cat("day:", sum(samples$day_night == "day"), "| night:", sum(samples$day_night == "night"),
    "| zeros:", sum(samples$cfin == 0), "\n")


## ---------------------------------------------------------------------------
## 2. Coverage per biological year
## ---------------------------------------------------------------------------
## How many samples, day / night, how many of the 12 months, first and last.

coverage <- samples %>%
  group_by(bio_year) %>%
  summarise(n_samples = n(),
            n_day     = sum(day_night == "day"),
            n_night   = sum(day_night == "night"),
            n_months  = n_distinct(month),
            first_sample = min(date),
            last_sample  = max(date),
            .groups = "drop")

cat("\nbiological years with samples:", nrow(coverage),
    "(", min(coverage$bio_year), "-", max(coverage$bio_year), ")\n")
print(as.data.frame(coverage))


## ---------------------------------------------------------------------------
## 3. Fit
## ---------------------------------------------------------------------------
## One coefficient per biological year (about 50), so the full summary() is a
## long table; only the parts that matter are printed.

fit <- gam(cfin ~ bio_year_f + s(doy, bs = "cc", k = K_DOY) + day_night,
           family = tw(), data = samples, method = "REML",
           knots = list(doy = c(0.5, 366.5)))

fit_summary <- summary(fit)
tw_power    <- fit$family$getTheta(TRUE)
cat("\nn =", nrow(fit$model), "| biological-year levels:", nlevels(samples$bio_year_f),
    "| deviance explained:", round(100 * fit_summary$dev.expl, 1), "%",
    "| Tweedie p =", round(tw_power, 3), "(WSS: 1.744)\n")
print(fit_summary$s.table)
cat("\nk check (s(doy)):\n")
print(k.check(fit))

## Night / day multiplier: exp(b) on the log link.
b_night   <- fit_summary$p.table["day_nightnight", ]
night_day <- c(ratio = exp(b_night[[1]]),
               lo    = exp(b_night[[1]] - 1.96 * b_night[[2]]),
               hi    = exp(b_night[[1]] + 1.96 * b_night[[2]]),
               p     = b_night[[4]])
cat("\nnight / day:", round(night_day["ratio"], 2),
    "(95% CI", round(night_day["lo"], 2), "-", round(night_day["hi"], 2), ")",
    "| p =", signif(night_day["p"], 3), "| WSS: 1.63\n")


## ---------------------------------------------------------------------------
## 4. Residual check (DHARMa)
## ---------------------------------------------------------------------------
## DHARMa does not support mgcv's Tweedie, so the 1,000 simulated responses
## are drawn by hand with rTweedie() and passed to createDHARMa(), as in GMB.
## Seeded so a rerun gives the same p-values.

mu_hat  <- fitted(fit)
phi_hat <- fit_summary$scale
set.seed(20261216)
sims <- replicate(1000, rTweedie(mu_hat, p = tw_power, phi = phi_hat))

resid_dharma <- createDHARMa(simulatedResponse       = sims,
                             observedResponse        = samples$cfin,
                             fittedPredictedResponse = mu_hat,
                             integerResponse         = FALSE)

p_uniformity <- testUniformity(resid_dharma,    plot = FALSE)$p.value
p_dispersion <- testDispersion(resid_dharma,    plot = FALSE)$p.value
r_dispersion <- testDispersion(resid_dharma,    plot = FALSE)$statistic
p_zeroinfl   <- testZeroInflation(resid_dharma, plot = FALSE)$p.value
cat("\nDHARMa uniformity p =", signif(p_uniformity, 3),
    "| dispersion p =", signif(p_dispersion, 3), "(ratio", signif(r_dispersion, 3), ")",
    "| zero inflation p =", signif(p_zeroinfl, 3), "\n")
cat("zeros: observed", sum(samples$cfin == 0),
    "| simulated, mean", round(mean(colSums(sims == 0)), 1), "\n")

png(file.path(diag_dir, "CPR_WGoM_dharma.png"), width = 1200, height = 600, res = 150)
plot(resid_dharma, main = "WGoM CPR (strata 35 + 36), C. fin CV-CVI")
dev.off()

png(file.path(diag_dir, "CPR_WGoM_gamcheck.png"), width = 1200, height = 1000, res = 150)
par(mfrow = c(2, 2))
gam.check(fit)
dev.off()


## ---------------------------------------------------------------------------
## 5. The index: each biological year's level at day 105, at night
## ---------------------------------------------------------------------------
## cfin_gam_night_log is on the link scale, ln(ind / 100 m3): the column the
## model uses. cfin_gam_night is the same value back-transformed, for reading.

year_grid <- data.frame(bio_year_f = factor(levels(samples$bio_year_f),
                                            levels = levels(samples$bio_year_f)),
                        doy        = READ_DOY,
                        day_night  = factor("night", levels = c("day", "night")))
year_pred <- predict(fit, newdata = year_grid, se.fit = TRUE)

levels_df <- data.frame(bio_year           = as.integer(as.character(year_grid$bio_year_f)),
                        cfin_gam_night_log = as.numeric(year_pred$fit),
                        cfin_gam_night_se  = as.numeric(year_pred$se.fit))
levels_df$cfin_gam_night <- exp(levels_df$cfin_gam_night_log)


## ---------------------------------------------------------------------------
## 6. Assemble the index table, with coverage and flags
## ---------------------------------------------------------------------------
## Every biological year from the first to the last gets a row; a year with no
## used samples (1975-77) has NA.
##   few_samples   1 to FEW_SAMPLES_MAX used samples
##   partial_year  the year's window starts before the first sample in the
##                 download (July 1961), so only part of it could be sampled

record_start <- min(samples_all$date)

index <- data.frame(bio_year = min(samples$bio_year):max(samples$bio_year)) %>%
  left_join(coverage,  by = "bio_year") %>%
  left_join(levels_df, by = "bio_year") %>%
  mutate(across(c(n_samples, n_day, n_night, n_months), ~ coalesce(as.integer(.x), 0L)),
         sample_window = paste0("Aug ", bio_year - 1L, " - Jul ", bio_year),
         few_samples   = n_samples >= 1 & n_samples <= FEW_SAMPLES_MAX,
         partial_year  = as.Date(paste0(bio_year - 1L, "-08-01")) < record_start) %>%
  select(bio_year, sample_window, n_samples, n_day, n_night, n_months,
         first_sample, last_sample,
         cfin_gam_night_log, cfin_gam_night_se, cfin_gam_night,
         few_samples, partial_year)

cat("\n---- Index (log scale = what the model uses) ----\n")
print(as.data.frame(index %>% select(bio_year, n_samples, n_months, cfin_gam_night_log,
                                     cfin_gam_night_se, few_samples, partial_year)), digits = 3)
cat("\nyears with an index value:", sum(!is.na(index$cfin_gam_night_log)),
    "| no samples:", paste(index$bio_year[index$n_samples == 0], collapse = ", "),
    "| few samples:", paste(index$bio_year[index$few_samples], collapse = ", "),
    "| partial:", paste(index$bio_year[index$partial_year], collapse = ", "), "\n")
cat("range of the index (max / min, back-transformed):",
    round(max(index$cfin_gam_night, na.rm = TRUE) / min(index$cfin_gam_night, na.rm = TRUE), 1), "x\n")


## ---------------------------------------------------------------------------
## 7. The shared seasonal cycle, for the figure
## ---------------------------------------------------------------------------
## The s(doy) term on its own: the multiplier on a year's level through the
## year (exp of the centred smooth), with a 95% band.

season_grid <- data.frame(bio_year_f = year_grid$bio_year_f[1],
                          doy        = 1:366,
                          day_night  = factor("night", levels = c("day", "night")))
season_terms <- predict(fit, newdata = season_grid, type = "terms", se.fit = TRUE)
seasonal_curve <- data.frame(doy        = season_grid$doy,
                             multiplier = exp(season_terms$fit[, "s(doy)"]),
                             lo         = exp(season_terms$fit[, "s(doy)"] - 1.96 * season_terms$se.fit[, "s(doy)"]),
                             hi         = exp(season_terms$fit[, "s(doy)"] + 1.96 * season_terms$se.fit[, "s(doy)"]))


## ---------------------------------------------------------------------------
## 8. Write
## ---------------------------------------------------------------------------

fit_table <- data.frame(
  n_samples        = nrow(fit$model),
  n_bio_years      = nlevels(samples$bio_year_f),
  dev_expl_pct     = round(100 * fit_summary$dev.expl, 1),
  doy_edf          = round(fit_summary$s.table["s(doy)", "edf"], 2),
  tweedie_p        = round(tw_power, 3),
  night_over_day   = round(night_day[["ratio"]], 3),
  night_day_lo     = round(night_day[["lo"]], 3),
  night_day_hi     = round(night_day[["hi"]], 3),
  night_day_p      = signif(night_day[["p"]], 3),
  uniformity_p     = signif(p_uniformity, 3),
  dispersion_p     = signif(p_dispersion, 3),
  dispersion_ratio = signif(r_dispersion, 3),
  zeroinfl_p       = signif(p_zeroinfl, 3),
  obs_zeros        = sum(samples$cfin == 0))

write.csv(index,          file.path(CPR_PREPARED_DIR, "CPR_WGoM_index_annual.csv"),   row.names = FALSE)
write.csv(seasonal_curve, file.path(CPR_PREPARED_DIR, "CPR_WGoM_seasonal_curve.csv"), row.names = FALSE)
write.csv(fit_table,      file.path(CPR_PREPARED_DIR, "CPR_WGoM_fit.csv"),            row.names = FALSE)
cat("-> wrote", CPR_PREPARED_DIR, ": CPR_WGoM_index_annual.csv, CPR_WGoM_seasonal_curve.csv,",
    "CPR_WGoM_fit.csv\n")
