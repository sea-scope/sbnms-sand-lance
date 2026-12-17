# Methods

How the data are built and the models fitted, with the reason for each choice. The results are in [`results.md`](results.md), a plain-language reading in [`findings.md`](findings.md), and the run order in [`../R/README.md`](../R/README.md).

## Question

Does year-to-year variation in northern sand lance (*Ammodytes dubius*) on Stellwagen Bank, in the NOAA spring bottom trawl survey, track:

- **A, prey for the parents:** the copepods the parents fed on before spawning (*Calanus finmarchicus* and other large copepods), 3–4 years before the survey;
- **E, delivery:** how much water, and copepods, currents carried onto the bank from upstream in those years;
- **F, winter cost:** winter sea surface temperature (SST) at the sanctuary, just before the survey;
- **G, burial:** bottom temperature at the tow, which may decide whether sand lance stay buried when the trawl passes?

The framework is that of Suca et al. (2021), who found shelf-wide sand lance abundance tracked 3–4 year lagged Gulf of Maine *C. finmarchicus*, 2–3 year lagged Atlantic herring and winter thermal conditions. Here it is applied at the scale of one bank, with the delivery hypothesis added from the connectivity work of Thompson et al. (2025).

## Response

Sand lance present or absent in each valid spring tow on Stellwagen Bank: **44 tows in 31 years (1968–2025), 19 with sand lance.** Built in steps 01 and 02 from the NEFSC station (SVSTA) and catch (SVCAT) tables, survey strata 1260 and 3610.

- **On the bank:** a tow counts if its start or end position lies within 2 km of the 40 m isobath polygon of Stellwagen Bank. Sand lance live on the bank's sandy top, so habitat is handled by keeping only these tows, not by a covariate.
- **Valid tows:** 18 of 1,003 tows in the two strata caught nothing at all (no species), and 17 of those also carry a poor tow-quality code. They are treated as failed tows, not as sand lance absences (985 remain). The condition codes themselves are not used as a screen: they remove 11–23% of tows, and far more after the 2009 vessel change than before (18% against 7% for the tow-quality code, 31% against 19% for the gear-condition code).
- **Spring only:** the survey's fall tows are described but not modeled. None of the 8 fall bank tows since 2009 caught sand lance, so the vessel change cannot be estimated for fall.
- **Presence, not abundance:** positive catches range from 1 to 30,052 fish, and three tows hold 84% of all sand lance caught on the bank in spring. The median positive catch fell from 551 before 2009 to 11.5 after. A model of catch size would rest on a few tows and on patchiness and burial at the moment of the tow; 19 positive tows cannot support it. Whether sand lance are caught at all is the more robust measure.
- **Tows, not years:** most years have one bank tow (23 of 31), a few have two to four. Each tow is a row; tows in the same year share that year's indicator values and a year random effect.

### The 2009 vessel change

In 2009 the survey moved from the *Albatross IV* to the *Henry B. Bigelow*, with a new net and towing protocol (Miller et al. 2010). The spring bank series has 31 tows (15 with sand lance) on the *Albatross IV*, 1968–2008, and 13 tows (4 with sand lance) on the *Bigelow*, 2009–2025. The calibration factors of Miller et al. scale catch numbers and do not apply to presence and absence, so the change enters the model comparison as a term, **era** (before 2009 / from 2009).

## Indicators

Seventeen indicators, built in step 05, each one value per year except bottom temperature (one value per tow).

