## 03_fit_mwra_index.R  (MWRA step 3 of 4; step 03 of run_sandlance.R)
##
## The annual large-copepod index at `station`: each event's departure from
## the seasonal curve, averaged within the year.
##
## WHY A DOY ANOMALY. F22 sampling dates change in 2011: Feb-May goes from
## three events (~DOY 38, 58, 98) to four (~DOY 38, 80, 102, 135), across the
## steep rise of the spring bloom. A raw annual mean would step at 2011 for
## that reason alone. Subtracting the seasonal curve first leaves "how high was
## the prey field this year, given when it was sampled". Raw means are written
## alongside so the size of the step stays visible.
##
## WHY NOT A YEAR SMOOTH. s(year, k = 4-5) over 25 years gives a smooth
## multi-decadal curve with no year-to-year variation, which cannot serve as
## an annual predictor.
##
## Construction:
##   - events in DOY 30-204, shallow tows (< 15 m) left out
##   - zeros kept: they are counted samples, and sqrt(0) is defined
##   - curve: sqrt(large_cop) ~ s(day_of_year, bs = "cr", k = 8), REML, no
##     year term, fitted on the windowed events of all years together. There is
##     no reference period, so the anomaly is relative to the record-mean
##     seasonal cycle.
##   - event anomaly = sqrt(observed) - curve, on the sqrt scale
##   - annual index = mean event anomaly in the year
##
## Units are individuals per m3, not per m2 as at WBTS/CMTS.
##
## Reads  data/environmental/mwra/prepared/MWRA_<station>_events.csv
## Writes data/environmental/mwra/prepared/
##          MWRA_<station>_index_annual.csv   (F22: read by step 05)
##          MWRA_<station>_event_anomalies.csv
##          MWRA_<station>_reference_curve.csv
##        plots/mwra/MWRA_<station>_reference_curve_dharma.png

source("R/03_mwra/mwra_config.R")
library(dplyr)
library(mgcv)
library(DHARMa)

if (!dir.exists(MWRA_PLOT_DIR)) dir.create(MWRA_PLOT_DIR, recursive = TRUE)
cat("\n===== MWRA index:", station, "=====\n")


## ---------------------------------------------------------------------------
## 1. Read events and keep the growth season
## ---------------------------------------------------------------------------

events <- read.csv(file.path(MWRA_PREPARED_DIR, paste0("MWRA_", station, "_events.csv")),
                   stringsAsFactors = FALSE)
events$DATE <- as.Date(events$DATE)
cat("events:", nrow(events), "\n")

events_window <- events %>%
  filter(day_of_year >= GROWTH_DOY[1], day_of_year <= GROWTH_DOY[2])
cat("in DOY", GROWTH_DOY[1], "-", GROWTH_DOY[2], ":", nrow(events_window), "\n")


## ---------------------------------------------------------------------------
## 2. Leave out shallow tows
## ---------------------------------------------------------------------------

events_dropped <- events_window %>% filter(!use)
events_used    <- events_window %>% filter(use)
cat("shallow tows left out:", nrow(events_dropped), "| events used:", nrow(events_used), "\n")
if (nrow(events_dropped) > 0) {
  print(events_dropped[, c("DATE", "day_of_year", "TOW_DEPTH_M", "large_cop")])
}
cat("zero-abundance events used:", sum(events_used$large_cop == 0), "\n")


## ---------------------------------------------------------------------------
## 3. Seasonal reference curve
## ---------------------------------------------------------------------------

events_used$y <- sqrt(events_used$large_cop)

ref_curve <- gam(y ~ s(day_of_year, bs = "cr", k = K_DOY),
                 data = events_used, method = "REML")
print(summary(ref_curve))


## ---------------------------------------------------------------------------
## 4. Residual check (DHARMa)
## ---------------------------------------------------------------------------
## Same checks as the sentinel GAMs: uniformity (KS) and dispersion. Seeded so
## a rerun gives the same p-values.

