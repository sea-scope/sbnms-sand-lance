## 09_figures.R   (step 09 of run_sandlance.R)  -- figures of the response
##
## PURPOSE
## -------
## Two figures of the response, for the documents and the project page:
##   1. where the tows are: every valid tow in the two survey strata, the bank
##      tows (start or end within 2 km of the 40 m bank polygon) picked out,
##      sand lance catch by symbol size, spring and fall side by side;
##   2. the spring bank tows through time: sand lance per tow, every tow
##      including the zeros, coloured by survey vessel.
## Fits nothing.
##
## RUN ORDER: after R/02_load_svcat.R (reads its tow table) and R/01_load_svsta.R
## (the 2 km buffer ring). The bathymetry is downloaded once from NOAA
## CoastWatch ERDDAP (ETOPO, 1 arc-minute) and kept in cache/.
##
## INPUTS
##   data/sand_lance/prepared/svsta_tows_with_catch.csv   (R/02_load_svcat.R)
##   data/sand_lance/prepared/bank_40m_buffer_2km.csv     (R/01_load_svsta.R)
##   inputs/data_products/SBNMS.csv, SBNMS_40m_latlon.csv (sanctuary, 40 m bank)
##
## OUTPUTS
##   plots/figures/bank_map.png
##   plots/figures/spring_bank_catches.png
##
## Straight-line and sectioned. Each block prints what it found.

library(data.table)
library(ggplot2)
library(scales)
library(mapdata)   # the full-resolution coastline (worldHires)


## ===========================================================================
## 0. Setup
## ===========================================================================

TOWS_CSV   <- "data/sand_lance/prepared/svsta_tows_with_catch.csv"
BUFFER_CSV <- "data/sand_lance/prepared/bank_40m_buffer_2km.csv"
SBNMS_CSV  <- "inputs/data_products/SBNMS.csv"
BANK_CSV   <- "inputs/data_products/SBNMS_40m_latlon.csv"
for (f in c(TOWS_CSV, BUFFER_CSV, SBNMS_CSV, BANK_CSV)) {
  if (!file.exists(f)) stop("missing input: ", f)
}

out_plots <- "plots/figures"
if (!dir.exists(out_plots)) dir.create(out_plots, recursive = TRUE)

## Colours shared with the model comparison figures (step 08).
col_blue  <- "#2a78d6"   # tows with sand lance; the Albatross IV years
col_amber <- "#c8780a"   # the Henry B. Bigelow years
col_grey  <- "#898781"
col_ink   <- "#0b0b0b"
col_ink2  <- "#52514e"
col_land  <- "#d9d4c7"
col_sanct <- "#1b5e20"   # sanctuary boundary
col_bank  <- "#4caf50"   # 40 m bank polygon and its 2 km buffer

theme_fig <- theme_minimal(base_size = 13) +
  theme(plot.title       = element_text(size = 16, face = "bold", colour = col_ink),
        plot.subtitle    = element_text(size = 11.5, colour = col_ink2),
        plot.caption     = element_text(size = 10, colour = col_ink2, hjust = 0),
        strip.text       = element_text(size = 13, face = "bold", colour = col_ink),
        legend.position  = "bottom",
        panel.grid.minor = element_blank(),
        plot.background  = element_rect(fill = "white", colour = NA))


## ===========================================================================
## 1. The tows
## ===========================================================================
## Valid tows only: a tow that caught nothing at all is a failed tow, not a
## sand lance absence (step 02, section 7b).

tows <- fread(TOWS_CSV)
cat("tows in the two strata:", nrow(tows), "\n")

tows <- tows[tow_valid == TRUE]
cat("valid tows:", nrow(tows), "\n")

## Tows with no position cannot be drawn on the map. Figure 2 does not need
## a position, so it keeps every bank tow.
tows_map <- tows[!is.na(lat) & !is.na(lon)]
cat("valid tows with a position:", nrow(tows_map),
    " (bank tows without one:", tows[bank_2km == TRUE & (is.na(lat) | is.na(lon)), .N], ")\n")

## Three kinds of tow on the map.
tows_map[, kind := fifelse(bank_2km != TRUE, "off the bank",
                   fifelse(sand_lance_catch_num > 0, "bank, sand lance", "bank, none"))]
print(tows_map[, .N, by = .(season, kind)][order(season, kind)])

## Season labels with the bank counts, so each panel says what it holds.
bank_counts <- tows_map[bank_2km == TRUE,
                        .(tows = .N, pos = sum(sand_lance_catch_num > 0)), by = season]
bank_counts[, label := sprintf("%s: %d bank tows, %d with sand lance",
                               tools::toTitleCase(season), tows, pos)]
tows_map <- merge(tows_map, bank_counts[, .(season, label)], by = "season", all.x = TRUE)
tows_map[, label := factor(label, levels = bank_counts[order(season, decreasing = TRUE)]$label)]   # spring first


## ===========================================================================
## 2. Map layers: bathymetry, land, sanctuary, bank
## ===========================================================================

map_xlim <- c(-70.85, -69.95)
map_ylim <- c( 41.95,  42.85)

## Bathymetry: ETOPO (1 arc-minute) from NOAA CoastWatch ERDDAP, downloaded
## once for a box a little larger than the map and kept in cache/.
bathy_file <- "cache/etopo1_sbnms_71.2W_69.6W_41.7N_43.1N.csv"
if (!file.exists(bathy_file)) {
  if (!dir.exists("cache")) dir.create("cache", recursive = TRUE)
  erddap_url <- paste0(
    "https://coastwatch.pfeg.noaa.gov/erddap/griddap/etopo180.csv?",
    "altitude%5B(41.7):1:(43.1)%5D%5B(-71.2):1:(-69.6)%5D")
  download.file(erddap_url, bathy_file, mode = "wb")
}
## ERDDAP csv: a header row, a units row (skipped), then lat, lon, altitude
## (m, negative below sea level).
etopo <- fread(bathy_file, skip = 2, header = FALSE,
               col.names = c("lat", "lon", "altitude"))