| Hypothesis | Indicator | What it is | Years | Lag |
|---|---|---|---|---|
| F | `sst_wint_SBNMS` | winter SST at the sanctuary, December–March | 1983–2025 | 0 |
| G | `bottemp_spr` | bottom temperature recorded at the tow | 1968–2024 | 0 (tow) |
| A | `cpr_cfin_WGoM` | Continuous Plankton Recorder *C. finmarchicus*, EcoMon strata 35 and 36 | 1961–2013 | 3, 4 |
| A | `mwra_F22` | MWRA large copepods at station F22, Massachusetts Bay | 2000–2024 | 3, 4 |
| A | `bio_EM36`, `bio_EM40` | DFO modeled *C. finmarchicus* biomass, EcoMon strata 36 and 40 | 1999–2024 | 3, 4 |
| A | `ci_WBTS`, `ci_CMTS` | spring *Calanus* Index at the Wilkinson Basin and Coastal Maine time series | 2004–2026, 2008–2026 | 3, 4 |
| E | `conn_S36`, `conn_S40` | connectivity from strata 36 and 40 to the sanctuary | 1978–2016 | 3, 4 |
| E | `conn_F22`, `conn_WBTS`, `conn_CMTS` | connectivity from the three stations to the sanctuary | 1978–2016 | 3, 4 |
| E | `accum_S36`, `accum_S40` | accumulation: DFO biomass × connectivity | 1999–2016 | 3, 4 |
| E | `accum_WBTS`, `accum_CMTS` | accumulation: station *Calanus* Index × connectivity | 2004–2016, 2008–2016 | 3, 4 |

Years are the years each indicator has data, before the lag. Every indicator is rescaled to mean 0, standard deviation (SD) 1 over the tows a model uses, so effects are per SD.

### Lags

The survey catches age-2 and age-3 sand lance together, and there are no age data. Lag 3 is the year the age-2 fish's parents fed before spawning; lag 4 the year the age-3 fish's parents fed. Suca et al. (2021) averaged the two. Here every model is fitted at lag 3 and again at lag 4, and both are reported. Prey, connectivity and accumulation carry the lag. Winter SST is unlagged, as in Suca et al.: the winter just before the survey. Bottom temperature belongs to the tow.

### Winter SST

Mean daily satellite SST (NOAA OISST) over the sanctuary from December of the year before the survey to March of the survey year. Winter is when sand lance are buried and their fat reserves lowest, so a warm winter raises their metabolic cost. 

### Bottom temperature

The bottom temperature recorded at each tow (36 of the 44 bank tows recorded it). It is a snapshot of the tow and may influence catchability through behavior (whether fish are buried), not on how many fish there are. It is screened (layer A) and kept out of the model comparison.

### Prey: Continuous Plankton Recorder

*C. finmarchicus* copepodite stages V–VI from Continuous Plankton Recorder (CPR) tows in EcoMon strata 35 and 36, with samples inside the sanctuary counted in 36. Built in step 04 with a Tweedie GAM with the biological year (August to July) as a factor, a cyclic seasonal smooth and a day/night term, read at day of year 105 at night on the log scale. Day and night come from the sun's elevation, with twilight (−20° to +20°) left out. 423 samples, 1961–2013 (none in 1975–1977). From 2014 the CPR route no longer crosses these strata, so the record ends in 2013. This is the only prey record that reaches back before 1999.

### Prey: MWRA F22

Large copepods (*Centropages*, *Pseudocalanus* and *Calanus*, copepodites and adults) at MWRA station F22, the prey size class sand lance select. Built in step 03: zeros filled from the sample list, tows shallower than 15 m left out as not representative, a seasonal reference curve (`s(day of year, bs = "cr")` on the square-root scale, growth season days 30–204), and each year's mean departure from it. Station F29 (Center for Coastal Studies, Cape Cod Bay, in the same workbook) is built the same way for comparison and is not a model input.

### Prey: DFO biomass and the time-series stations

