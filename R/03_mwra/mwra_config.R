## mwra_config.R  (MWRA step settings)
##
## The choices every MWRA step shares, in one place. Each step sources this
## file, so a step can also be run on its own from the repo root.
##
## `station` selects which station steps 2-4 build. run_mwra.R sets it to F22,
## runs steps 2-4, then sets it to F29 and runs them again. Run alone, a step
## builds F22.

if (!exists("station")) station <- "F22"

## Directories (raw/ holds tables extracted from the MWRA workbook and is not
## committed; the F22 tables in prepared/ and the figures of both stations are,
## the F29 tables are not)
MWRA_RAW_DIR      <- "data/environmental/mwra/raw"
MWRA_PREPARED_DIR <- "data/environmental/mwra/prepared"
MWRA_PLOT_DIR     <- "plots/mwra"

## Large copepods = Centropages + Pseudocalanus + Calanus, every taxon whose
## name starts with one of the three (C. typicus, C. hamatus, Centropages spp.,
## Pseudocalanus spp., Calanus finmarchicus). The prey size class sand lance
## select.
LARGE_COPEPOD_REGEX <- "^Centropages|^Pseudocalanus|^Calanus"

## Life stages counted: copepodites (C), females (F), males (M), and stage not
## identified (U, used for Pseudocalanus at F29). Nauplii (N) are left out:
## they are not in the size class. MWRA does not split copepodites by stage,
## so there is no CIII-adult equivalent of the WBTS/CMTS Calanus index.
LARGE_COPEPOD_STAGES <- c("C", "F", "M", "U")

## Growth season, DOY 30-204, from the DOY 204 abundance peak
## (MWRA_copepod_index.R, January 2026). Used at both stations.
GROWTH_DOY <- c(30, 204)

## Tows shallower than 15 m are flagged and not used. The
## standard tow is 25 m at F22 (about 80 m water depth) and 19 m at F29. The
## shallow F22 tows are mostly in April and include the two near-empty
## samples (2008-04-10, 5 m; 2009-04-10, 7 m).
MIN_TOW_DEPTH_M <- 15

## Seasonal reference curve: s(doy, bs = "cr", k = 8) on the sqrt scale, no
## year term. "cr", not the cyclic "cc": the curve covers DOY 30-204 only, and
## a cyclic smooth would force day 204 (the peak) to equal day 30.
K_DOY <- 8

## A year with fewer kept events than this is marked thin.
MIN_EVENTS <- 3
