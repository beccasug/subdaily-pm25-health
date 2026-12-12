##============================================================================##
## 05 - Model results visualization

## setup ---------------------------------------------------------------------

pacman::p_load(
  tidyverse, #tidy data toolkit
  magrittr,  #mapping functions, extended pipe
  gghighlight
)

## data wrangle -------------------------------------------------------------

### AQI results 

aqi_results_lbl <- aqi_results %>%
  # filter for estimates of interest
  filter(!variable %in% c("tmmx_C", "holiday", "sph")) %>% 
  mutate(
    Daily_AQI_Cat = factor(case_when(
      str_detect(variable, "_good") ~ "Good",
      str_detect(variable, "_mod") ~ "Moderate",
      str_detect(variable, "_unhs|_unh_sg") ~ "Unhealthy for Sensitive",
      str_detect(variable, "AQI_unh_hours|daily_AQI_unh") ~ "Unhealthy",
      str_detect(variable, "AQI_vunh_hours|daily_AQI_vunh") ~ "Very Unhealthy",
      str_detect(variable, "AQI_haz_hours|daily_AQI_haz") ~ "Hazardous",
    ), 
    levels = c("Good", "Moderate", "Unhealthy for Sensitive", "Unhealthy", "Very Unhealthy", "Hazardous"), ordered = T),
    aqi_exp = case_when(
      Exposure == "AQI_good_hours" ~ "Subdaily AQI",
      Exposure == "AQI_mod_hours" ~ "Subdaily AQI",
      Exposure == "AQI_unh_hours" ~ "Subdaily AQI",
      Exposure == "AQI_unhs_hours" ~ "Subdaily AQI",
      Exposure == "AQI_vunh_hours" ~ "Subdaily AQI",
      Exposure == "AQI_haz_hours" ~ "Subdaily AQI",
      Exposure == "daily_AQI_good" ~ "Daily AQI",
      Exposure == "daily_AQI_mod" ~ "Daily AQI",
      Exposure == "daily_AQI_unh_sg" ~ "Daily AQI",
      Exposure == "daily_AQI_unh" ~ "Daily AQI",
      Exposure == "daily_AQI_vunh" ~ "Daily AQI",
      Exposure == "daily_AQI_haz" ~ "Daily AQI",
    ),
    Exposure = case_when(
      Exposure == "AQI_good_hours" ~ "AQI: Good",
      Exposure == "AQI_mod_hours" ~ "AQI: Moderate",
      Exposure == "AQI_unhs_hours" ~ "AQI: Unhealthy",
      Exposure == "AQI_unh_hours" ~ "AQI: Unhealthy (sensitive groups)",
      Exposure == "AQI_vunh_hours" ~ "AQI: Very unhealthy",
      Exposure == "AQI_haz_hours" ~ "AQI: Hazardous",
      Exposure == "daily_AQI_good" ~ "AQI: Good",
      Exposure == "daily_AQI_mod" ~ "AQI: Moderate",
      Exposure == "daily_AQI_unh_sg" ~ "AQI: Unhealthy (sensitive groups)",
      Exposure == "daily_AQI_unh" ~ "AQI: Unhealthy",
      Exposure == "daily_AQI_vunh" ~ "AQI: Very unhealthy",
      Exposure == "daily_AQI_haz" ~ "AQI: Hazardous",
    ),
    Exposure_fct = factor(Exposure, 
                          levels = c("AQI: Good",
                                     "AQI: Moderate",
                                     "AQI: Unhealthy (sensitive groups)",
                                     "AQI: Unhealthy",
                                     "AQI: Very unhealthy",
                                     "AQI: Hazardous"
                          ),
                          ordered = T)
  )

untrans_results_lbl <- untransformed_results %>%
  filter(variable == "exposure") %>% 
  mutate(
    aqi_exp = case_when(
      Exposure == "PM_daily_avg" ~ "Daily",
      Exposure == "max_exceedance_hours" ~ "Subdaily",
      Exposure == "PM_max_1hr" ~ "Subdaily",
      Exposure == "PM_max_2hr" ~ "Subdaily",
      Exposure == "PM_max_4hr" ~ "Subdaily",
      Exposure == "PM_max_8hr" ~ "Subdaily",
    ),
    Outcome = case_when(
      Outcome == "total_edvs" ~ "Total EDVs",
      Outcome == "heat_related" ~ "Heat-related",
      Outcome == "all_resp" ~ "Resp: all",
      Outcome == "asthma" ~ "Resp: Asthma",
      Outcome == "copd" ~ "Resp: COPD",
      Outcome == "all_cvd" ~ "CVD: all",
      Outcome == "mi" ~ "CVD: MI",
      Outcome == "all_mh" ~ "Mental health: all",
    ),
    Exposure = case_when(
      Exposure == "PM_daily_avg" ~ "Avg. daily PM",
      Exposure == "max_exceedance_hours" ~ "Avg. Max exceedance hours",
      Exposure == "PM_max_1hr" ~ "1hr max PM",
      Exposure == "PM_max_2hr" ~ "2hr max PM",
      Exposure == "PM_max_4hr" ~ "4hr max PM",
      Exposure == "PM_max_8hr" ~ "8hr max PM",
    ),
    Scale_name = case_when(
      Name == "q76" ~ "75%tile",
      Name == "q9828" ~ "98%tile",
      Name == "standard" ~ "10ug/m3"
    )) %>%
  rename(
    "std_err" = `Std..Error`
  ) 