- **DFO biomass:** the Fisheries and Oceans Canada modeled *C. finmarchicus* biomass (Plourde et al. 2024), as the February–May mean of the 0–80 m biomass, 1999–2024, in two EcoMon strata. Stratum 36 contains the bank itself: the whole 40 m bank polygon lies within it. Stratum 40, along the coast of Maine, is upstream of the bank and supplies it by advection (Thompson et al. 2025). The biomass for these strata and every year: [DFO *Calanus* biomass, CPO regions](https://sea-scope.github.io/gom-plankton-data-products/spm_biomass/cpo.html).
- **WBTS and CMTS:** the spring *Calanus* Index anomaly of the Wilkinson Basin Time Series and the Coastal Maine Time Series, as the [sentinel pipeline](https://github.com/sea-scope/gom-plankton-data-products) builds it (the seasonal GAM read at day 110, minus the mean of the reference years). Both spring models fail the sentinel's own check (no significant year term), so the sentinel website shows them as not available; with that caveat they are used here in the analysis. 

### Connectivity and accumulation

From FVCOM particle tracking at 15 m (Thompson et al. 2025), 1978–2016, in [`gom-particle-tracking`](https://github.com/sea-scope/gom-particle-tracking).

- **Backward, from the sanctuary:** particles released in the sanctuary on each spring day (March 2 – June 30) are tracked backward. Connectivity from a stratum is the share that were in it a set number of days earlier, the drift duration.
- **Forward, from the stations:** particles released at F22, WBTS and CMTS are tracked forward. Connectivity is the share that reach the sanctuary after the drift duration.
- **Drift duration:** for each source, the one with the greatest connectivity to the sanctuary. Stratum 36: 10 days. F22: 15 days. Stratum 40: 30 days, and WBTS and CMTS: 45 days; these were still rising at the longest duration available, so the longest is used.
- **Annual value:** the mean over the year's release days with a value.
- **Accumulation** (strata 36 and 40): the mean over release days of (DFO biomass at the source on the source date × that day's connectivity), the biomass delivered. For WBTS and CMTS the station index is one value per year, so accumulation is (baseline + anomaly) × that year's connectivity; the level.

## Statistical model

Every model has the same form:

```r
glmer(sand_lance_present ~ z_x1 + z_x2 + ... + (1 | year), family = binomial, control = glmerControl(optimizer = "bobyqa"))
```

- **Binomial, logit link.** Present or absent per tow. Effects are odds ratios per SD of the indicator.
- **Straight lines.** With 31–44 tows and 13–19 positive, there is not enough information to estimate curves.
- **Year random effect.** Tows in the same year share that year's indicator values, so they are not independent. In practice the year variance is estimated at zero (a singular fit) in most models, because most years have one tow; tows in the same year are then treated as independent. This is reported, not corrected.
- **Common tows.** AICc compares only models fitted to the same tows, so each set of models is fitted on the tows that every term in the set reaches, and the z-scores are taken over those tows.
- **AICc** = AIC + 2k(k + 1)/(n − k − 1), with k the fixed effects plus the year random-effect SD.

## Layer A: each indicator alone (step 07)

Each of the 17 indicators alone, at lag 3 and at lag 4, on every tow it reaches, compared with the null model (year random effect only) on the same tows. An indicator counts as useful only if all three rules hold:

| Rule | Test |
|---|---|
| 1 | likelihood-ratio p < 0.05 after Holm adjustment across the 17 indicators of that lag |
| 2 | cross-validation (leave-one-year-out) skill > 0: the held-out log-likelihood beats the null model's |
| 3 | no single left-out year reverses the sign of the effect |

Rule 3 leaves out the indicator's year, which for a lagged indicator means every response year its value reaches. Beside the main fit, each indicator is also fitted with era added, and the direction reported. Layer A is a supporting check; it does not decide what enters layer B.

## Layer B: model comparison (step 08)

Every combination of the candidate terms, ranked by AICc, at lag 3 and at lag 4:

- **P1, 1983–2016 (the result):** winter SST, the CPR, the five connectivity terms and era. 2^8 = 256 models on 31 tows (13 with sand lance; 10 tows and 2 with sand lance from 2009), 19 years.
- **P2, 1983–2008 (the check on P1):** the same terms without era, since every tow is on the *Albatross IV*. 2^7 = 128 models on 21 tows (11 with sand lance), 14 years. Comparing P2 with P1 shows how much of P1 rests on the years after the vessel change.

**Why these terms.** They are the indicators that reach back to the early 1980s. The others (DFO biomass, MWRA F22, WBTS, CMTS and every accumulation term) start in 1999–2008 and reach 7 or fewer tows with sand lance, 3 of them before 2009. Bottom temperature acts on catchability, not abundance. The five connectivity terms can share a model: they describe different pathways, and strata 36 and 40 correlate at r = 0.13.

**A third period was fitted and dropped.** 2004–2016, with winter SST and era as a base, MWRA F22 and one prey source at a time (DFO strata 36 or 40, WBTS, CMTS) with its connectivity or accumulation. Every source set had 5 or fewer tows with sand lance; 45 of its 70 fitted models separated (a coefficient above 10 per SD), its terms correlated at 0.8–0.9, and the CMTS set had no positive tow at lag 4. Its rankings reflected separation, not the hypotheses.

*Separation* happens in a presence/absence model when the terms split the tows perfectly: every tow above some value of an indicator caught sand lance and every tow below it did not, or the reverse. The model can then always fit the data better by making the slope steeper, so the estimate runs off toward infinity, its standard error becomes enormous and its likelihood looks near-perfect. AICc rewards that apparent fit, so separated models rise to the top of a ranking for fitting a split that, with 5 or fewer tows with sand lance, can easily arise by chance. A coefficient above 10 per SD (an odds ratio above about 20,000 per SD) was taken as a sign of separation.

**How the tables are read** (fixed before fitting):

- the set of models within 2 AICc of the best, and where the null model (no predictors) ranks, not the single best model;
- each term alone against the null model;
- P1 against P2.

Akaike weights and each term's summed weight are written to the tables but not used to rank terms: in a set of every combination, a term with no effect still collects a summed weight of about 0.3–0.4.

## Checks

On every model within 2 AICc of the best, in each period and lag. Nothing here selects or re-ranks a model.

- **DHARMa** simulated residuals (250 simulations): uniformity and dispersion.
- **Drop one year:** each model refitted with each year left out in turn; does any term's sign reverse?
- **Correlation** between the terms of each model.

On every model: **separation** (the same fixed effects fitted as a GLM; its fitted-probability 0-or-1 warning flags separation), a singular year random effect, and fit warnings.

## Not tested

- **Predation by herring and mackerel.** The only series available was their catch in the same trawl survey, and herring catchability in that survey changed in the mid-1980s and again in 2009, so a herring term would act partly as an era term. Suca et al. (2021) used a composite herring index for this reason; it could not be obtained here.
- **Chlorophyll.** Production reaches sand lance only through the copepods it feeds, and the copepods are measured directly.
- **Day and night.** Trawling may make sand lance bury or may flush them up, so the direction of a diel effect is unknown.

## Terminology

- **Era:** the survey vessel, *Albatross IV* (to 2008) or *Henry B. Bigelow* (from 2009).
- **Connectivity:** the share of particles linking a source and the sanctuary at the drift duration; a measure of transport.
- **Accumulation:** prey at the source × connectivity; prey delivered.

## References

- Miller, T. J., et al. (2010). Estimation of *Albatross IV* to *Henry B. Bigelow* calibration factors. NEFSC Reference Document 10-05.
- Plourde, S., et al. (2024). Description of the seasonal and spatial distribution of *Calanus finmarchicus* biomass in the Northwest Atlantic shelf. DFO CSAS Research Document 2024/039.
- Suca, J. J., Wiley, D. N., Silva, T. L., et al. (2021). Sensitivity of sand lance to shifting prey and hydrography indicates forthcoming change to the northeast US shelf forage fish complex. *ICES Journal of Marine Science* 78, 1023–1037.
- Thompson, C. R. S., et al. (2025). Modeling the advective supply of *Calanus finmarchicus* to Stellwagen Bank as an indicator of sand lance foraging habitat. *Frontiers in Marine Science* 12, 1527073.
