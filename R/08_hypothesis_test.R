## 08_hypothesis_test.R   (step 08 of run_sandlance.R)  -- Layer B
##
## PURPOSE
## -------
## The hypothesis test as the team proposed it: every combination of the candidate terms over the longest
## period, P1, ranked by AICc, with the lagged terms at lag 3 and then at
## lag 4; P2, the same years without the Bigelow, as a check on P1.
## Every model is fitted. A model that separates, has a singular fit or fails
## a check is reported with its problems; nothing is refitted in another form
## Runs whatever the screen (step 07) found.
##
## THE MODEL, every model of every set: one row per spring bank tow, sand
## lance present (1) or absent (0):
##     logit P(present) = a + sum_j b_j * z(term_j) [+ c * era] + u(year)
## Binomial GLMM (lme4::glmer, Laplace). z() = the term rescaled to mean 0 and
## SD 1 over the set's tows, so exp(b) is the odds ratio per SD and the same
## term can have a different SD in different sets. Era is a factor (Albatross
## IV before 2009, Bigelow from 2009). u(year) is a random intercept per
## survey year (every tow in a year shares that year's values). Straight
## lines, no smooths.
##
## THE SETS. A set is the models ranked against each other. All
## models of a set are fitted to the same tows: the bank tows inside the
## period's response years that have a value for every term of the set (the
## tows step 06 section 6 counts).
##   P1  1983-2016, the result. Candidates: winter SST, CPR, conn_S36,
##       conn_S40, conn_F22, conn_WBTS, conn_CMTS, era. Every combination:
##       2^8 = 256 models, the empty one being the null model (year random
##       effect only).
##   P2  1983-2008, before the Bigelow: the check on P1. The same without
##       era: 2^7 = 128 models.
## A third period (2004-2016, one set per upstream source with MWRA F22, DFO
## biomass, the WBTS and CMTS indices and accumulation) was fitted and
## dropped: 5 or fewer positive tows per set, most fits separated, terms
## correlated at 0.8-0.9 (docs/methods.md).
##
## SELECTION, within each set and lag rule: AICc (k counts the fixed effects
## and the year random-effect SD). Reported: the best model, every model
## within 2 AICc of it, where the null model ranks, Akaike weights, and each
## term's summed weight beside the number of models that carry it. A model
## with too many parameters for its tows (tows - k - 1 <= 0) would have no
## AICc: it would be fitted, reported and left out of the ranking.
##
## CHECKS
##   on the models within 2 AICc:
##     DHARMa simulated residuals: uniformity and dispersion tests.
##     Drop-one-year: refit with each response year left out and record
##       any term whose sign reverses. Under a single lag each source year
##       feeds one response year, so leaving out a response year leaves out
##       one source year of every term. The rule is on the indicator terms;
##       an era reversal is reported beside it.
##   on every model:
##     separation: the same fixed effects fitted as a plain logistic
##       regression (glm), which warns when fitted probabilities reach 0 or 1;
##     singular fit and the year random-effect SD; every warning the fit
##       raised;
##     the largest correlation (absolute) between the model's terms, on the
##       set's tows (era coded 0/1).
##
## MODEL COUNTS (reporting rule): distinct specifications per period and lag
## rule are P1 256, P2 128. Refits for drop-one-year are counted separately.
##
## FIGURES, as GMB's model comparison (gmb-narw-foraging, R/09_figures.R
## section 3): one per period (P1, P2) and lag rule, dAICc of the models
## within 2 AICc, of each term on its own and of the null model; the other
## period summarised in the caption.
##
## RUN ORDER: after R/05_build_predictors.R (reads its two lag sheets). About
## 770 model fits plus the drop-one-year refits: a few minutes.
##
## INPUTS
##   data/sand_lance/prepared/svsta_tows_with_catch.csv           (R/02_load_svcat.R)
##   data/predictors/predictor_lag_map.csv                        (R/05_build_predictors.R)
##   data/predictors/predictors_lagged_lag{3,4}_with_response.csv  (R/05_build_predictors.R)
##
## OUTPUTS (summaries/hypothesis_test/, plots/hypothesis_test/)
##   layerB_sets.csv               one row per lag rule x set: tows, models, best model, reference rank
##   layerB_models.csv             one row per lag rule x set x model: fit, AICc, weight, problems
##   layerB_coefficients.csv       one row per fitted model x term: odds ratio per SD, 95% Wald interval
##   layerB_term_weights.csv       summed AICc weight of each term per lag rule x set
##   layerB_top_model_checks.csv   models within 2 AICc: DHARMa and drop-one-year
##   layerB_drop_one_year.csv      one row per top model x left-out year
##   layerB_term_correlations.csv  correlation between the terms of each set, on its tows
##   layerB_model_comparison_{P1,P2}_{lag3,lag4}.png
##
## Sectioned. The fits are one loop over lag rule x set, with the models of
## the set fitted inside it; the checks are a second loop over the models
## within 2 AICc. The helpers (section 0) only collect warnings and compute
## AICc.