## visualize ----------------------------------------------------------------

# Figure: AQI Health
# Supplemental figure S7 is additionally faceted by Air Basin

fig_aqi_health <- ggplot(aqi_results_lbl %>% filter(str_detect(aqi_exp, "Subdaily")), 
            aes(x = Hr_Scale, color = Exposure_fct, group = Exposure_fct)) + 
  geom_ribbon(
    data = map_dfr(0:24,
                   ~ aqi_results_air_basin_lbl %>% 
                     filter(!(str_detect(aqi_exp, "Subdaily")), 
                            Hr_Scale == 1) %>% 
                     select(-Hr_Scale)) %>% 
      bind_cols(Hr_Scale = rep(0:24, each = 30)), 
    aes(ymin = LCI, ymax = UCI, group = Exposure_fct),
    fill = "grey92",
    alpha = 0.5,
    linetype = 2,
    linewidth = 0,
    position = position_dodge(width = 0.5)) +
  geom_hline(data = aqi_results_air_basin_lbl %>% 
               filter(!(str_detect(aqi_exp, "Subdaily")), Hr_Scale == 1),
             aes(yintercept = IRR, group = Exposure_fct), linetype = 3, linewidth = 0.75, color = "grey40") + 
  geom_hline(yintercept = 1, linetype = 1, color = "grey66") +
  geom_line(aes(y = IRR),
            position = position_dodge2(width = 0.5),
            linewidth = 1) + 
  geom_ribbon(aes(ymin = LCI, ymax = UCI, fill = Exposure_fct),
              alpha = 0.1,
              linetype = 2,
              linewidth = 0.5,
              position = position_dodge(width = 0.5)) + 
  scale_color_manual(
    values = c(
      "green2", 
      "gold2",
      "orange", 
      "red2", 
      "purple", 
      "maroon"
    ), 
    aesthetics = c("fill", "color")
  ) + 
  scale_x_continuous(
    breaks = seq(0, 24, 6)
  ) +
  coord_cartesian(
    ylim = c(0.8, 4)
  ) +
  facet_wrap(~Exposure_fct, scales = "fixed", nrow = 1, labeller = label_wrap_gen(width = 15)) +
  # facet_grid(Exposure_fct~Air_Basin, 
  #            scales = "fixed",
  #            labeller = label_wrap_gen(width = 10)) +
  theme_clean + 
  theme(
    legend.position = "top",
    panel.grid.minor = element_blank(),
    panel.grid.major.x = element_blank(),
    panel.grid = element_line(linetype = 1),
    panel.spacing = unit(1, "lines"),
    
  ) +
  labs(
    x = "\nHours of exposure",
    y = "IRR (95% CI)\n",
    caption = "
    Solid colored lines indicate IRR for exposure to respective hour of AQI category\n Dashed colored lines indicate 95% CIs for IRRs\nDotted grey lines and shaded grey areas indicates IRR and 95% CIs for daily AQI category"
  ) + 
  guides(
    color = "none",
    fill = "none"
  )

# Figure: Untransformed PM health estimates
# Figures S6 and S9

ggplot(data = results_adj_lbl %>%
         filter(Outcome == "Resp: all", Scale_name %in% c("10ug/m3", "98%tile")), 
       aes(x = Exposure, group = Scale_name))  +
  geom_hline(yintercept = 1, linetype = 2, color = "grey66") +
  geom_errorbar(aes(ymin = LCI, ymax = UCI), width = 0, position = position_dodge(width = 0.5)) + 
  geom_point(aes(y = IRR, shape = Scale_name), size = 2, position = position_dodge(width = 0.5)) + 
  scale_x_discrete(
    labels = scales::label_wrap(10)
  ) + 
  theme_clean + 
  theme(legend.position = "top") +
  labs(
    y = "Incidence Rate Ratio (95% CI)<br>",
    x = "<br>Exposure",
    color = "",
    group = "",
    shape = ""
  )