set.seed(1)
ref_resid <- simulateResiduals(ref_curve, n = 1000)
p_uniformity <- testUniformity(ref_resid, plot = FALSE)$p.value
p_dispersion <- testDispersion(ref_resid, plot = FALSE)$p.value
cat("\nDHARMa uniformity p =", round(p_uniformity, 3),
    "| dispersion p =", round(p_dispersion, 3), "\n")

png(file.path(MWRA_PLOT_DIR, paste0("MWRA_", station, "_reference_curve_dharma.png")),
    width = 9, height = 4.5, units = "in", res = 150)
plot(ref_resid)
dev.off()


## ---------------------------------------------------------------------------
## 5. Event anomalies
## ---------------------------------------------------------------------------
## expected = the curve at the event's day of year (sqrt scale).

events_used$expected <- as.numeric(predict(ref_curve, newdata = events_used))
events_used$anomaly  <- events_used$y - events_used$expected


## ---------------------------------------------------------------------------
## 6. Annual index
## ---------------------------------------------------------------------------
## large_cop_raw is the mean on the sqrt scale, squared back to ind/m3, so it
## is comparable with the anomaly (both average sqrt values).

annual_used <- events_used %>%
  group_by(station, year) %>%
  summarise(
    n_events       = n(),
    doy_min        = min(day_of_year),
    doy_max        = max(day_of_year),
    large_cop_anom = mean(anomaly),
    large_cop_raw  = mean(y)^2,
    .groups = "drop"
  )

dropped_by_year <- events_dropped %>% count(year, name = "n_shallow_dropped")

annual <- annual_used %>%
  left_join(dropped_by_year, by = "year") %>%
  mutate(
    n_shallow_dropped = ifelse(is.na(n_shallow_dropped), 0L, n_shallow_dropped),
    thin              = n_events < MIN_EVENTS
  ) %>%
  select(station, year, n_events, n_shallow_dropped, doy_min, doy_max,
         large_cop_anom, large_cop_raw, thin)

## A year whose only window events were shallow tows would disappear here.
years_lost <- setdiff(unique(events_window$year), annual$year)
cat("\nyears:", nrow(annual), "(", min(annual$year), "-", max(annual$year), ")",
    "| thin (<", MIN_EVENTS, "events):", sum(annual$thin),
    "| years lost to the tow filter:", length(years_lost), "\n")
print(as.data.frame(annual %>% mutate(across(c(large_cop_anom, large_cop_raw), ~ round(.x, 2)))))


## ---------------------------------------------------------------------------
## 7. Reference curve on a daily grid, for the figure
## ---------------------------------------------------------------------------

curve_grid <- data.frame(day_of_year = GROWTH_DOY[1]:GROWTH_DOY[2])
curve_pred <- predict(ref_curve, newdata = curve_grid, se.fit = TRUE)
curve_grid$fit    <- as.numeric(curve_pred$fit)
curve_grid$se_fit <- as.numeric(curve_pred$se.fit)


## ---------------------------------------------------------------------------
## 8. Write
## ---------------------------------------------------------------------------

write.csv(annual,
          file.path(MWRA_PREPARED_DIR, paste0("MWRA_", station, "_index_annual.csv")),
          row.names = FALSE)
write.csv(events_used %>% select(station, EVENT_ID, DATE, year, day_of_year,
                                 TOW_DEPTH_M, large_cop, y, expected, anomaly),
          file.path(MWRA_PREPARED_DIR, paste0("MWRA_", station, "_event_anomalies.csv")),
          row.names = FALSE)
write.csv(curve_grid,
          file.path(MWRA_PREPARED_DIR, paste0("MWRA_", station, "_reference_curve.csv")),
          row.names = FALSE)
cat("-> wrote", MWRA_PREPARED_DIR, ": MWRA_", station,
    "_index_annual.csv, _event_anomalies.csv, _reference_curve.csv\n", sep = "")