library(data.table)
library(lme4)
library(DHARMa)
library(ggplot2)


## ===========================================================================
## 0. Setup
## ===========================================================================

out_plots <- "plots/hypothesis_test"
out_tabs  <- "summaries/hypothesis_test"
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
TOP_DELTA <- 2       # models within this many AICc units of the best are checked

## Figure colours and theme, as GMB's 09_figures.R (16:9 slide format).
col_blue <- "#2a78d6"; col_grey <- "#898781"
col_ink  <- "#0b0b0b"; col_ink2 <- "#52514e"; col_grid <- "#e1e0d9"
theme_slide <- theme_minimal(base_size = 15) +
  theme(text = element_text(colour = col_ink),
        axis.text = element_text(colour = col_ink2),
        panel.grid.minor = element_blank(),
        panel.grid.major = element_line(colour = col_grid, linewidth = 0.3),
        plot.title = element_text(face = "bold", size = 18),
        plot.title.position = "plot", plot.caption.position = "plot",
        plot.subtitle = element_text(colour = col_ink2, size = 13),
        plot.caption  = element_text(colour = col_ink2, size = 11, hjust = 0),
        legend.position = "bottom",
        plot.background = element_rect(fill = "white", colour = NA))

## Short names for the printed tables only (the CSVs keep the full names).
SHORT <- c(sst_wint_SBNMS = "SST", cpr_cfin_WGoM = "CPR",
           conn_S36 = "cS36", conn_S40 = "cS40", conn_F22 = "cF22",
           conn_WBTS = "cWBTS", conn_CMTS = "cCMTS")
shorten <- function(x) {
  for (v in names(SHORT)) x <- gsub(v, SHORT[[v]], x, fixed = TRUE)
  x
}

## fit_binom(): one binomial GLMM. Warnings (convergence, for example) and
## messages (a singular fit) are collected rather than printed, so they can be
## reported beside the model. A model that cannot be fitted at all returns
## fit = NULL and its error message. (As in step 07.)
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

## glm_check(): the same fixed effects as a plain logistic regression, kept
## only for its warnings. "fitted probabilities numerically 0 or 1 occurred"
## is the standard sign of separation.
glm_check <- function(formula, data) {
  notes <- character(0)
  tryCatch(
    withCallingHandlers(
      glm(formula, data = data, family = binomial),
      warning = function(w) { notes <<- c(notes, conditionMessage(w)); invokeRestart("muffleWarning") }),
    error = function(e) { notes <<- c(notes, paste("ERROR:", conditionMessage(e))) })
  paste(unique(notes), collapse = " | ")
}

## AICc from a fitted model and the number of tows; NA when the model has
## too many parameters for its tows (the correction divides by n - k - 1).
aicc_of <- function(fit, n) {
  ll <- logLik(fit); k <- attr(ll, "df")
  if (n - k - 1 <= 0) return(NA_real_)
  -2 * as.numeric(ll) + 2 * k + 2 * k * (k + 1) / (n - k - 1)
}


## ===========================================================================
## 1. The response: spring bank tows
## ===========================================================================
## Spring, valid tows starting or ending within 2 km of the 40 m bank polygon
## sl = 1 if the tow caught sand lance.

tows <- fread(TOWS_CSV)
bank <- tows[tow_valid == TRUE & season == "spring" & bank_2km == TRUE,
             .(tow_key, year, sl = as.integer(sand_lance_catch_num > 0))]
bank[, era    := factor(ifelse(year >= GEAR_YEAR, "Bigelow", "Albatross IV"),
                        levels = c("Albatross IV", "Bigelow"))]
bank[, year_f := factor(year)]
cat("\n--- response ---\n")
cat("spring bank tows:", nrow(bank), " positive:", sum(bank$sl), " years:", uniqueN(bank$year), "\n")


## ===========================================================================
## 2. Each annual indicator on each tow, per lag rule
## ===========================================================================
## Step 05's two sheets hold every indicator after its lag, one row per
## response year. Joined to the bank tows of that year: each tow appears once
## per lag rule. Bottom temperature is not in layer B (it acts on catchability).

lag_map     <- fread(LAG_MAP_CSV)
annual_vars <- lag_map[grain == "year", variable]
lag3 <- fread(LAG3_CSV)
lag4 <- fread(LAG4_CSV)

w3 <- lag3[, c("response_year", annual_vars), with = FALSE]
w3[, lag_rule := "lag 3"]
w4 <- lag4[, c("response_year", annual_vars), with = FALSE]
w4[, lag_rule := "lag 4"]
wide <- rbind(w3, w4, use.names = TRUE)
setnames(wide, "response_year", "year")
cat("\n--- indicator values ---\n")
cat("lag rule x response year rows:", nrow(wide), "\n")

