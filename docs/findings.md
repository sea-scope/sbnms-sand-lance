# Findings: what the analysis can say about sand lance on Stellwagen Bank

*An ecological interpretation of the results. The design is in [`methods.md`](methods.md) and the statistical detail in [`results.md`](results.md).*

## Hypothesized mechanisms of sand lance catch

Northern sand lance (*Ammodytes dubius*) are a forage fish on Stellwagen Bank, in Stellwagen Bank National Marine Sanctuary: humpback whales, seabirds and predatory fish feed on them. Their numbers on the bank vary widely from year to year. Across the northeast US shelf, Suca et al. (2021) found that sand lance abundance tracked the copepod *Calanus finmarchicus* 3–4 years earlier, when the parents of the fish in the survey were feeding, and winter temperature. We asked whether the same holds on Stellwagen Bank itself, and whether the delivery of copepods onto the bank by currents matters too. The hypotheses:

- **A, prey for the parents:** more large copepods 3–4 years before, more sand lance;
- **E, delivery:** more water and copepods carried onto the bank from upstream 3–4 years before, more sand lance;
- **F, winter cost:** a warmer winter just before the survey, fewer sand lance, because buried fish burn their reserves faster when food is scarce;
- **G, burial:** warmer bottom water at the tow, fewer caught, because the fish stay in the sand.

## Available datasets for the analysis

- **Sand lance:** the NOAA spring bottom trawl survey, 1968–2025. Only tows on the bank count (within 2 km of the 40 m depth contour): 44 tows in 31 years, 19 with sand lance. Most years have a single tow on the bank. We model whether a tow caught sand lance, not how many: a few huge catches dominate the numbers (three tows hold 84% of the fish).
- **The 2009 vessel change:** the survey moved to a new ship and net in 2009. Catches since are far smaller (a median of 12 fish in a positive tow, against 551 before), and 4 of the 13 tows since 2009 caught sand lance.
- **Prey:** the Continuous Plankton Recorder near the bank (1961–2013), MWRA station F22 in Massachusetts Bay (from 2000), modeled *Calanus* biomass on and upstream of the bank (from 1999), and the Wilkinson Basin and Coastal Maine time series (from 2004 and 2008).
- **Delivery:** a circulation model with particle tracking, 1978–2016, gives the share of water reaching the sanctuary each spring from two survey strata (the one that contains the bank and one upstream along the coast of Maine) and from the three plankton stations (*connectivity*). Multiplied by prey at the source, it gives prey delivered (*accumulation*).
- **Temperature:** satellite winter sea surface temperature at the sanctuary (from 1983) and the bottom temperature recorded at each tow.

Most prey records start after 1999. Pushed back 3–4 years to the parents' feeding, they reach only 7 tows with sand lance, 3 of them before the vessel change. Only the plankton recorder, connectivity, winter temperature and bottom temperature reach back far enough to test with any power.

## Findings

**1. Warm winters correlated with fewer sand lance observations.**
Over 1983–2016, winter sea surface temperature at the sanctuary is the best single predictor of whether a spring tow on the bank catches sand lance. The chance of a catch falls from about 2 in 5 after an average winter to about 1 in 5 after a winter 0.9 °C warmer. This is the direction the winter-cost hypothesis predicts. It predicts left-out years better than any other indicator, and no single year reverses it.

**2. The support for winter temperature is not strong.**
After allowing for having tested 17 indicators, it is not significant. Before the vessel change (1983–2008), on its own it does no better than a model with no predictors. Much of its support comes from the years since 2009: winters before those tows averaged 0.9 °C warmer than before the earlier ones (6.3 against 5.4 °C), and only 2 of the 10 tows caught sand lance. Those are also the years of the new ship and net.

**3. Copepod prey shows no relationship.**
Neither the plankton recorder, the longest prey record, nor any other prey series predicts sand lance 3–4 years later. Alone, the recorder does worse than a model with no predictors. The shorter records (MWRA, modeled biomass, the time-series stations) reach too few tows to give a reliable answer either way.

**4. Delivery has a negative relationship with sand lance catch, the opposite of the expectation.**
At a 3-year lag, more water arriving from every source went with *fewer* sand lance, though none of these effects passes the statistical checks. If real, it suggests that currents act on the population through another mechanism, such as the retention of larvae on the bank. Sand lance larvae drift for about two months, Stellwagen Bank is a major source of larvae for the Great South Channel, and retention on the bank varies from year to year with local winds (Suca et al. 2022). The spring of the 3-year lag is also when the age-3 fish in the survey were drifting as larvae, so a spring of strong flow through the bank could mean more of them carried away.

