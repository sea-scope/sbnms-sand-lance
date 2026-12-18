# The pipeline

Open `sbnms-sand-lance.Rproj`, then `source("run_sandlance.R")`. It runs from the committed copies in `inputs/`, with no other repo, data folder or internet needed. Each step reads the files the earlier steps wrote, so any single step can also be run on its own. The design behind each step is in [`../docs/methods.md`](../docs/methods.md).

`00_refresh_inputs.R` is not part of the run. Run it by hand to update the copies in `inputs/` from the source repos and ERDDAP. It reports what changed and replaces nothing until `APPLY <- TRUE` (see [`../inputs/MANIFEST.md`](../inputs/MANIFEST.md)).

## Steps

| Step | Script | Does | Writes |
|---|---|---|---|
| 1 | `01_load_svsta.R` | the NEFSC station tables, strata 1260 and 3610: one row per tow, with depth, the sanctuary flag and the bank flag (start or end within 2 km of the 40 m polygon) | `data/sand_lance/prepared/svsta_tows.csv`, `bank_40m_buffer_2km.csv` |
| 2 | `02_load_svcat.R` | the NEFSC catch tables joined to the tows: sand lance, herring and mackerel per tow, with real zeros; the validity flag (`tow_valid`: the tow caught something) | `data/sand_lance/prepared/svsta_tows_with_catch.csv` |
| 3 | `03_mwra/run_mwra.R` | large-copepod index at MWRA station F22 (the model input) and Center for Coastal Studies station F29: zero fill, shallow tows left out, seasonal reference curve, event anomalies, annual index. Without the MWRA workbooks: F22 refitted from its committed events, F29 skipped | `data/environmental/mwra/prepared/MWRA_{F22,F29}_*.csv`, `plots/mwra/` |
| 4 | `04_cpr/run_cpr.R` | Continuous Plankton Recorder *C. finmarchicus* CV–CVI, strata 35 and 36, from the committed ERDDAP download: day/night and biological year, Tweedie GAM, annual index | `data/environmental/cpr/prepared/`, `plots/cpr/` |
| 5 | `05_build_predictors.R` | every indicator as one value per year (winter SST, bottom temperature, DFO biomass, WBTS and CMTS indices, CPR, MWRA F22, connectivity, accumulation); the lag map; each indicator after lag 3 and after lag 4, beside the response per year | `data/predictors/` |
| 6 | `06_data_availability.R` | the spring bank tows, and tows with sand lance, each indicator, hypothesis, pair of indicators and model-comparison period reaches, split at 2009 | `summaries/availability/`, `plots/availability/` |
| 7 | `07_indicator_screen.R` | layer A: each of 17 indicators alone, lag 3 and lag 4, binomial GLMM with a year random effect; Holm p, cross-validation (leave-one-year-out) skill, drop-one-year, the direction with era added, separation, DHARMa | `summaries/indicator_screen/`, `plots/indicator_screen/` |
| 8 | `08_hypothesis_test.R` | layer B: every combination of winter SST, CPR, five connectivity terms and era over P1 (1983–2016, 256 models) and, as its check, P2 (1983–2008, 128), ranked by AICc at lag 3 and lag 4; DHARMa and drop-one-year on the models within 2 AICc; model comparison figures | `summaries/hypothesis_test/`, `plots/hypothesis_test/` |
| 9 | `09_figures.R` | figures of the response: the tows on the bank map (spring and fall), and the spring bank catches through time by survey vessel (bathymetry: the committed NOAA ETOPO copy in `inputs/bathymetry/`) | `plots/figures/bank_map.png`, `spring_bank_catches.png` |

Steps 03 and 04 are four scripts each (ingest, prepare, fit, plot), run by their `run_*.R` with shared settings in `mwra_config.R` and `cpr_config.R`.

## Settings

- **`settings.R`** (repo root): the paths to the NEFSC tables in `inputs/nefsc_survey/`, and three optional ones, all set in `~/.Renviron`:
  - the data folder that holds the MWRA workbooks (`SEASCOPE_DATA`), used by step 03 when present;
  - the `gom-plankton-data-products` repo (`SEASCOPE_DATA_PRODUCTS_REPO`);
  - the `gom-particle-tracking` repo (`SEASCOPE_PARTICLE_TRACKING_REPO`).

  The two repos default to sibling folders and are read only by `00_refresh_inputs.R`.
- **`03_mwra/mwra_config.R`:** the large-copepod taxa and stages, the growth season (days 30–204), the minimum tow depth (15 m), the seasonal curve's basis (`cr`, k = 8).
- **`04_cpr/cpr_config.R`:** the input files, the download box (used by `00_refresh_inputs.R`), the strata, the twilight rule, the model and the day it is read at.
- **In step 05:** the drift durations (stratum 36: 10 days; F22: 15; stratum 40: 30; WBTS and CMTS: 45) and the lag map (one row per indicator: hypothesis, lag).
- **In steps 07 and 08:** the two lag rules, the periods and their terms, the 2 AICc window, the DHARMa simulations (250, seed 123).

## Inputs

| Input | From |
|---|---|
| `inputs/nefsc_survey/` | NEFSC bottom trawl survey station (SVSTA) and catch (SVCAT) tables, fall and spring; NOAA InPort 22560 and 22561 |
| MWRA zooplankton workbook and sample list | MWRA monitoring (F22) and Center for Coastal Studies (F29); not redistributed (MWRA provides the raw data on request), outside the repo (`settings.R`) |
| `inputs/data_products/` | satellite SST, DFO *Calanus* biomass, WBTS and CMTS sentinel files, sanctuary, 40 m bank and EcoMon strata polygons; `gom-plankton-data-products` |
| `inputs/particle_tracking/` | backward and forward connectivity, 15 m, 1978–2016; `gom-particle-tracking` |
| `inputs/cpr/` | CPR sample list and *C. finmarchicus* rows, NERACOOS ERDDAP (`gom_cpr_zooplankton_full`, GMRI) |
| `inputs/bathymetry/` | NOAA ETOPO, 1 arc-minute, CoastWatch ERDDAP |

Source of each copy: [`../inputs/MANIFEST.md`](../inputs/MANIFEST.md). Version of each copy: [`../inputs/inputs_log.csv`](../inputs/inputs_log.csv).
