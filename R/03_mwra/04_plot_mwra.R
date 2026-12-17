## 04_plot_mwra.R  (MWRA step 4 of 4; step 03 of run_sandlance.R)
##
## Two figures for `station`:
##   MWRA_<station>_seasonal_curve.png  growth-season events and the reference
##                                      curve; shallow tows shown but not used
##   MWRA_<station>_annual_index.png    the annual large-copepod anomaly
##
## Reads the step 2 and 3 outputs in data/environmental/mwra/prepared/.

source("R/03_mwra/mwra_config.R")
library(dplyr)
library(ggplot2)

if (!dir.exists(MWRA_PLOT_DIR)) dir.create(MWRA_PLOT_DIR, recursive = TRUE)
cat("\n===== MWRA figures:", station, "=====\n")

theme_mwra <- theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(),
        plot.title = element_text(face = "bold"))


## ---------------------------------------------------------------------------
## 1. Read
## ---------------------------------------------------------------------------

events  <- read.csv(file.path(MWRA_PREPARED_DIR, paste0("MWRA_", station, "_events.csv")))
curve   <- read.csv(file.path(MWRA_PREPARED_DIR, paste0("MWRA_", station, "_reference_curve.csv")))
annual  <- read.csv(file.path(MWRA_PREPARED_DIR, paste0("MWRA_", station, "_index_annual.csv")))

shallow_label <- paste0("tow < ", MIN_TOW_DEPTH_M, " m, not used")
thin_label    <- paste0("thin (< ", MIN_EVENTS, " events)")

events_window <- events %>%
  filter(day_of_year >= GROWTH_DOY[1], day_of_year <= GROWTH_DOY[2]) %>%
  mutate(status = ifelse(use, "used", shallow_label))


## ---------------------------------------------------------------------------
## 2. Seasonal curve
## ---------------------------------------------------------------------------
## The curve is fitted on the sqrt scale; squaring the fit and its 95% band
## puts it back in ind/m3. The y axis is sqrt-scaled so the plotted distance
## matches the scale the anomaly is measured on. The lower band is floored at
## zero before squaring, since a negative sqrt value has no meaning here.

curve <- curve %>%
  mutate(fit_ind = fit^2,
         lo_ind  = pmax(fit - 1.96 * se_fit, 0)^2,
         hi_ind  = (fit + 1.96 * se_fit)^2)

p_curve <- ggplot() +
  geom_ribbon(data = curve, aes(day_of_year, ymin = lo_ind, ymax = hi_ind),
              fill = "grey80") +
  geom_line(data = curve, aes(day_of_year, fit_ind), linewidth = 0.8) +
  geom_point(data = events_window,
             aes(day_of_year, large_cop, colour = status, shape = status),
             size = 2, alpha = 0.8) +
  expand_limits(y = 0) +   # show zero on the sqrt axis at every station
  scale_y_sqrt(labels = scales::comma) +
  scale_colour_manual(values = setNames(c("steelblue4", "firebrick"), c("used", shallow_label))) +
  scale_shape_manual(values = setNames(c(16, 2), c("used", shallow_label))) +
  labs(title = paste0("MWRA ", station, ": large copepods, growth season"),
       subtitle = paste0("Centropages + Pseudocalanus + Calanus, DOY ",
                         GROWTH_DOY[1], "-", GROWTH_DOY[2],
                         "\nReference curve s(DOY, cr) on the sqrt scale, all years pooled"),
       x = "Day of year", y = "Individuals per m3 (sqrt axis)",
       colour = NULL, shape = NULL) +
  theme_mwra + theme(legend.position = "bottom")

ggsave(file.path(MWRA_PLOT_DIR, paste0("MWRA_", station, "_seasonal_curve.png")),
       p_curve, width = 8, height = 5.5, dpi = 200, bg = "white")


## ---------------------------------------------------------------------------
## 3. Annual index
## ---------------------------------------------------------------------------

annual <- annual %>%
  mutate(bar_fill = ifelse(thin, thin_label, "index"))

p_annual <- ggplot(annual, aes(year, large_cop_anom, fill = bar_fill)) +
  geom_hline(yintercept = 0, colour = "grey40") +
  geom_col(width = 0.75) +
  geom_text(aes(label = n_events,
                vjust = ifelse(large_cop_anom >= 0, -0.4, 1.3)),
            size = 2.8, colour = "grey30") +
  scale_fill_manual(values = setNames(c("steelblue4", "grey70"), c("index", thin_label))) +
  labs(title = paste0("MWRA ", station, ": annual large-copepod anomaly"),
       subtitle = paste0("Mean event departure from the seasonal curve (sqrt scale), DOY ",
                         GROWTH_DOY[1], "-", GROWTH_DOY[2],
                         "; number = events used"),
       x = NULL, y = "Anomaly, sqrt(ind/m3)", fill = NULL) +
  theme_mwra + theme(legend.position = "bottom")

ggsave(file.path(MWRA_PLOT_DIR, paste0("MWRA_", station, "_annual_index.png")),
       p_annual, width = 8, height = 4.5, dpi = 200, bg = "white")

cat("-> wrote", MWRA_PLOT_DIR, ": MWRA_", station,
    "_seasonal_curve.png, _annual_index.png\n", sep = "")