**5. Bottom temperature at the tow does not explain catches.**
Tows in warmer bottom water were no less likely to catch sand lance.

**6. The data cannot support the shorter period with prey observations.**
We also tried a model for 2004–2016, when most prey records overlap. With 5 or fewer tows with sand lance in each comparison, most models split the tows with and without sand lance perfectly and their estimates ran off toward infinity. The results were indicative of statistical issues due to too few observations and we report it as attempted and set it aside.

## Discussion of results

- **The prey nulls are limits of detection, not evidence against the hypothesis.** With one tow in most years, 19 positive tows in all and prey records that mostly start after 1999, an effect would have to be large to be seen. The plankton recorder, the one long prey record, stops crossing the bank's area after 2013.
- **The trawl is a poor sampler of sand lance.** Sand lance spend much of their time buried, and whether they are in the sand when the trawl passes may depend on temperature, time of day and the disturbance of the trawl itself. A catch or a miss partly reflects behavior, not only abundance. The survey also catches age-2 and age-3 fish together with no age data, so the two lags cannot be separated.

## How to overcome data gaps

Objective 2 of this project (NOAA Climate Program Office, NA22OAR4310557) was to connect *Calanus* to sand lance on Stellwagen Bank as a forecast of the sanctuary's forage. The available data do not support that analysis, and so cannot support a forecast built on it. The main gaps are in the sand lance record; the prey and transport records add to them.

### Sand lance: the main limit

The main limit is the response. The bottom trawl survey gives few, poor observations of sand lance. It is designed for groundfish, not for a slender fish that buries in the sand and can slip through a trawl net. Whether a tow catches sand lance can depend on whether the fish are in the sand when the net passes and whether the net encounters a school. Because sand lance live in dense schools, most tows either miss them or hit a school. Of the 44 spring tows on the bank, 25 caught none, far more zeros than a count model expects (*zero inflation*). The catches that were made range from 1 to 30,052 fish, and three tows hold 84% of all the sand lance caught (a strongly *skewed* distribution). With 19 positive tows, counts like these cannot be modeled reliably, so only presence or absence was analyzed. Furthermore, the survey places its stations at random within strata much larger than the bank, so in any year it can miss the bank entirely: in 27 of the 58 years since 1968 no spring tow fell on the bank, and most years with a bank tow have only one. The survey records no ages, so age-2 and age-3 fish, and therefore the two lags, cannot be separated.

In 2009 the survey changed its vessel, net and towing protocol. Any gear change alters a time series. Because the survey is not designed around sand lance, nothing in it accounts for how the change affects their catchability, but since 2009, positive catches are far smaller (a median of 12 fish against 551 before) and fewer tows catch any (4 of 13 against 15 of 31).

Sampling designed for sand lance, such as sediment grabs where they bury, taken several times a year across the bank, would give far more information per year than the trawl. But testing what drives year-to-year change also needs many years of data.

### Prey: long, unbroken records

The prey hypotheses also need long, continuous prey records. The Continuous Plankton Recorder stands out for its length: samples near the bank go back to 1961, and it is the only prey record that reaches the early survey years. But a gap in sampling (no samples in 1975–1977) and a route change that took the recorder away from the bank after 2013 cut the years it can test. The other prey records (MWRA station F22, modeled *Calanus* biomass, the Wilkinson Basin and Coastal Maine time series) start between 1999 and 2008, so after the lag they meet mostly the survey years after the 2009 vessel change. Keeping these series running, and restoring a plankton recorder route across the western Gulf of Maine, is what will make them useful for questions like this one.

### Transport: circulation model versions

Connectivity and accumulation come from particle tracking in FVCOM hindcasts. The GoM3 hindcast used here ends in 2016, which is why every transport term stops in 2016. Later years come from GoM4 (2016–2022) and a newer version after that. The versions differ in grid and forcing and a long transport series cannot simply join them. One hindcast run consistently over the whole survey record would extend the transport terms past 2016.

## References

Suca, J. J., Ji, R., Baumann, H., et al. (2022). Larval transport pathways from three prominent sand lance habitats in the Gulf of Maine. *Fisheries Oceanography* 31, 333–352.

Suca, J. J., Wiley, D. N., Silva, T. L., et al. (2021). Sensitivity of sand lance to shifting prey and hydrography indicates forthcoming change to the northeast US shelf forage fish complex. *ICES Journal of Marine Science* 78, 1023–1037.