tow_vals <- merge(bank, wide, by = "year", allow.cartesian = TRUE)
cat("bank tows x lag rules:", nrow(tow_vals), " (expected", 2 * nrow(bank), ")\n")
if (nrow(tow_vals) != 2 * nrow(bank)) stop("a bank tow year is missing from the lag sheets")


## ===========================================================================
## 3. The sets and their models
## ===========================================================================

P12_TERMS <- c("sst_wint_SBNMS", "cpr_cfin_WGoM",
               "conn_S36", "conn_S40", "conn_F22", "conn_WBTS", "conn_CMTS")

set_info <- data.table(
  set        = c("P1", "P2"),
  role       = c("result", "check on P1"),
  years_span = c("1983-2016", "1983-2008"),
  first_year = c(1983L, 1983L),
  last_year  = c(2016L, 2008L),
  uses_era   = c(TRUE, FALSE))

## The indicators each set's tows must all have (era needs no data).
set_terms <- rbind(
  data.table(set = "P1", variable = P12_TERMS),
  data.table(set = "P2", variable = P12_TERMS))
if (!all(set_terms$variable %in% annual_vars)) stop("a set term is not an annual indicator in the lag map")

## Period 1: every combination of the eight candidates, from no terms (the
## null model) to all eight. combn() lists every choice of m terms.
p1_cands  <- c(P12_TERMS, "era")
p1_models <- list(character(0))
for (m in seq_along(p1_cands)) p1_models <- c(p1_models, combn(p1_cands, m, simplify = FALSE))

## Period 2: the same without era.
p2_models <- list(character(0))
for (m in seq_along(P12_TERMS)) p2_models <- c(p2_models, combn(P12_TERMS, m, simplify = FALSE))

## One table of every model: set, id, its terms as text ("(none)" = null).
models_by_set <- list(P1 = p1_models, P2 = p2_models)
spec_rows <- list()
for (s in names(models_by_set)) {
  ms <- models_by_set[[s]]
  labels <- vapply(ms, function(t) if (length(t) == 0) "(none)" else paste(t, collapse = " + "), "")
  spec_rows[[s]] <- data.table(set = s, model_id = seq_along(ms), terms = labels, n_terms = lengths(ms))
}
model_specs <- rbindlist(spec_rows)

## The reference model each set's ranking is read against (the null model),
## and the starting model (the fullest).
model_specs[, reference := n_terms == 0]
model_specs[, starting := (set == "P1" & n_terms == 8) | (set == "P2" & n_terms == 7)]

cat("\n--- sets and models ---\n")
print(model_specs[, .(models = .N, starting = sum(starting), reference = terms[reference]), by = set],
      row.names = FALSE)
spec_count <- model_specs[, .(distinct_specifications = uniqueN(terms)),
                          by = .(period = substr(set, 1, 2))]
print(spec_count, row.names = FALSE)
if (!identical(spec_count$distinct_specifications, c(256L, 128L))) {
  stop("expected 256 and 128 distinct specifications")
}


## ===========================================================================
## 4. Fit every model of every set, at lag 3 and at lag 4
## ===========================================================================
## For each lag rule x set, in order:
##   a. the set's tows: inside its years, with a value for every term
##   b. whether there is anything to fit (positive and negative tows)
##   c. era: estimable only if the tows span both eras; if not, it is dropped
##      from every model of the set and that is reported
##   d. z-scores over the set's tows
##   e. correlations between the set's terms on those tows
##   f. every model: GLMM, AICc, coefficients, separation (glm), singular
##      fit, year random-effect SD, warnings, largest correlation

jobs <- CJ(lag_rule = c("lag 3", "lag 4"), set = set_info$set, sorted = FALSE)
cat("\nlag rule x set jobs:", nrow(jobs), " models per lag rule:", nrow(model_specs), "\n")

fit_rows  <- list()
coef_rows <- list()
cor_rows  <- list()
set_rows  <- list()
set_data  <- list()   # the z-scored tows of each lag rule x set, for the checks in section 6

