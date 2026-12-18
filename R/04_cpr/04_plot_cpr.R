## 04_plot_cpr.R  (CPR step 4 of 4; step 04 of run_sandlance.R)
##
## Three figures:
##   CPR_WGoM_samples_map.png     every sample in the download box, by status,
##                                with strata 35, 36 and the sanctuary
##   CPR_WGoM_seasonal_curve.png  used samples by day of year, and the shared
##                                seasonal cycle
##   CPR_WGoM_annual_index.png    the annual index with 95% CI
##
## Reads the step 2-3 outputs in data/environmental/cpr/prepared/ and the
## EcoMon strata in inputs/data_products/.

source("R/04_cpr/cpr_config.R")
library(dplyr)
library(ggplot2)
library(patchwork)   # stacks the two seasonal panels

if (!dir.exists(CPR_PLOT_DIR)) dir.create(CPR_PLOT_DIR, recursive = TRUE)
cat("\n===== CPR figures =====\n")

theme_cpr <- theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(),
        plot.title = element_text(face = "bold"))


## ---------------------------------------------------------------------------
## 1. Read
## ---------------------------------------------------------------------------

samples <- read.csv(file.path(CPR_PREPARED_DIR, "CPR_WGoM_samples.csv"), stringsAsFactors = FALSE)
curve   <- read.csv(file.path(CPR_PREPARED_DIR, "CPR_WGoM_seasonal_curve.csv"))
index   <- read.csv(file.path(CPR_PREPARED_DIR, "CPR_WGoM_index_annual.csv"))
strata_coords <- read.csv(CPR_STRATA_FILE)
sbnms_xy <- read.csv("inputs/data_products/SBNMS.csv", header = FALSE, col.names = c("lon", "lat"))

area_label <- paste0("strata ", paste(CPR_STRATA, collapse = " + "), ", sanctuary counted as 36")


## ---------------------------------------------------------------------------
## 2. Map of the samples
## ---------------------------------------------------------------------------
## Status: used; in the area but twilight (left out); outside the area. The
## polygon outlines are drawn from their vertices (the strata file is in
## drawing order).

samples <- samples %>%
  mutate(status = ifelse(use, "used",
                  ifelse(in_area & day_night == "twilight", "in area, twilight (left out)",
                  ifelse(in_area, "in area, CV-CVI missing", "outside the area"))))
cat("samples by status:\n"); print(table(samples$status))

strata_draw <- strata_coords %>% filter(stratum_id %in% CPR_STRATA)

p_map <- ggplot() +
  geom_path(data = strata_draw, aes(lon, lat, group = stratum_id), colour = "grey35") +
  geom_path(data = sbnms_xy, aes(lon, lat), colour = "darkorange3", linewidth = 0.7) +
  geom_point(data = samples, aes(longitude, latitude, colour = status), size = 1, alpha = 0.7) +
  scale_colour_manual(values = c("used" = "steelblue4",
                                 "in area, twilight (left out)" = "goldenrod2",
                                 "in area, CV-CVI missing" = "firebrick",
                                 "outside the area" = "grey70")) +
  coord_quickmap() +
  labs(title = "Gulf of Maine CPR samples, western end of the line",
       subtitle = paste0("Grey: EcoMon strata ", paste(CPR_STRATA, collapse = " and "),
                         ". Orange: Stellwagen Bank NMS (counted as 36).",
                         "\nTwilight = sun between ", NIGHT_MAX_ELEV, " and +", DAY_MIN_ELEV, " degrees.",
                         "\nNo samples in the area after 2013 (the route moved north)."),
       x = NULL, y = NULL, colour = NULL) +
  theme_cpr + theme(legend.position = "bottom")

ggsave(file.path(CPR_PLOT_DIR, "CPR_WGoM_samples_map.png"), p_map,
       width = 7.5, height = 7.5, dpi = 200, bg = "white")


## ---------------------------------------------------------------------------
## 3. Seasonal curve
## ---------------------------------------------------------------------------
## Top: the used samples by day of year, day and night, on a log(x + 1) axis
## (pseudo-log, so zeros sit on the axis). Bottom: the shared seasonal cycle
## as a multiplier on each year's level, with its 95% band. Both share the day
## of year axis.