cat("bathymetry points:", nrow(etopo), "\n")

## Land outline at full resolution (mapdata), US only in this box.
land <- as.data.table(map_data("worldHires", region = "USA"))
cat("land outline points:", nrow(land), "\n")

sanctuary <- fread(SBNMS_CSV, header = FALSE, col.names = c("lon", "lat"))
bank40    <- fread(BANK_CSV,  header = FALSE, col.names = c("lon", "lat"))
buffer2km <- fread(BUFFER_CSV)


## ===========================================================================
## 3. Figure 1: where the tows are
## ===========================================================================

p_map <- ggplot() +
  geom_contour(data = etopo, aes(lon, lat, z = altitude), breaks = c(-100, -50),
               colour = "grey75", linewidth = 0.3) +
  geom_polygon(data = land, aes(long, lat, group = group),
               fill = col_land, colour = "grey55", linewidth = 0.25) +
  geom_polygon(data = sanctuary, aes(lon, lat), fill = NA,
               colour = col_sanct, linewidth = 0.8) +
  geom_polygon(data = buffer2km, aes(lon, lat), fill = col_bank, alpha = 0.12,
               colour = col_bank, linewidth = 0.4) +
  geom_path(data = bank40, aes(lon, lat), colour = col_bank,
            linewidth = 0.6, linetype = "dashed") +
  ## off the bank: small grey crosses (effort only)
  geom_point(data = tows_map[kind == "off the bank"], aes(lon, lat),
             shape = 4, size = 0.7, colour = col_grey, alpha = 0.6) +
  ## on the bank, no sand lance: open circles
  geom_point(data = tows_map[kind == "bank, none"], aes(lon, lat),
             shape = 21, size = 1.8, fill = "white", colour = col_ink, stroke = 0.5) +
  ## on the bank, sand lance: filled, sized by catch
  geom_point(data = tows_map[kind == "bank, sand lance"],
             aes(lon, lat, size = sand_lance_catch_num),
             shape = 21, fill = col_blue, colour = "white", stroke = 0.3, alpha = 0.85) +
  scale_size_continuous(trans = "log10", range = c(1.5, 9), breaks = c(1, 10, 100, 1000, 10000),
                        labels = label_comma(), name = "Sand lance per tow") +
  facet_wrap(~ label) +
  coord_quickmap(xlim = map_xlim, ylim = map_ylim, expand = FALSE) +
  labs(title = "NOAA bottom trawl survey tows on Stellwagen Bank",
       subtitle = paste0("Dark green: sanctuary. Dashed: 40 m bank. Shaded: within 2 km of it (the bank tows).\n",
                         "Open circles: bank tows with no sand lance. Crosses: other tows."),
       x = NULL, y = NULL) +
  theme_fig +
  theme(panel.background = element_rect(fill = "#f3f7fa", colour = NA),
        panel.grid.major = element_blank())

ggsave(file.path(out_plots, "bank_map.png"), p_map, width = 9.5, height = 7.6, dpi = 200, bg = "white")
cat("wrote bank_map.png\n")


## ===========================================================================
## 4. Figure 2: the spring bank tows through time
## ===========================================================================
## Every spring bank tow, zeros included, on a log scale that keeps zero
## (pseudo-log). Colour = survey vessel: the 2009 change to the Henry B.
## Bigelow came with a new net and towing protocol.

spring <- tows[season == "spring" & bank_2km == TRUE]
spring[, vessel := fifelse(year >= 2009, "Henry B. Bigelow (2009-)", "Albatross IV (to 2008)")]
cat("\nspring bank tows:", nrow(spring), " with sand lance:", spring[sand_lance_catch_num > 0, .N],
    " years:", uniqueN(spring$year), "\n")
print(spring[, .(tows = .N, pos = sum(sand_lance_catch_num > 0),
                 median_positive = median(as.numeric(sand_lance_catch_num[sand_lance_catch_num > 0]))),
             by = vessel])   # as.numeric: an even-length median is fractional, so every group must return a double

p_catch <- ggplot(spring, aes(year, sand_lance_catch_num, colour = vessel)) +
  geom_vline(xintercept = 2008.5, colour = col_grey, linetype = "dashed", linewidth = 0.5) +
  geom_point(size = 3, alpha = 0.85) +
  scale_y_continuous(trans = pseudo_log_trans(base = 10),
                     breaks = c(0, 1, 10, 100, 1000, 10000, 30000), labels = label_comma()) +
  scale_colour_manual(values = c("Albatross IV (to 2008)" = col_blue,
                                 "Henry B. Bigelow (2009-)" = col_amber), name = NULL) +
  labs(title = "Sand lance in spring bank tows, 1968-2025",
       subtitle = sprintf(paste0("%d tows in %d years, %d with sand lance. Most years have one bank tow. ",
                                 "Zeros sit on the bottom line."),
                          nrow(spring), uniqueN(spring$year), spring[sand_lance_catch_num > 0, .N]),
       x = NULL, y = "Sand lance per tow") +
  theme_fig

ggsave(file.path(out_plots, "spring_bank_catches.png"), p_catch, width = 11, height = 5.5, dpi = 200, bg = "white")
cat("wrote spring_bank_catches.png\n")

cat("\nwrote bank_map.png and spring_bank_catches.png ->", out_plots, "\n")
