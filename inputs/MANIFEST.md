# Inputs: where each file comes from

Every input the pipeline reads, except the MWRA zooplankton workbooks, is in this folder. The NEFSC survey tables are NOAA's public survey data. The other files were built by the other sea-scope repos and copied here; each copy is byte-identical to the source file at the commit given.

To refresh a copied file after its source repo changes: copy it again, update its row (commit, date) and rerun `run_sandlance.R` from the top.

The MWRA zooplankton workbooks are available from MWRA upon request. The version used here lives on a data folder outside the repo (`settings.R`).

## NEFSC bottom trawl survey (`nefsc_survey/`)

The station (SVSTA) and catch (SVCAT) tables of the NOAA Northeast Fisheries Science Center bottom trawl survey, published by NOAA as the [Fall Bottom Trawl Survey](https://www.fisheries.noaa.gov/inport/item/22560) (InPort item 22560) and the [Spring Bottom Trawl Survey](https://www.fisheries.noaa.gov/inport/item/22561) (22561). Extracted by M. Ferguson (WHOI) and received 2026-08-04.

| File here | Contents | Read by |
|---|---|---|
| `nefsc_survey/Fall_22560_UNION_FSCS_SVSTA.xlsx` | fall survey, one row per tow | `R/01_load_svsta.R` |
| `nefsc_survey/Spring_22561_UNION_FSCS_SVSTA.xlsx` | spring survey, one row per tow | `R/01_load_svsta.R` |
| `nefsc_survey/Original_Fall_22560_UNION_FSCS_SVCAT.xlsx` | fall survey, one row per tow and species caught | `R/02_load_svcat.R` |
| `nefsc_survey/Original_Spring_22561_UNION_FSCS_SVCAT.xlsx` | spring survey, one row per tow and species caught | `R/02_load_svcat.R` |

## From `sea-scope/gom-plankton-data-products` (commit `7a71d8e`, copied 2026-12-01)

| File here | Path in the source repo | Read by |
|---|---|---|
| `data_products/satellite_daily.csv` | `satellite/summaries/satellite_daily.csv` | `R/05_build_predictors.R` (winter SST at the sanctuary) |
| `data_products/DFO_biomass_summary.csv` | `spm_biomass/summaries/DFO_biomass_summary.csv` | `R/05_build_predictors.R` (DFO *Calanus* biomass, strata 36 and 40) |
| `data_products/SBNMS.csv` | `geography/SBNMS.csv` | `R/01_load_svsta.R`, `R/04_cpr/` (sanctuary polygon) |
| `data_products/SBNMS_40m_latlon.csv` | `geography/SBNMS_40m_latlon.csv` | `R/01_load_svsta.R` (40 m bank polygon) |

## From `sea-scope/gom-plankton-data-products`, sentinel pipeline (commit `7cd46a5`, copied 2026-12-17)

The anomaly and baseline files are written by step 4 of `sentinel/run_sentinel.R` (`compute_anomalies.R`). They are renamed with a `sentinel_` prefix here.

| File here | Path in the source repo | Read by |
|---|---|---|
| `data_products/WBTS_prepared_enriched.csv` | `sentinel/data/prepared/WBTS_prepared_enriched.csv` | `R/05_build_predictors.R` (observations per year) |
| `data_products/CMTS_prepared_enriched.csv` | `sentinel/data/prepared/CMTS_prepared_enriched.csv` | `R/05_build_predictors.R` (observations per year) |
| `data_products/sentinel_anomalies_long.csv` | `sentinel/summaries/anomalies_long.csv` | `R/05_build_predictors.R` (spring *Calanus* Index anomaly: `ci_WBTS`, `ci_CMTS`) |
| `data_products/sentinel_baselines.csv` | `sentinel/summaries/baselines.csv` | `R/05_build_predictors.R` (spring *Calanus* Index baseline, for `accum_WBTS`, `accum_CMTS`) |

## From `sea-scope/gom-particle-tracking` (commit `486a25f`, copied 2026-12-01)

| File here | Path in the source repo | Read by |
|---|---|---|
| `particle_tracking/Backwards_ParticleTrackingConnectivityNormalized.csv` | `outputs/connectivity/cpo/Backwards_ParticleTrackingConnectivityNormalized.csv` | `R/05_build_predictors.R` (connectivity from strata 36 and 40) |
| `particle_tracking/Forward_ParticleTrackingConnectivityNormalized.csv` | `outputs/connectivity/cpo/Forward_ParticleTrackingConnectivityNormalized.csv` | `R/05_build_predictors.R` (connectivity from MWRA F22, WBTS and CMTS) |

## Read directly from other sources

- **Bathymetry for the bank map:** NOAA ETOPO (1 arc-minute) via CoastWatch ERDDAP, downloaded by `R/09_figures.R` and cached in `cache/`.
- **Continuous Plankton Recorder samples:** downloaded by `R/04_cpr/01_ingest_cpr.R` from the NERACOOS ERDDAP dataset `gom_cpr_zooplankton_full` (GMRI); the EcoMon strata polygons are copied from `gom-plankton-data-products/geography/`.
