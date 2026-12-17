# Results

The statistical results, step by step. The design and the model are described in [`methods.md`](methods.md); a plain-language reading is in [`findings.md`](findings.md). Tables are in `summaries/` and figures in `plots/`, both written by the pipeline.

**Short answer.** Over 1983–2016, winter SST at the sanctuary is the best single predictor of whether a spring tow on Stellwagen Bank catches sand lance: colder winters, more sand lance. It is the best model at both lags, 3.6 AICc ahead of the model with no predictors, with an odds ratio of 0.34 per SD (0.86 °C). It does not pass the correction for testing 17 indicators, and before the 2009 vessel change (1983–2008) it does no better than no predictors. None of the prey or delivery indicators (hypotheses A and E) shows support: alone, most do worse than no predictors, and at lag 3 the connectivity terms run the opposite way to the hypothesis. The record allows little more: 44 bank tows in 31 years, 19 with sand lance, and prey records that mostly start after 1999.

---

## 1. The response (steps 01 and 02)

**Tows.** 1,003 tows in survey strata 1260 and 3610 (fall 517, spring 486); 985 valid after the 18 tows that caught nothing at all are set aside. On the bank (start or end within 2 km of the 40 m polygon):

| Season | Vessel | Tows | With sand lance | Share | Years |
|---|---|---:|---:|---:|---:|
| spring | *Albatross IV*, 1968–2008 | 31 | 15 | 48% | 23 |
| spring | *Henry B. Bigelow*, 2009–2025 | 13 | 4 | 31% | 8 |
| fall | *Albatross IV* | 36 | 16 | 44% | 25 |
| fall | *Henry B. Bigelow* | 8 | 0 | 0% | 6 |

**Spring catches.** Positive catches range from 1 to 30,052 fish; three tows hold 84% of the 70,232 sand lance caught. The median positive catch is 551 on the *Albatross IV* and 11.5 on the *Bigelow*, the largest 30,052 and 144. The share of tows with sand lance changed less (48% to 31%). Most years have one bank tow: 23 years have one, 4 have two, 3 have three and 1 has four.

**Output.** `data/sand_lance/prepared/svsta_tows.csv` (every tow, with the sanctuary and bank flags) and `svsta_tows_with_catch.csv` (with sand lance, herring and mackerel catch, real zeros, and `tow_valid`).

---

## 2. Indicators and their coverage (steps 03–06)

**CPR index (step 04).** 1,029 samples in the download box, 750 in strata 35 and 36, 327 in twilight, 423 used (182 day, 241 night, 79 zeros), in 50 biological years, 1961–2013. The model explains 50% of deviance; night catches are 1.96 times day catches (95% 1.39–2.77). Residuals are overdispersed (DHARMa dispersion ratio 2.95), as in the Western Scotian Shelf index, because samples from one crossing are not independent. Nine years rest on 1–3 samples and are kept and flagged. The highest year, 2004 (z = +2.6), rests on two daytime samples from one crossing; through the lag it reaches 2007 and 2008, one tow each. Figures: `plots/cpr/`.

**MWRA F22 index (step 03).** Seasonal curve, event anomalies and annual index for F22 and F29. Figures: `plots/mwra/`.

**Coverage (step 06).** Spring bank tows each indicator reaches after its lag (lag 3; lag 4 is within one year of it):

| Indicator | Years | Tows | With sand lance | Of which before 2009 |
|---|---:|---:|---:|---:|
| Bottom temperature (at the tow) | 29 | 36 | 16 | 13 |
| CPR *C. finmarchicus* | 27 | 40 | 16 | 14 |
| Winter SST | 22 | 34 | 15 | 11 |
| Each connectivity term | 21 | 33 | 15 | 13 |
| DFO biomass, strata 36 or 40 | 14 | 22 | 7 | 3 |
| MWRA F22 | 13 | 20 | 7 | 3 |
| WBTS *Calanus* Index | 10 | 15 | 6 | 2 |
| CMTS *Calanus* Index | 7 | 10 | 3 | 0 |
| Accumulation, strata 36 or 40 | 11 | 19 | 5 | 3 |
| Accumulation, WBTS | 7 | 12 | 4 | 2 |
| Accumulation, CMTS | 4 | 7 | 1 | 0 |