for (j in seq_len(nrow(jobs))) {

  lr    <- jobs$lag_rule[j]
  s     <- jobs$set[j]
  si    <- set_info[set == s]
  vars  <- set_terms[set == s, variable]
  specs <- model_specs[set == s]

  ## a. the set's tows
  d <- tow_vals[lag_rule == lr & year >= si$first_year & year <= si$last_year]
  n_in_years <- nrow(d)
  has_all <- complete.cases(d[, ..vars])
  d <- d[has_all]
  n_pos <- sum(d$sl)
  cat(sprintf("[%2d/%d] %s  %-12s tows in years %2d, with every term %2d (%2d positive)",
              j, nrow(jobs), lr, s, n_in_years, nrow(d), n_pos))

  set_row <- data.table(lag_rule = lr, set = s, role = si$role, years_span = si$years_span,
                        tows_in_years = n_in_years,
                        tows = nrow(d), positives = n_pos, years_used = uniqueN(d$year),
                        first_resp_year = if (nrow(d) > 0) min(d$year) else NA_integer_,
                        last_resp_year  = if (nrow(d) > 0) max(d$year) else NA_integer_,
                        tows_2009on = sum(d$year >= GEAR_YEAR),
                        pos_2009on  = sum(d$sl == 1 & d$year >= GEAR_YEAR),
                        models = nrow(specs), set_note = "")

  ## b. nothing to fit: every model of the set is reported as not fitted
  if (n_pos == 0 || n_pos == nrow(d)) {
    msg <- if (n_pos == 0) "not fitted: no positive tow" else "not fitted: no negative tow"
    set_row[, set_note := msg]
    set_rows[[j]] <- set_row
    fit_rows[[j]] <- specs[, .(lag_rule = lr, set, model_id, terms, terms_used = terms,
                               n_terms, reference, starting, n_tows = nrow(d), status = msg)]
    cat("  ", msg, "\n")
    next
  }

  ## c. era
  drop_era <- si$uses_era && uniqueN(d$era) < 2
  if (drop_era) {
    set_row[, set_note := paste0("one era only (", as.character(d$era[1]),
                                 "): era dropped from every model of the set")]
  }

  ## d. z-scores over the set's tows
  for (v in vars) {
    v_sd <- sd(d[[v]])
    if (v_sd == 0) stop(v, " is constant over the tows of ", s, " (", lr, ")")
    set(d, j = v, value = (d[[v]] - mean(d[[v]])) / v_sd)
  }
  set_data[[paste(lr, s)]] <- d

  ## e. correlations between the set's terms on its tows (era coded 0/1)
  cor_in <- d[, ..vars]
  if (si$uses_era && !drop_era) cor_in[, era := as.integer(d$era == "Bigelow")]
  cm <- cor(cor_in)
  cl <- as.data.table(as.table(cm))
  setnames(cl, c("term_1", "term_2", "r"))
  cl <- cl[as.character(term_1) < as.character(term_2)]
  cor_rows[[j]] <- cbind(data.table(lag_rule = lr, set = s), cl)

  ## f. every model of the set
  job_fits  <- list()
  job_coefs <- list()
  for (i in seq_len(nrow(specs))) {
    sp    <- specs[i]
    terms <- if (sp$n_terms == 0) character(0) else strsplit(sp$terms, " + ", fixed = TRUE)[[1]]
    if (drop_era) terms <- setdiff(terms, "era")
    terms_used <- if (length(terms) == 0) "(none)" else paste(terms, collapse = " + ")
    rhs     <- if (length(terms) == 0) "1" else terms
    f_mixed <- reformulate(c(rhs, "(1 | year_f)"), response = "sl")
    f_glm   <- reformulate(rhs, response = "sl")

    fb        <- fit_binom(f_mixed, d)
    glm_notes <- glm_check(f_glm, d)
    row <- data.table(lag_rule = lr, set = s, model_id = sp$model_id, terms = sp$terms,
                      terms_used = terms_used, n_terms = length(terms),
                      reference = sp$reference, starting = sp$starting, n_tows = nrow(d))

    if (is.null(fb$fit)) {
      row[, `:=`(status = "not fitted: model error", notes = fb$notes, glm_notes = glm_notes)]
      job_fits[[i]] <- row
      next
    }
    m <- fb$fit

    ## coefficients; summary() can warn about the Hessian, kept as a note
    coef_notes <- character(0)
    co <- withCallingHandlers(summary(m)$coefficients,
                              warning = function(w) {
                                coef_notes <<- c(coef_notes, conditionMessage(w))
                                invokeRestart("muffleWarning")
                              })
    ct <- data.table(term = rownames(co), estimate = co[, "Estimate"],
                     se = co[, "Std. Error"], p_wald = co[, "Pr(>|z|)"])
    ct[term == "eraBigelow", term := "era"]
    ct <- ct[term != "(Intercept)"]
    if (nrow(ct) > 0) {
      job_coefs[[i]] <- cbind(data.table(lag_rule = lr, set = s, model_id = sp$model_id,
                                         terms_used = terms_used), ct)
    }

    ## the largest correlation between the model's terms
    max_r <- NA_real_
    if (length(terms) >= 2) {
      sub_cm <- cm[terms, terms]
      max_r  <- max(abs(sub_cm[upper.tri(sub_cm)]))
    }

    all_notes <- c(fb$notes[fb$notes != ""], unique(coef_notes))
    aicc <- aicc_of(m, nrow(d))
    row[, `:=`(
      status         = if (is.na(aicc)) "fitted, AICc undefined (tows - k - 1 <= 0)" else "fitted",
      loglik         = as.numeric(logLik(m)),
      k              = attr(logLik(m), "df"),
      aicc           = aicc,
      singular       = isSingular(m),
      year_sd        = as.data.frame(VarCorr(m))$sdcor[1],
      max_abs_coef   = if (nrow(ct) > 0) max(abs(ct$estimate)) else NA_real_,
      max_se         = if (nrow(ct) > 0) max(ct$se) else NA_real_,
      max_abs_r      = max_r,
      glm_separation = grepl("fitted probabilities numerically 0 or 1", glm_notes, fixed = TRUE),
      glm_notes      = glm_notes,
      notes          = paste(all_notes, collapse = " | "))]
    job_fits[[i]] <- row
  }

  jf <- rbindlist(job_fits, use.names = TRUE, fill = TRUE)
  fit_rows[[j]]  <- jf
  coef_rows[[j]] <- rbindlist(job_coefs, use.names = TRUE)
  set_rows[[j]]  <- set_row
  cat(sprintf("  fitted %d of %d  (AICc undefined %d, separation %d, singular %d)%s\n",
              sum(startsWith(jf$status, "fitted")), nrow(jf),
              sum(jf$status != "fitted" & startsWith(jf$status, "fitted")),
              sum(jf$glm_separation, na.rm = TRUE), sum(jf$singular, na.rm = TRUE),
              ifelse(drop_era, "  [one era: era dropped]", "")))
}

