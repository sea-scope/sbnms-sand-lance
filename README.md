# Sand lance on Stellwagen Bank

Northern sand lance (*Ammodytes dubius*) are a forage fish on Stellwagen Bank, in Stellwagen Bank National Marine Sanctuary: humpback whales, seabirds and predatory fish feed on them, and their numbers on the bank vary widely from year to year. This repository asks whether that variation, measured by the NOAA spring bottom trawl survey, follows **the copepod prey the parents fed on** three to four years earlier, **the delivery of that prey onto the bank** by currents, **winter temperature** at the sanctuary, or **bottom temperature** at the tow. It applies the shelf-wide framework of Suca et al. (2021) at the scale of one bank, with delivery measured by particle tracking (Thompson et al. 2025).

**Project page:** <https://sea-scope.github.io/sbnms-sand-lance/> ([PDF version](site/sbnms_sand_lance_project_page.pdf), archived at <https://doi.org/10.5281/zenodo.25396664>)

## What it found

- **Warm winters go with fewer sand lance.** Over 1983–2016, winter sea surface temperature at the sanctuary is the best single predictor of whether a spring tow on the bank catches sand lance, but it does not survive the correction for testing 17 indicators, and before the 2009 survey vessel change it does no better than no predictors.
- **Copepod prey and its delivery show no support.** The plankton recorder, the Massachusetts Water Resources Authority (MWRA), Fisheries and Oceans Canada (DFO) and time-series prey records, and the connectivity and accumulation terms do no better than no predictors, or run the wrong way.
- **The record limits what can be tested:** 44 spring tows on the bank in 31 years, 19 with sand lance, mostly one tow a year, a vessel change in 2009, and prey records that mostly start after 1999.

The plain-language reading is in [`docs/findings.md`](docs/findings.md).

## Documents

| Document | Contents |
|---|---|
| [`docs/findings.md`](docs/findings.md) | what the analysis says, for readers who do not need the statistics |
| [`docs/methods.md`](docs/methods.md) | data, indicators, design and model, with the reason for each choice |
| [`docs/results.md`](docs/results.md) | every result, step by step, with the checks |
| [`R/README.md`](R/README.md) | the pipeline: steps, settings, inputs |

## Layout