The indicators fall into two groups. Bottom temperature, the CPR, winter SST and connectivity reach back before 1990 and 13–16 tows with sand lance. Everything else starts in 1999–2008 and reaches 7 or fewer, at most 3 of them before 2009. At lag 4 the CMTS accumulation reaches 6 tows and none with sand lance.

**The two periods of the model comparison** (both lags): P1, 1983–2016, 31 tows (13 with sand lance) in 19 years, of which 10 tows (2 with sand lance) from 2009; P2, 1983–2008, 21 tows (11 with sand lance) in 14 years.

**Outputs.** `data/predictors/` (every indicator per year, the lag map, the lagged tables beside the response); `summaries/availability/` (`availability_by_indicator.csv`, `_by_hypothesis.csv`, `_pairs.csv`, `_periods.csv`). Figures: `plots/availability/` (`availability_native.png`, `availability_lagged.png`, `availability_pairs.png`).

---

## 3. Layer A: each indicator alone (step 07)

**Model.** Each indicator alone against the null model (year random effect only) on the same tows. Rules: Holm-adjusted p < 0.05 across the 17 indicators of the lag; cross-validation (leave-one-year-out) skill > 0 (held-out log-likelihood minus the null model's); no left-out year reverses the sign.

**Result. No indicator passes all three rules at either lag.**

Lag 3:

| Indicator | Tows (with sand lance) | Odds ratio per SD (95%) | p | Holm p | Skill | Years reversing |
|---|---|---|---|---|---|---|
| Winter SST | 34 (15) | 0.37 (0.15–0.89) | 0.014 | 0.23 | +2.42 | 0 |
| Bottom temperature | 36 (16) | 0.83 (0.40–1.7) | 0.64 | 1 | −1.90 | 1 |
| DFO biomass, stratum 36 | 22 (7) | 1.0 (0.39–2.6) | 1.00 | 1 | −1.42 | 8 |
| DFO biomass, stratum 40 | 22 (7) | 0.95 (0.37–2.5) | 0.92 | 1 | −1.60 | 4 |
| WBTS *Calanus* Index | 15 (6) | 0.04 (0.00005–29) | 0.047 | 0.61 | −5.44 | 0 |
| CMTS *Calanus* Index | 10 (3) | 0.0003 (10⁻¹⁰–720) | 0.13 | 1 | −11.6 | 0 |
| CPR *C. finmarchicus* | 40 (16) | 1.4 (0.63–3.1) | 0.38 | 1 | −0.99 | 0 |
| MWRA F22 | 20 (7) | 0.21 (0.05–0.94) | 0.013 | 0.22 | +0.06 | 0 |
| Connectivity, stratum 36 | 33 (15) | 0.42 (0.19–0.96) | 0.030 | 0.42 | +0.29 | 0 |
| Connectivity, stratum 40 | 33 (15) | 0.56 (0.27–1.2) | 0.14 | 1 | +0.05 | 0 |
| Connectivity, F22 | 33 (15) | 0.56 (0.22–1.4) | 0.18 | 1 | −0.32 | 0 |
| Connectivity, WBTS | 33 (15) | 0.38 (0.11–1.4) | 0.056 | 0.67 | +0.94 | 0 |
| Connectivity, CMTS | 33 (15) | 0.74 (0.34–1.6) | 0.44 | 1 | −1.95 | 1 |
| Accumulation, stratum 36 | 19 (5) | 1.1 (0.38–3.1) | 0.89 | 1 | −0.91 | 3 |
| Accumulation, stratum 40 | 19 (5) | 5.4 (0.82–36) | 0.024 | 0.36 | −0.35 | 0 |
| Accumulation, WBTS | 12 (4) | 0.25 (0.003–20) | 0.29 | 1 | −26.2 | 0 |
| Accumulation, CMTS | 7 (1) | separated | 0.078 | 0.86 | −53.6 | 0 |

Lag 4 (winter SST and bottom temperature are unlagged and repeat lag 3):

| Indicator | Tows (with sand lance) | Odds ratio per SD (95%) | p | Holm p | Skill | Years reversing |
|---|---|---|---|---|---|---|
| DFO biomass, stratum 36 | 20 (7) | 1.8 (0.68–4.9) | 0.22 | 1 | −4.25 | 0 |
| DFO biomass, stratum 40 | 20 (7) | 1.7 (0.64–4.5) | 0.28 | 1 | −5.68 | 0 |
| WBTS *Calanus* Index | 14 (5) | 0.47 (0.03–6.2) | 0.41 | 1 | −24.3 | 0 |
| CMTS *Calanus* Index | 9 (2) | 1.7 (0.002–1,700) | 0.89 | 1 | −15.7 | 1 |
| CPR *C. finmarchicus* | 39 (15) | 1.2 (0.58–2.7) | 0.56 | 1 | −1.31 | 1 |
| MWRA F22 | 19 (7) | 1.6 (0.59–4.1) | 0.36 | 1 | −1.45 | 0 |
| Connectivity, stratum 36 | 32 (14) | 1.5 (0.63–3.4) | 0.36 | 1 | −0.86 | 0 |
| Connectivity, stratum 40 | 32 (14) | 0.99 (0.44–2.2) | 0.98 | 1 | −1.42 | 11 |
| Connectivity, F22 | 32 (14) | 0.65 (0.30–1.4) | 0.29 | 1 | −0.08 | 0 |
| Connectivity, WBTS | 32 (14) | 0.64 (0.25–1.6) | 0.30 | 1 | −0.76 | 0 |
| Connectivity, CMTS | 32 (14) | 0.67 (0.32–1.4) | 0.32 | 1 | −1.71 | 1 |
| Accumulation, stratum 36 | 17 (5) | 2.6 (0.77–8.9) | 0.096 | 1 | −8.54 | 0 |
| Accumulation, stratum 40 | 17 (5) | 15 (1.2–190) | 0.003 | 0.046 | −24.0 | 0 |
| Accumulation, WBTS | 11 (3) | 0.40 (0.01–15) | 0.47 | 1 | +1.12 | 1 |
| Accumulation, CMTS | 6 (0) | not fitted: no tow with sand lance | | | | |

- **Winter SST** fails only the Holm rule. It has the highest cross-validation skill of any indicator, no left-out year reverses it, and its slope is unchanged with era added. Its direction is the one hypothesis F predicts: warmer winters, fewer sand lance.
- **At lag 3, more prey or more delivery goes with fewer sand lance:** MWRA F22 (0.21) and every connectivity term (0.38–0.74) run below 1, the opposite of hypotheses A and E. At lag 4 several turn above 1 (MWRA F22, DFO biomass, stratum 36 connectivity and accumulation), none significantly.
- **Accumulation from stratum 40 at lag 4** is the only indicator to pass the Holm rule, on 5 tows with sand lance, but it predicts left-out years far worse than no predictors (skill −24).
- **Problems to report.** The year random effect is estimated at zero in 13 of the 33 fits. Accumulation from CMTS separates at lag 3 (1 tow with sand lance of 7). The CMTS index at lag 3 has a slope of −8 per SD (SE 7.5) although its tows with and without sand lance overlap; its year random-effect SD is 18 at lag 3 and 43 at lag 4, so the year effect absorbs the differences. With era added, the WBTS terms separate on era (every *Albatross IV* tow in their sets caught sand lance). DHARMa finds no dispersion problem; uniformity p < 0.05 only for CMTS accumulation at lag 3.

**Output.** `summaries/indicator_screen/screen_layerA.csv` (one row per indicator and lag: counts, odds ratio, p, Holm p, AICc against the null, skill, reversing years, the direction with era, separation, singular fit, year SD, DHARMa) and `screen_refits.csv` (every left-out-year refit). Figure: `plots/indicator_screen/screen_layerA_odds_ratios.png`.

---

## 4. Layer B: model comparison (step 08)

**What is compared.** Every combination of winter SST, the CPR, the five connectivity terms and era: 256 models in P1 (1983–2016), 128 without era in P2 (1983–2008), each at lag 3 and lag 4. All 768 fits converged; none separated.

### P1, 1983–2016 (the result)

31 tows, 13 with sand lance. **Winter SST alone is the best model at both lags:** odds ratio 0.34 per SD (95% 0.12–0.92, Wald p = 0.034). One SD is 0.86 °C over these tows; the chance of a catch is roughly 2 in 5 after an average winter and 1 in 5 after one 0.86 °C warmer. The model with no predictors is 3.6 AICc behind.

Models within 2 AICc of the best:

| Lag | Model | dAICc | Weight |
|---|---|---:|---:|
| 3 | winter SST | 0 | 0.06 |
| 3 | connectivity S36 + era | 0.23 | 0.05 |
| 3 | winter SST + connectivity F22 | 0.28 | 0.05 |
| 3 | connectivity WBTS + era | 1.07 | 0.03 |
| 3 | winter SST + connectivity WBTS | 1.57 | 0.03 |
| 3 | connectivity S36 | 1.63 | 0.02 |
| 3 | connectivity S36 + connectivity WBTS + era | 1.95 | 0.02 |
| 3 | winter SST + era | 1.97 | 0.02 |
| 3 | winter SST + connectivity S36 | 1.99 | 0.02 |
| 4 | winter SST | 0 | 0.08 |
| 4 | winter SST + connectivity S36 | 1.07 | 0.05 |
| 4 | winter SST + era | 1.97 | 0.03 |

The connectivity terms in the lag 3 set all run negative (odds ratios 0.34–0.67).

**Each term alone** (dAICc from the best model; `layerB_model_comparison_P1_lag3.png`, `_P1_lag4.png`):

| Term | Lag 3 | Lag 4 |
|---|---:|---:|
| Winter SST | 0 | 0 |
| Connectivity, stratum 36 | 1.6 | 4.8 |
| Era | 3.1 | 3.1 |
| Connectivity, WBTS | 3.3 | 5.2 |
| **No predictors** | **3.6** | **3.6** |
| Connectivity, stratum 40 | 5.1 | 5.9 |
| Connectivity, F22 | 5.3 | 5.4 |
| CPR *C. finmarchicus* | 5.9 | 5.9 |
| Connectivity, CMTS | 6.0 | 5.5 |

Apart from winter SST, only stratum 36 connectivity at lag 3 comes within 2 AICc of the best on its own. The CPR and most connectivity terms alone do worse than no predictors.

### P2, 1983–2008 (the check on P1)

21 tows, 11 with sand lance, all on the *Albatross IV*. **No model beats the model with no predictors by 2 AICc.**

| Term alone | Lag 3 | Lag 4 |
|---|---:|---:|
| Connectivity, F22 | 0 | 2.7 |
| Connectivity, stratum 36 | 0.1 | 1.5 |
| Connectivity, WBTS | 0.2 | 1.6 |
| **No predictors** | **1.3** | **0** |
| Winter SST | 2.7 | 1.4 |
| Connectivity, stratum 40 | 3.6 | 2.0 |
| CPR *C. finmarchicus* | 4.1 | 2.7 |
| Connectivity, CMTS | 4.1 | 2.7 |

At lag 3 the best model is F22 connectivity alone (odds ratio 0.34, 95% 0.10–1.15), negative again; 5 models are within 2 AICc. At lag 4 no predictors is best, with 6 models within 2. Winter SST alone does worse than no predictors at both lags, though it keeps its direction (odds ratio 0.58 per SD in the lag 4 top set). P1's support for winter SST rests largely on the 2009–2016 tows: 10 tows, 2 with sand lance, after winters that averaged 6.3 °C against 5.4 °C for the 21 earlier tows. P2 also has 10 fewer tows to fit.

### Checks

- **DHARMa:** every model within 2 AICc passes (uniformity p 0.45–1.00, dispersion p 0.55–0.82).
- **Drop one year:** no left-out year reverses a term in any model within 2 AICc.
- **Correlation:** the largest correlation between two terms of a model is 0.68–0.72 in P1 and 0.83–0.84 in P2.
- **Year random effect:** estimated at zero (singular) in 703 of the 768 fits: 447 of 512 in P1 and all 256 in P2. Most years have one tow, so the year effect cannot be estimated.

**Outputs.** `summaries/hypothesis_test/`: `layerB_sets.csv` (per period and lag: tows, best model, rank of the null model), `layerB_models.csv` (every model: AICc, dAICc, weight, singular fit, year SD, separation, largest correlation), `layerB_coefficients.csv`, `layerB_term_weights.csv`, `layerB_top_model_checks.csv` (DHARMa and drop-one-year for the models within 2), `layerB_drop_one_year.csv`, `layerB_term_correlations.csv`. Figures: `plots/hypothesis_test/layerB_model_comparison_{P1,P2}_{lag3,lag4}.png`.

---

## 5. Figures

| Figure | Shows |
|---|---|
| `plots/figures/bank_map.png` | every valid tow in the two strata, spring and fall, with the bank tows and their sand lance catch |
| `plots/figures/spring_bank_catches.png` | sand lance in each spring bank tow, 1968–2025, by survey vessel |
| `plots/mwra/MWRA_F22_seasonal_curve.png`, `MWRA_F22_annual_index.png` | the MWRA F22 large-copepod seasonal curve and annual index (F29 alongside) |
| `plots/cpr/CPR_WGoM_samples_map.png`, `CPR_WGoM_seasonal_curve.png`, `CPR_WGoM_annual_index.png` | where the CPR samples are, the seasonal curve, the annual index |
| `plots/availability/availability_native.png` | the years each indicator covers, before any lag |
| `plots/availability/availability_lagged.png` | the spring bank years each indicator reaches after its lag, with and without sand lance |
| `plots/availability/availability_pairs.png` | the tows with sand lance each pair of indicators shares |
| `plots/indicator_screen/screen_layerA_odds_ratios.png` | layer A: odds ratio per SD of each indicator, lag 3 and lag 4 |
| `plots/hypothesis_test/layerB_model_comparison_P1_lag3.png`, `_P1_lag4.png` | P1 model comparison: models within 2 AICc, each term alone, no predictors |
| `plots/hypothesis_test/layerB_model_comparison_P2_lag3.png`, `_P2_lag4.png` | the same for P2 |

---

## 6. What was examined

- 17 indicators alone at lag 3 and 16 at lag 4 (33 fits; CMTS accumulation not fitted at lag 4), each with leave-one-year-out refits (step 07).
- 256 + 128 = 384 model specifications per lag, 768 fits over both lags (step 08).
- Checks on the 23 models within 2 AICc: DHARMa and 382 drop-one-year refits.
- A third period (2004–2016) was fitted and dropped (34 distinct specifications per lag; reasons in [`methods.md`](methods.md)).

**Fixed before fitting:** the response, the bank rule, the indicators, the lags, the periods and their terms, the screening rules and how the model comparison is read. The checks describe the fits; they do not select models.

---

## Glossary

| Term | Meaning |
|---|---|
| SBNMS | Stellwagen Bank National Marine Sanctuary |
| Bank tow | a tow whose start or end lies within 2 km of the 40 m isobath polygon of Stellwagen Bank |
| Era | the survey vessel: *Albatross IV* (to 2008) or *Henry B. Bigelow* (from 2009) |
| CPR | Continuous Plankton Recorder |
| MWRA F22 | Massachusetts Water Resources Authority monitoring station F22, Massachusetts Bay |
| WBTS, CMTS | Wilkinson Basin Time Series, Coastal Maine Time Series |
| DFO biomass | Fisheries and Oceans Canada modeled *C. finmarchicus* biomass |
| Strata 36, 40 | EcoMon survey strata: 36 contains the bank; 40 is upstream, along the coast of Maine |
| Connectivity | share of particles linking a source and the sanctuary at the drift duration, from particle tracking; a measure of transport |
| Accumulation | prey at the source × connectivity; prey delivered |
| Lag 3, lag 4 | the indicator three or four years before the survey (the years the parents of age-2 or age-3 fish fed) |
| Odds ratio per SD | how the odds of a catch change when the indicator rises by one standard deviation; below 1 = fewer sand lance |
| AICc | Akaike information criterion with small-sample correction; lower is better, differences under 2 are not distinguishable |
| dAICc | AICc minus that of the best model in the set |
| Skill | held-out log-likelihood of the indicator model minus that of the null model, over the left-out years; above 0 = predicts left-out years better than no predictors |
| Holm | a correction of p-values for testing 17 indicators |
| Singular fit | the year random effect estimated at zero |
| Separation | a term that splits tows with and without sand lance perfectly, so its coefficient runs off toward infinity |
