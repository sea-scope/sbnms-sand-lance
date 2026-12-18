## cpr_config.R  (CPR step settings)
##
## The choices every CPR step shares, in one place. Each step sources this
## file, so a step can also be run on its own from the repo root.
##
## The index is the Gulf of Maine Continuous Plankton Recorder (CPR)
## C. finmarchicus CV-CVI index for strata 35 + 36, built the way the right
## whale analysis at Grand Manan Basin (GMB; sea-scope/gmb-narw-foraging)
## builds its Western Scotian Shelf (WSS) CPR index
## (gom-plankton-data-products cpr/R/cpr_03_annual_index.R).

## Directories. The two ERDDAP downloads are committed copies in inputs/cpr/,
## and the EcoMon strata a committed copy in inputs/data_products/, so the CPR
## step runs with no internet and no other repo. R/00_refresh_inputs.R
## downloads them again (using the ERDDAP_* and DOWNLOAD_* settings below) and
## replaces the copies when asked.
CPR_INPUT_DIR    <- "inputs/cpr"
CPR_STRATA_FILE  <- "inputs/data_products/EMstrata_v4_coords.csv"
CPR_PREPARED_DIR <- "data/environmental/cpr/prepared"
CPR_PLOT_DIR     <- "plots/cpr"

## Source: the full Gulf of Maine CPR record on the NERACOOS ERDDAP server,
## published by GMRI. Long format, one row per sample x taxon x stage, abundance
## per 100 m3, July 1961 - November 2024. Public. R/00_refresh_inputs.R
## downloads it into inputs/cpr/.
ERDDAP_BASE    <- "https://data.neracoos.org/erddap/tabledap/"
ERDDAP_DATASET <- "gom_cpr_zooplankton_full"

## Download box: a rectangle that covers EcoMon strata 35 and 36 and the
## sanctuary. Step 2 then keeps only samples inside the polygons themselves.
## (Stratum 35 spans 41.78-42.87 N, 70.95-69.91 W; stratum 36 spans
## 42.03-43.43 N, 70.67-69.72 W.)
DOWNLOAD_LON <- c(-71.0, -69.6)
DOWNLOAD_LAT <- c(41.7, 43.5)

## The area the index describes: EcoMon strata 35 and 36, with
## every sample inside the sanctuary counted in, as stratum 36. Upstream strata
## 37 (Wilkinson Basin) and 40 (coastal Maine) are left out. From 2014 the CPR
## route runs east from Casco Bay and never comes south of 43.08 N, so 37 and
## 40 would not extend the record past 2013. Leaving 40 out also keeps the few
## earlier Portland-route samples from being mixed in.
CPR_STRATA <- c(35L, 36L)

## Taxon and stages. C. finmarchicus CV-CVI, the stage match to the DFO
## C. finmarchicus CIV-CVI product, and the stages the GMB index uses. ERDDAP carries the CV-CVI total as an aggregate stage
## code: "copepodite v-vi" (and "v-vi" in some older WSS samples). The separate
## "copepodite v" and "copepodite vi" rows are mostly zero and must NOT be added
## on top: the aggregate is the count. Checked: summing the two
## aggregate codes reproduces Jerome Pinti's WSS cfin_abund for 1,177 of 1,179
## samples (the other 2 are missing on ERDDAP and 0 in his file).
CFIN_TAXON  <- "Calanus finmarchicus"
CFIN_STAGES <- c("copepodite v-vi", "v-vi")

## Day / night from the sun's elevation at the sample time and position.
## Above +20 degrees is day, below -20 is night, and samples between are
## twilight and are left out: the diel migration bias cannot be corrected
## there. This reproduces Pinti's WSS classification exactly (checked):
## every sample he kept as day is at 20.0 degrees or higher,
## every night sample at -20.1 or lower, and none of his kept samples lies
## between. Times before 1977 are 05:00 or 17:00 UTC stamps, which this
## rule classes as night and day, as Pinti assumed.
DAY_MIN_ELEV   <- 20
NIGHT_MAX_ELEV <- -20

## The biological year: August 1 of the year before to July 31 (the GMB
## definition). Index year 1990 = samples from August 1989 to July 1990. The
## year spans the autumn stock going into diapause and the spring-summer
## generation it produces, so a cyclic seasonal smooth is valid.
BIO_YEAR_START_MONTH <- 8L

## Model, the same terms as GMB (REML):
##   cfin ~ bio_year_f + s(doy, bs = "cc", k = K_DOY) + day_night   Tweedie, log link
## The index is each year's level read at READ_DOY (mid-April) at NIGHT, on
## the log (link) scale. The seasonal shape is shared by all years, so the day
## and the day/night state set only the reported level, not the ranking.
K_DOY    <- 30
READ_DOY <- 105L

## A year with this many samples or fewer is flagged (kept in the index, as in
## GMB, so a drop-one-year check can show whether it drives a result).
FEW_SAMPLES_MAX <- 3