fits  <- rbindlist(fit_rows,  use.names = TRUE, fill = TRUE)
coefs <- rbindlist(coef_rows, use.names = TRUE)
cors  <- rbindlist(cor_rows,  use.names = TRUE)
sets  <- rbindlist(set_rows,  use.names = TRUE)
cat("\nmodel rows:", nrow(fits), " fitted:", sum(startsWith(fits$status, "fitted")),
    " ranked (AICc defined):", sum(fits$status == "fitted"), "\n")

coefs[, `:=`(odds_ratio = exp(estimate),
             or_lo95    = exp(estimate - 1.96 * se),
             or_hi95    = exp(estimate + 1.96 * se))]


## ===========================================================================
## 5. Rank by AICc within each lag rule x set
## ===========================================================================
## Only models with an AICc are ranked. delta = AICc - the set's lowest;
## Akaike weight = exp(-delta/2) over the set's sum; top = within 2 AICc.

fits[, ranked := status == "fitted"]
fits[ranked == TRUE, delta_aicc := aicc - min(aicc), by = .(lag_rule, set)]
fits[ranked == TRUE, weight := exp(-delta_aicc / 2) / sum(exp(-delta_aicc / 2)), by = .(lag_rule, set)]
fits[ranked == TRUE, rank := frank(aicc, ties.method = "min"), by = .(lag_rule, set)]
fits[, top := ranked & !is.na(delta_aicc) & delta_aicc <= TOP_DELTA]

## Each term's summed weight: the weights of the ranked models that carry it,
## beside how many of the set's ranked models carry it (half of them, in sets
## of every combination). Written to the CSV and printed, not plotted: a term
## with no effect still collects a sizeable sum, so the figures show dAICc
## instead (section 8).
membership <- fits[ranked == TRUE & n_terms > 0,
                   .(term = strsplit(terms_used, " + ", fixed = TRUE)[[1]]),
                   by = .(lag_rule, set, model_id)]
membership <- merge(membership, fits[ranked == TRUE, .(lag_rule, set, model_id, weight)],
                    by = c("lag_rule", "set", "model_id"))
term_weights <- membership[, .(summed_weight = sum(weight), models_with_term = .N),
                           by = .(lag_rule, set, term)]
models_ranked <- fits[ranked == TRUE, .(models_ranked = .N), by = .(lag_rule, set)]
term_weights <- merge(term_weights, models_ranked, by = c("lag_rule", "set"))
setorder(term_weights, lag_rule, set, -summed_weight)

## The set summary: counts, best model, reference model.
set_counts <- fits[, .(models_ranked  = sum(ranked),
                       aicc_undefined = sum(startsWith(status, "fitted, AICc undefined")),
                       not_fitted     = sum(startsWith(status, "not fitted")),
                       within_2       = sum(top),
                       separation     = sum(glm_separation, na.rm = TRUE),
                       singular_fits  = sum(singular, na.rm = TRUE)),
                   by = .(lag_rule, set)]
best_rows <- fits[ranked == TRUE & rank == 1,
                  .(best_model = paste(terms_used, collapse = " ; "), best_weight = weight[1]),
                  by = .(lag_rule, set)]
ref_rows  <- fits[reference == TRUE,
                  .(reference_model = terms_used, reference_rank = rank, reference_delta = delta_aicc),
                  by = .(lag_rule, set)]
sets <- merge(sets, set_counts, by = c("lag_rule", "set"), all.x = TRUE)
sets <- merge(sets, best_rows,  by = c("lag_rule", "set"), all.x = TRUE)
sets <- merge(sets, ref_rows,   by = c("lag_rule", "set"), all.x = TRUE)
sets[, set := factor(set, levels = set_info$set)]
setorder(sets, lag_rule, set)
sets[, set := as.character(set)]


