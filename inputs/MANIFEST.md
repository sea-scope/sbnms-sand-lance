# Inputs: where each file comes from

Every input the pipeline reads is a committed copy in this folder, except the MWRA zooplankton workbooks, which are not redistributed here (MWRA provides the raw data on request). A fresh clone therefore runs `run_sandlance.R` with no other repo, no data folder and no internet, and reproduces the committed results. Without the MWRA workbooks, step 03 refits the station F22 index from its committed sampling events (`data/environmental/mwra/prepared/MWRA_F22_events.csv`).

**Versions.** [`inputs_log.csv`](inputs_log.csv) has one row per copy: its source (repo and path, or URL), the version taken (the source repo's last commit that changed the file, or the download date), its md5 and size, and when it was recorded.

**Updating.** The copies change only when you choose. `R/00_refresh_inputs.R` checks each source and reports each copy as unchanged, changed (rows before and after) or kept (source not reachable). Nothing is replaced until you set `APPLY <- TRUE` at the top of the script. Then rerun `run_sandlance.R` from the top, and commit `inputs/` and the log with the results.
- **From the sea-scope repos:** it takes the version in each repo's last commit, never uncommitted edits.
- **From ERDDAP:** it downloads again.
- **If a source repo is missing or a server is down:** the committed copy stays, so the pipeline still runs.

## NEFSC bottom trawl survey (`nefsc_survey/`)

The station (SVSTA) and catch (SVCAT) tables of the NOAA Northeast Fisheries Science Center bottom trawl survey, published by NOAA as the [Fall Bottom Trawl Survey](https://www.fisheries.noaa.gov/inport/item/22560) (InPort item 22560) and the [Spring Bottom Trawl Survey](https://www.fisheries.noaa.gov/inport/item/22561) (22561). Extracted by M. Ferguson (WHOI) and received 2026-08-04. The refresh step cannot fetch them. To update, replace the files with a new extract of the same tables and run the refresh step, which records the new md5.

| File here | Contents | Read by |
|---|---|---|
| `nefsc_survey/Fall_22560_UNION_FSCS_SVSTA.xlsx` | fall survey, one row per tow | `R/01_load_svsta.R` |
| `nefsc_survey/Spring_22561_UNION_FSCS_SVSTA.xlsx` | spring survey, one row per tow | `R/01_load_svsta.R` |
| `nefsc_survey/Original_Fall_22560_UNION_FSCS_SVCAT.xlsx` | fall survey, one row per tow and species caught | `R/02_load_svcat.R` |
| `nefsc_survey/Original_Spring_22561_UNION_FSCS_SVCAT.xlsx` | spring survey, one row per tow and species caught | `R/02_load_svcat.R` |

## From `sea-scope/gom-plankton-data-products` (`data_products/`)

The sentinel files are written by `sentinel/run_sentinel.R`. The anomaly and baseline files come from its step 4 (`compute_anomalies.R`) and are renamed with a `sentinel_` prefix here.

| File here | Path in the source repo | Read by |
|---|---|---|
| `data_products/satellite_daily.csv` | `satellite/summaries/satellite_daily.csv` | `R/05_build_predictors.R` (winter SST at the sanctuary) |
| `data_products/DFO_biomass_summary.csv` | `spm_biomass/summaries/DFO_biomass_summary.csv` | `R/05_build_predictors.R` (DFO *Calanus* biomass, strata 36 and 40) |
| `data_products/SBNMS.csv` | `geography/SBNMS.csv` | `R/01_load_svsta.R`, `R/04_cpr/`, `R/09_figures.R` (sanctuary polygon) |
| `data_products/SBNMS_40m_latlon.csv` | `geography/SBNMS_40m_latlon.csv` | `R/01_load_svsta.R`, `R/09_figures.R` (40 m bank polygon) |
| `data_products/EMstrata_v4_coords.csv` | `geography/EMstrata_v4_coords.csv` | `R/04_cpr/` (EcoMon strata 35 and 36) |
| `data_products/WBTS_prepared_enriched.csv` | `sentinel/data/prepared/WBTS_prepared_enriched.csv` | `R/05_build_predictors.R` (observations per year) |
| `data_products/CMTS_prepared_enriched.csv` | `sentinel/data/prepared/CMTS_prepared_enriched.csv` | `R/05_build_predictors.R` (observations per year) |
| `data_products/sentinel_anomalies_long.csv` | `sentinel/summaries/anomalies_long.csv` | `R/05_build_predictors.R` (spring *Calanus* Index anomaly: `ci_WBTS`, `ci_CMTS`) |
| `data_products/sentinel_baselines.csv` | `sentinel/summaries/baselines.csv` | `R/05_build_predictors.R` (spring *Calanus* Index baseline, for `accum_WBTS`, `accum_CMTS`) |

## From `sea-scope/gom-particle-tracking` (`particle_tracking/`)

| File here | Path in the source repo | Read by |
|---|---|---|
| `particle_tracking/Backwards_ParticleTrackingConnectivityNormalized.csv` | `outputs/connectivity/cpo/Backwards_ParticleTrackingConnectivityNormalized.csv` | `R/05_build_predictors.R` (connectivity from strata 36 and 40) |
| `particle_tracking/Forward_ParticleTrackingConnectivityNormalized.csv` | `outputs/connectivity/cpo/Forward_ParticleTrackingConnectivityNormalized.csv` | `R/05_build_predictors.R` (connectivity from MWRA F22, WBTS and CMTS) |

## From ERDDAP (`cpr/`, `bathymetry/`)

Saved exactly as the server sent them: a name row, then a units row. The query URLs are in `inputs_log.csv`.

| File here | Source | Read by |
|---|---|---|
| `cpr/cpr_samples_box.csv` | Continuous Plankton Recorder sample list in the download box, NERACOOS ERDDAP dataset `gom_cpr_zooplankton_full` (published by GMRI) | `R/04_cpr/` |
| `cpr/cpr_cfin_box.csv` | *C. finmarchicus* rows, every stage, same box and dataset | `R/04_cpr/` |
| `bathymetry/etopo1_sbnms_71.2W_69.6W_41.7N_43.1N.csv` | NOAA ETOPO (1 arc-minute), CoastWatch ERDDAP `etopo180` | `R/09_figures.R` (bank map) |

The CPR download box and the taxon are set in `R/04_cpr/cpr_config.R`, and the refresh step builds its queries from them.

## Not in the repo: MWRA zooplankton workbooks

The station F22 (MWRA) and F29 (Center for Coastal Studies) zooplankton workbooks and the `cfin_ctd` sample list are available from MWRA upon request. `settings.R` points at them (`SEASCOPE_DATA`). When they are found, step 03 rebuilds both stations from them. When they are not, step 03 refits F22 from the committed events and skips F29, whose figures are committed but whose tables are not.