| Path | Contents |
|---|---|
| `run_sandlance.R` | runs the pipeline, steps 01–09, from the committed inputs |
| `settings.R` | optional paths: the MWRA workbooks (outside the repo) and the two source repos |
| `R/` | the pipeline: steps `01`–`09` (`03_mwra/` and `04_cpr/` are four-script steps with their own settings), and `00_refresh_inputs.R`, run by hand to update the inputs |
| `inputs/` | a committed copy of every input except the MWRA workbooks: the NEFSC survey tables, the files from the data-products and particle-tracking repos, and the ERDDAP downloads (CPR samples, bathymetry); [`inputs/MANIFEST.md`](inputs/MANIFEST.md) gives the source of each and [`inputs/inputs_log.csv`](inputs/inputs_log.csv) its version |
| `data/` | prepared data written by the pipeline |
| `summaries/` | tables written by the pipeline |
| `plots/` | figures written by the pipeline |
| `docs/` | findings, methods, results |
| `index.html`, `site/img/` | the project page and its images (served by GitHub Pages); the figures in `site/img/` are copies from `plots/` |
| `site/sbnms_sand_lance_project_page.pdf` | the project page as a PDF, made by `sh site/make_pdf.sh` (Chrome, following the page's print rules); rebuild it after any change to the page |

## Data terms

- **NEFSC bottom trawl survey:** the station and catch tables are NOAA's public survey data (InPort items 22560 and 22561) and are in `inputs/nefsc_survey/`.
- **MWRA zooplankton:** station F22 data come from the Massachusetts Water Resources Authority (MWRA) outfall monitoring program (workbook of 2025-12-29). MWRA provides the raw data on request; the workbooks are not redistributed here. They live outside the repo (`settings.R`), and the sample-level tables extracted from them (`data/environmental/mwra/raw/`) are never committed (`.gitignore`). The prepared tables for station F22 (sampling events, seasonal curve, event anomalies, annual index) and its figures are included, with credit to MWRA.
- **Station F29** (Center for Coastal Studies, Cape Cod Bay) is in the same workbook and is built for comparison only: its figures are included, its tables are not.
- **Everything else** is public or built from public data; sources in [`inputs/MANIFEST.md`](inputs/MANIFEST.md).

## Running it

1. **R packages:** data.table, dplyr, tidyr, readxl, sf, lubridate, mgcv, lme4, DHARMa, ggplot2, patchwork, scales, mapdata.
2. **Run.** Open `sbnms-sand-lance.Rproj` (scripts run from the repo root), then `source("run_sandlance.R")`. It runs from the committed copies in `inputs/`: no other repo, no data folder and no internet needed, and it reproduces the committed results. Each step reads the files the earlier steps wrote, so any step can also be run on its own.
3. **MWRA workbooks (optional).** They are not redistributed here (MWRA provides the raw data on request). With `SEASCOPE_DATA` set in `~/.Renviron` to the folder that holds `sand_lance/mwra/` (see `settings.R`), step 03 rebuilds the MWRA index from them. Without them, step 03 refits the station F22 index from its committed sampling events, which gives the same index.

## Updating the inputs

The inputs change only when you choose. `R/00_refresh_inputs.R`:
- copies from `gom-plankton-data-products` and `gom-particle-tracking`, if they sit beside this repo or are set in `settings.R`, taking each repo's last commit;
- downloads the CPR samples and the bathymetry from ERDDAP;
- reports every input as unchanged, changed (rows before and after) or kept (source not reachable).

It replaces nothing until `APPLY <- TRUE` is set at its top. After applying, rerun `run_sandlance.R` from the top and commit `inputs/` with the results. If the source repos or servers are gone, the committed copies still run the pipeline.

## Related repositories

- [`gom-plankton-data-products`](https://github.com/sea-scope/gom-plankton-data-products): satellite SST, DFO *Calanus* biomass, the WBTS and CMTS sentinel indices, and the sanctuary and EcoMon polygons used here.
- [`gom-particle-tracking`](https://github.com/sea-scope/gom-particle-tracking): the connectivity tables used here, from FVCOM particle tracking.
- [`gmb-narw-foraging`](https://github.com/sea-scope/gmb-narw-foraging): right whale foraging habitat at Grand Manan Basin, the companion study whose model-comparison design this one follows.

## Collaborators

- **Woods Hole Oceanographic Institution:** Joel Llopiz; Mei Sato; Rubao Ji; Isabel Honda.
- **Stellwagen Bank National Marine Sanctuary:** Tammy Silva and David Wiley.
- **University of Maine:** Jeffrey Runge.
- **NERACOOS:** Cameron Thompson (lead), Jacob Kritzer, Jackie Motyka.

## Data providers

NOAA Northeast Fisheries Science Center (bottom trawl survey, EcoMon strata); Massachusetts Water Resources Authority (station F22 zooplankton); Center for Coastal Studies (station F29); Fisheries and Oceans Canada (modeled *Calanus* biomass); Gulf of Maine Research Institute and the Continuous Plankton Recorder survey (CPR samples, through NERACOOS ERDDAP); NOAA OISST (sea surface temperature); the FVCOM circulation model (Changsheng Chen) and its FISCM particle-tracking module (Geoffrey Cowles), for connectivity.

## Acknowledgements

We thank the Massachusetts Water Resources Authority (MWRA) for providing the zooplankton data from station F22 in Massachusetts Bay and station F29 in Cape Cod Bay (sampled by the Center for Coastal Studies).

## Funding

This work was supported by the NOAA Climate Program Office under award NA22OAR4310557 to NERACOOS, with subawards to the University of Maine and the Woods Hole Oceanographic Institution.

These data and related items of information have not been formally disseminated by NOAA, and do not represent any agency determination, view, or policy.

## License

Code (`run_sandlance.R`, `settings.R`, `R/`): MIT. Prepared data, results, figures, documents and the project page: CC BY 4.0. Third-party inputs keep their own terms. See [`LICENSE`](LICENSE); to cite, see [`CITATION.cff`](CITATION.cff).

**Maintainer:** Cameron Thompson, NERACOOS

## References

- Suca, J. J., Wiley, D. N., Silva, T. L., et al. (2021). Sensitivity of sand lance to shifting prey and hydrography indicates forthcoming change to the northeast US shelf forage fish complex. *ICES Journal of Marine Science* 78, 1023–1037.
- Thompson, C. R. S., et al. (2025). Modeling the advective supply of *Calanus finmarchicus* to Stellwagen Bank as an indicator of sand lance foraging habitat. *Frontiers in Marine Science* 12, 1527073.