## ===========================================================================
## 6. Checks on the models within 2 AICc: DHARMa and drop-one-year
## ===========================================================================
## Each top model is refitted on its set's tows (the same fit as section 4),
## its residuals simulated, then refitted with each response year left out.
## A left-out year is not refitted, and is recorded, when the rest has no
## positive tow, or when the model carries era and the rest has one era.

top_fits <- fits[top == TRUE]
cat("\n--- checks: models within", TOP_DELTA, "AICc ---\n")
cat("models to check:", nrow(top_fits), "\n")

check_rows <- list()
drop_rows  <- list()

for (i in seq_len(nrow(top_fits))) {
  tf      <- top_fits[i]
  d       <- set_data[[paste(tf$lag_rule, tf$set)]]
  terms   <- if (tf$n_terms == 0) character(0) else strsplit(tf$terms_used, " + ", fixed = TRUE)[[1]]
  rhs     <- if (length(terms) == 0) "1" else terms
  f_mixed <- reformulate(c(rhs, "(1 | year_f)"), response = "sl")

  m <- fit_binom(f_mixed, d)$fit
  sim    <- suppressMessages(simulateResiduals(m, n = N_SIM, seed = SIM_SEED))
  p_unif <- testUniformity(sim, plot = FALSE)$p.value
  p_disp <- testDispersion(sim, plot = FALSE)$p.value

  b_full <- fixef(m)[-1]
  names(b_full)[names(b_full) == "eraBigelow"] <- "era"

  model_drops <- list()
  for (y in sort(unique(d$year))) {
    train <- d[year != y]
    ok <- FALSE; rev_terms <- character(0); era_rev <- FALSE; note_y <- ""
    if (sum(train$sl) == 0) {
      note_y <- "no positive tow without this year"
    } else if ("era" %in% terms && uniqueN(train$era) < 2) {
      note_y <- "one era without this year"
    } else if (length(terms) == 0) {
      ok <- TRUE                       # the null model has no term to reverse
    } else {
      r <- fit_binom(f_mixed, train)
      note_y <- r$notes
      if (!is.null(r$fit)) {
        ok  <- TRUE
        b_k <- fixef(r$fit)[-1]
        names(b_k)[names(b_k) == "eraBigelow"] <- "era"
        reversed  <- names(b_full)[which(sign(b_k[names(b_full)]) != sign(b_full))]
        rev_terms <- setdiff(reversed, "era")
        era_rev   <- "era" %in% reversed
      }
    }
    model_drops[[length(model_drops) + 1]] <- data.table(
      lag_rule = tf$lag_rule, set = tf$set, model_id = tf$model_id, terms_used = tf$terms_used,
      left_out_year = y, tows_left_out = sum(d$year == y), pos_left_out = sum(d[year == y, sl]),
      refit_ok = ok, reversed_terms = paste(rev_terms, collapse = " "), era_reversed = era_rev,
      notes = trimws(note_y))
  }
  dr <- rbindlist(model_drops)
  drop_rows[[i]] <- dr

  reversed_any <- unique(unlist(strsplit(dr$reversed_terms, " ", fixed = TRUE)))
  reversed_any <- reversed_any[reversed_any != ""]
  check_rows[[i]] <- data.table(
    lag_rule = tf$lag_rule, set = tf$set, model_id = tf$model_id, terms_used = tf$terms_used,
    delta_aicc = tf$delta_aicc, weight = tf$weight,
    dharma_uniformity_p = p_unif, dharma_dispersion_p = p_disp,
    drop_years_ok = sum(dr$refit_ok), drop_years_not_refitted = sum(!dr$refit_ok),
    drop_reverse_n = sum(dr$reversed_terms != ""),
    drop_reverse_years = paste(dr[reversed_terms != "", left_out_year], collapse = " "),
    drop_reversed_terms = paste(reversed_any, collapse = " "),
    era_reverse_years = paste(dr[era_reversed == TRUE, left_out_year], collapse = " "),
    drop_one_year_pass = sum(dr$reversed_terms != "") == 0)
}

checks <- rbindlist(check_rows, use.names = TRUE)
drops  <- rbindlist(drop_rows,  use.names = TRUE)
cat("drop-one-year refit rows:", nrow(drops), " refitted:", sum(drops$refit_ok),
    " not refitted:", sum(!drops$refit_ok), "\n")


## ===========================================================================
## 7. Print
## ===========================================================================

cat("\n--- sets: tows, models, best model by AICc (lag 3, then lag 4) ---\n")
print(sets[, .(lag_rule, set, tows = paste0(positives, "/", tows),
               from2009 = paste0(pos_2009on, "/", tows_2009on),
               models, ranked = models_ranked, no_aicc = aicc_undefined, not_fit = not_fitted,
               within2 = within_2, sep = separation, sing = singular_fits,
               ref_rank = reference_rank, ref_delta = round(reference_delta, 1))],
      row.names = FALSE)