used <- samples %>% filter(use)

p_samples <- ggplot(used, aes(doy, cfin, colour = day_night)) +
  geom_point(size = 1.2, alpha = 0.6) +
  scale_y_continuous(trans = scales::pseudo_log_trans(sigma = 1, base = 10),
                     breaks = c(0, 10, 100, 1000, 10000, 100000), labels = scales::comma) +
  scale_colour_manual(values = c(day = "goldenrod3", night = "midnightblue")) +
  labs(title = paste0("C. finmarchicus CV-CVI, ", area_label),
       subtitle = paste0(nrow(used), " samples used, all years"),
       x = NULL, y = "ind / 100 m3 (log(x+1) axis)", colour = NULL) +
  theme_cpr + theme(legend.position = "top")

p_season <- ggplot(curve, aes(doy, multiplier)) +
  geom_hline(yintercept = 1, colour = "grey60") +
  geom_ribbon(aes(ymin = lo, ymax = hi), fill = "grey80") +
  geom_line(linewidth = 0.8) +
  scale_y_log10() +
  labs(subtitle = "Shared seasonal cycle, s(doy, cyclic): multiplier on each year's level",
       x = "Day of year", y = "multiplier (log axis)") +
  theme_cpr

p_season_both <- p_samples / p_season + plot_layout(heights = c(3, 2))
ggsave(file.path(CPR_PLOT_DIR, "CPR_WGoM_seasonal_curve.png"), p_season_both,
       width = 8, height = 7.5, dpi = 200, bg = "white")


## ---------------------------------------------------------------------------
## 4. Annual index
## ---------------------------------------------------------------------------
## Back-transformed levels on a log axis, 95% CI (too narrow: samples from one
## crossing are not independent). Open points = few-sample or partial years.
## Number = samples used. Grey band = the 2008-2012 regime-shift window.

index_plot <- index %>%
  filter(!is.na(cfin_gam_night_log)) %>%
  mutate(lo = exp(cfin_gam_night_log - 1.96 * cfin_gam_night_se),
         hi = exp(cfin_gam_night_log + 1.96 * cfin_gam_night_se),
         flag = ifelse(few_samples | partial_year,
                       paste0("1-", FEW_SAMPLES_MAX, " samples or half-year"), "more samples"))

p_index <- ggplot(index_plot, aes(bio_year, cfin_gam_night)) +
  annotate("rect", xmin = 2008, xmax = 2012, ymin = 0, ymax = Inf, fill = "grey92") +
  geom_linerange(aes(ymin = lo, ymax = hi), colour = "steelblue4", alpha = 0.5) +
  geom_point(aes(shape = flag), colour = "steelblue4", size = 2) +
  geom_text(aes(label = n_samples, y = hi), vjust = -0.5, size = 2.4, colour = "grey30") +
  scale_shape_manual(values = setNames(c(16, 1), c("more samples",
                                                   paste0("1-", FEW_SAMPLES_MAX, " samples or half-year")))) +
  scale_y_log10() +
  scale_x_continuous(breaks = seq(1960, 2015, 5)) +
  labs(title = "WGoM CPR annual index, C. finmarchicus CV-CVI",
       subtitle = paste0(area_label, ". Biological year (Aug of the year before - Jul), ",
                         "level at day ", READ_DOY, " at night, 95% CI.",
                         "\nYear as a factor + seasonal cycle + day/night (Tweedie). ",
                         "Number = samples. Grey band: 2008-2012 regime-shift window."),
       x = "biological year", y = "ind / 100 m3 (log axis)", shape = NULL) +
  theme_cpr + theme(legend.position = "bottom")

ggsave(file.path(CPR_PLOT_DIR, "CPR_WGoM_annual_index.png"), p_index,
       width = 9, height = 5, dpi = 200, bg = "white")

cat("-> wrote", CPR_PLOT_DIR, ": CPR_WGoM_samples_map.png, CPR_WGoM_seasonal_curve.png,",
    "CPR_WGoM_annual_index.png\n")