cat("(tows: positive / tows used; ref = the null model; P2 is the check on P1)\n")
cat("\nbest model per set:\n")
print(sets[, .(lag_rule, set, best_model = shorten(best_model), weight = round(best_weight, 2))],
      row.names = FALSE)
cat("\nset notes:\n")
print(sets[set_note != "", .(lag_rule, set, set_note)], row.names = FALSE)

cat("\n--- models within", TOP_DELTA, "AICc, with their checks ---\n")
top_print <- merge(
  top_fits[, .(lag_rule, set, model_id, model = shorten(terms_used), k,
               dAICc = round(delta_aicc, 2), w = round(weight, 2),
               sep = glm_separation, sing = singular, max_r = round(max_abs_r, 2))],
  checks[, .(lag_rule, set, model_id, unif = round(dharma_uniformity_p, 2),
             disp = round(dharma_dispersion_p, 2), rev_years = drop_reverse_years,
             rev_terms = shorten(drop_reversed_terms), drop1 = drop_one_year_pass)],
  by = c("lag_rule", "set", "model_id"))
top_print[, set := factor(set, levels = set_info$set)]
setorder(top_print, lag_rule, set, dAICc)
print(top_print[, !"model_id"], row.names = FALSE)

cat("\n--- odds ratio per SD in the best model of each set ---\n")
best_coefs <- merge(coefs, fits[ranked == TRUE & rank == 1, .(lag_rule, set, model_id)],
                    by = c("lag_rule", "set", "model_id"))
print(best_coefs[, .(lag_rule, set, term = shorten(term), OR = signif(odds_ratio, 3),
                     lo = signif(or_lo95, 3), hi = signif(or_hi95, 3), p_wald = signif(p_wald, 2))],
      row.names = FALSE)

cat("\n--- summed AICc weight per term (models carrying it / models ranked) ---\n")
print(term_weights[, .(lag_rule, set, term = shorten(term), weight = round(summed_weight, 2),
                       carried_by = paste0(models_with_term, "/", models_ranked))],
      row.names = FALSE)

cat("\n--- problems to report: every model with an error, no AICc or a fit warning ---\n")
SINGULAR_MSG <- "boundary (singular) fit: see help('isSingular')"
problems <- fits[status != "fitted" | (!is.na(notes) & notes != "" & notes != SINGULAR_MSG),
                 .(lag_rule, set, model = shorten(terms_used), status, notes = substr(notes, 1, 90))]
cat("rows:", nrow(problems), "(singular fits and separation are counted per set above)\n")
print(problems, row.names = FALSE)


## ===========================================================================
## 8. Figures: model comparison, P1 and P2, one per period and lag rule (as GMB's)
## ===========================================================================
## The layout of GMB's model comparison (gmb-narw-foraging, R/09_figures.R
## section 3). Shown, picked from the table (not by hand): every model within
## 2 AICc of the best, each term on its own, and the null model, so the best
## model is always on the figure. dAICc from the best: shaded 0-2 = as good
## as the best. The vertical line marks the null model (no predictors, the
## year random effect only): a model to its right does worse than giving
## every tow the same probability. Colour: whether the model contains winter
## SST, the term that leads P1. The caption summarises the other period at
## the same lag (P2 on the P1 figure, P1 on the P2 figure; P2 is the check
## on P1). Every model is in layerB_models.csv.

## Plain names for the figures.
PLAIN <- c(sst_wint_SBNMS = "winter SST", cpr_cfin_WGoM = "CPR C. fin",
           conn_S36 = "connectivity S36", conn_S40 = "connectivity S40",
           conn_F22 = "connectivity F22", conn_WBTS = "connectivity WBTS",
           conn_CMTS = "connectivity CMTS", era = "vessel era")
plain_name <- function(terms_used) {
  v <- strsplit(terms_used, " + ", fixed = TRUE)[[1]]
  if (identical(v, "(none)")) "No predictors" else paste(PLAIN[v], collapse = " + ")
}

## How each period is described on its own figure and in the other's caption.
FIG_TEXT <- data.table(
  set     = c("P1", "P2"),
  title   = c("P1", "P2, the check on P1"),
  terms   = c("winter SST, CPR, five connectivities and vessel era",
              "winter SST, CPR and five connectivities (no vessel era: every tow is Albatross IV)"),
  caption = c("For comparison, P1 (%s, %d tows, %d with sand lance; %d combinations, with vessel era): %s;\n%d models within 2 AICc%s.",
              "Check, P2 (%s, before the 2009 vessel change; %d tows, %d with sand lance; %d combinations, no vessel era): %s;\n%d models within 2 AICc%s."))

fig_jobs <- CJ(set = c("P1", "P2"), lag_rule = c("lag 3", "lag 4"), sorted = FALSE)

for (f in seq_len(nrow(fig_jobs))) {

  s     <- fig_jobs$set[f]
  lr    <- fig_jobs$lag_rule[f]
  other <- if (s == "P1") "P2" else "P1"

  ## this period: the models shown, best at the top
  m      <- fits[set == s & lag_rule == lr & ranked == TRUE]
  m_set  <- sets[set == s & lag_rule == lr]
  shown  <- m[delta_aicc <= TOP_DELTA | n_terms <= 1]
  shown[, name := vapply(terms_used, plain_name, "")]
  shown[, contains := ifelse(grepl("sst_wint_SBNMS", terms_used, fixed = TRUE),
                             "Contains winter SST", "Does not")]
  setorder(shown, delta_aicc)
  shown[, name := factor(name, levels = rev(name))]
  null_d <- m[n_terms == 0, delta_aicc]
  cat(s, lr, "figure:", nrow(shown), "of", nrow(m), "models shown\n")

  ## the other period at the same lag, for the caption
  o      <- fits[set == other & lag_rule == lr & ranked == TRUE]
  o_set  <- sets[set == other & lag_rule == lr]
  o_best <- o[rank == 1, terms_used][1]
  o_null <- o[n_terms == 0, delta_aicc]
  o_best_text <- if (o_null == 0) "the no-predictor model is the best" else
                 sprintf("best = %s; no-predictor model %.1f AICc behind it", plain_name(o_best), o_null)
  ## winter SST alone, unless it is the other period's best model (named already)
  o_sst <- o[terms_used == "sst_wint_SBNMS", delta_aicc]
  o_sst_text <- if (o_sst == 0) "" else sprintf("; winter SST alone %.1f AICc behind the best", o_sst)
  cap <- sprintf(FIG_TEXT[set == other, caption],
                 o_set$years_span, o_set$tows, o_set$positives, nrow(o), o_best_text,
                 o[delta_aicc <= TOP_DELTA, .N], o_sst_text)

  ## scale_y_discrete() is declared up front: the shaded band and the label
  ## are drawn first (to sit behind the data) with numeric y positions, and
  ## without an explicit discrete scale the y-axis would become continuous.
  p_cmp <- ggplot(shown, aes(delta_aicc, name, colour = contains)) +
    scale_y_discrete() +
    annotate("rect", xmin = 0, xmax = 2, ymin = -Inf, ymax = Inf, fill = "grey93") +
    geom_vline(xintercept = null_d, colour = col_grey, linewidth = 0.5) +
    annotate("text", x = null_d, y = nrow(shown) + 0.5, label = "no-predictor model",
             hjust = -0.05, vjust = 0, colour = col_ink2, size = 3.8) +
    coord_cartesian(clip = "off") +
    geom_segment(aes(x = 0, xend = delta_aicc, yend = name), linewidth = 0.6) +
    geom_point(size = 3) +
    scale_colour_manual(values = c("Contains winter SST" = col_blue, "Does not" = col_grey), name = NULL) +
    labs(title    = sprintf("Model comparison, %s, %s -- sand lance in the spring survey on Stellwagen Bank",
                            FIG_TEXT[set == s, title], lr),
         subtitle = sprintf(paste0(
           "%s: %d-%d, %d spring bank tows (%d with sand lance), %d combinations of %s.\n",
           "Binomial GLMM with a year random effect; CPR and connectivity at %s, winter SST unlagged; dAICc from the best model.\n",
           "Shaded = within 2 (as good as the best). Shown: models within 2, each term alone, no predictors; full table in layerB_models.csv."),
           s, m_set$first_resp_year, m_set$last_resp_year, m_set$tows, m_set$positives, nrow(m),
           FIG_TEXT[set == s, terms], lr),
         x = "dAICc (lower = more support)", y = NULL, caption = cap) +
    theme_slide

  ggsave(file.path(out_plots, paste0("layerB_model_comparison_", s, "_", sub(" ", "", lr), ".png")),
         p_cmp, width = 13.33, height = 7.5, dpi = 200, bg = "white")
}


## ===========================================================================
## 9. Write
## ===========================================================================

fwrite(sets,         file.path(out_tabs, "layerB_sets.csv"))
fwrite(fits,         file.path(out_tabs, "layerB_models.csv"))
fwrite(coefs,        file.path(out_tabs, "layerB_coefficients.csv"))
fwrite(term_weights, file.path(out_tabs, "layerB_term_weights.csv"))
fwrite(checks,       file.path(out_tabs, "layerB_top_model_checks.csv"))
fwrite(drops,        file.path(out_tabs, "layerB_drop_one_year.csv"))
fwrite(cors,         file.path(out_tabs, "layerB_term_correlations.csv"))
cat("\nwrote layerB_sets (", nrow(sets), "), layerB_models (", nrow(fits), "), layerB_coefficients (",
    nrow(coefs), "), layerB_term_weights (", nrow(term_weights), "), layerB_top_model_checks (",
    nrow(checks), "), layerB_drop_one_year (", nrow(drops), "), layerB_term_correlations (",
    nrow(cors), ") ->", out_tabs, "\n")
cat("wrote layerB_model_comparison_{P1,P2}_{lag3,lag4}.png ->", out_plots, "\n")
