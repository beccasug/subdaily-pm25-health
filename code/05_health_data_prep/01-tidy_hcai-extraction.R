### 01 - HCAI Data Extraction --------------------------------------------- ###
### ----------------------------------------------------------------------- ###

## Libraries ----
pacman::p_load(
  tidyverse,
  dtplyr,
  data.table,
)

## Data import ----
pathway <- "M:"

ed_paths <- str_c(pathway, "/", list.files(pathway)[str_detect(list.files(pathway), "ns_ED2")][-1])
pdd_paths <- str_c(pathway, "/", list.files(pathway)[str_detect(list.files(pathway), "ns_PDD2")][-1])

combined_ed <- rbindlist(lapply(ed_paths, fread), fill = TRUE)
combined_pdd <- rbindlist(lapply(pdd_paths, fread), fill = TRUE)

## Data wrangling ----

### ED ----
ed_with_icd_2018 <- combined_ed %>% 
  mutate(
    year = year(mdy(serv_dt))
  ) %>% 
  filter(year %in% c(2017, 2018)) %>% 
  mutate(
    #all heat related
    heat_related = ifelse(str_detect(dx_prin, "T67|X30\\.|X32\\.|E86\\."), 1, 0),
    #all-cause respiratory diseases
    all_resp = ifelse(str_detect(dx_prin, str_flatten(str_c("J", seq(00, 99, 1)), "|")), 1, 0),
    asthma = ifelse(str_detect(dx_prin, "J45"), 1, 0),
    copd = ifelse(str_detect(dx_prin, str_flatten(c("J41", "J42", "J43", "J44"), "|")), 1, 0),
    #respiratory tract infections
    rti = ifelse(str_detect(dx_prin, str_flatten(str_c("J", seq(00, 18, 1)), "|"))|str_detect(dx_prin, str_flatten(str_c("J", seq(20, 22, 1)), "|")), 1, 0),
    #pneumonia w/o flu
    pneu_wo_flu = ifelse(str_detect(dx_prin, str_flatten(str_c("J", seq(12, 18, 1)), "|")), 1, 0),
    #chronic respiratory diseases
    crd = ifelse(str_detect(dx_prin, str_flatten(str_c("J", seq(30, 40, 1)), "|"))|
                   str_detect(dx_prin, str_flatten(str_c("J", seq(46, 49, 1)), "|"))|
                   str_detect(dx_prin, str_flatten(str_c("J", seq(60, 70, 1)), "|"))|
                   str_detect(dx_prin, str_flatten(str_c("J", seq(80, 86, 1)), "|"))|
                   str_detect(dx_prin, str_flatten(str_c("J", seq(90, 99, 1)), "|")), 1, 0),
    # all-cause CVD
    all_cvd = ifelse(str_detect(dx_prin, str_flatten(str_c("I", seq(10, 79, 1)), "|")), 1, 0),
    # myocardial infarction
    mi = ifelse(str_detect(dx_prin, "I21|I22"), 1, 0),
    # mental health illness
    all_mh = ifelse(str_detect(dx_prin, str_c("F01|F02|F03|F04|F05|F06|F07|F08|F09|", str_flatten(str_c("F", seq(10, 99, 1)), "|"))), 1, 0),
    
    # age at time of service (in years)
    agyrserv = as.integer(agyrserv),
    
    # age at time of service (categories)
    agecatserv = case_when(
      agecatserv == "0" ~ NA,
      agecatserv == "1" ~ "<1",
      agecatserv == "2" ~ "1-4",
      agecatserv == "3" ~ "5-9",
      agecatserv == "4" ~ "10-14",
      agecatserv == "5" ~ "15-19",
      agecatserv == "6" ~ "20-24",
      agecatserv == "7" ~ "25-29",
      agecatserv == "8" ~ "30-34",
      agecatserv == "9" ~ "35-39",
      agecatserv == "10" ~ "40-44",
      agecatserv == "11" ~ "45-49",
      agecatserv == "12" ~ "50-54",
      agecatserv == "13" ~ "55-59",
      agecatserv == "14" ~ "60-64",
      agecatserv == "15" ~ "65-69",
      agecatserv == "16" ~ "70-74",
      agecatserv == "17" ~ "75-79",
      agecatserv == "18" ~ "80-84",
      agecatserv == "19" ~ "85+",
      TRUE ~ NA
    ),
    
    #sex
    sex = ifelse(sex %in% c("I", "U"), NA, sex),
    #ethnicity
    ethnicity = case_when(
      eth == "E1" ~ "Hispanic or Latino",
      eth == "E2" ~ "Not Hispanic/Latino",
      TRUE ~ NA
    ),
    
    #date of service
    date_of_service = mdy(serv_dt),
    
    # racial categories
    race_cat = case_when(
      race_grp == "0" ~ "Unknown/Invalid/Blank",
      race_grp == "1" ~ "White",
      race_grp == "2" ~ "Black/AfAm",
      race_grp == "3" ~ "Hisp/Lat",
      race_grp == "4" ~ "Asian/PI",
      race_grp == "5" ~ "AI/AN",
      race_grp == "6" ~ "Other"
    )
  ) %>% 
  select(-c(dx_prin:odx24), -c(diag_p:odiag24))


ed_with_icd_2022 <- combined_ed %>% 
  mutate(
    year = year(mdy(serv_dt)),
    month = month(mdy(serv_dt))
  ) %>% 
  filter(year %in% 2019:2022) %>% 
  mutate(
    #all heat related
    heat_related = ifelse(str_detect(diag_p, "T67|X30\\.|X32\\.|E86\\."), 1, 0),
    #all-cause respiratory diseases
    all_resp = ifelse(str_detect(diag_p, str_flatten(str_c("J", seq(00, 99, 1)), "|")), 1, 0),
    asthma = ifelse(str_detect(diag_p, "J45"), 1, 0),
    copd = ifelse(str_detect(diag_p, str_flatten(c("J41", "J42", "J43", "J44"), "|")), 1, 0),
    #respiratory tract infections
    rti = ifelse(str_detect(diag_p, str_flatten(str_c("J", seq(00, 18, 1)), "|"))|str_detect(diag_p, str_flatten(str_c("J", seq(20, 22, 1)), "|")), 1, 0),
    #pneumonia w/o flu
    pneu_wo_flu = ifelse(str_detect(diag_p, str_flatten(str_c("J", seq(12, 18, 1)), "|")), 1, 0),
    #chronic respiratory diseases
    crd = ifelse(str_detect(diag_p, str_flatten(str_c("J", seq(30, 40, 1)), "|"))|
                   str_detect(diag_p, str_flatten(str_c("J", seq(46, 49, 1)), "|"))|
                   str_detect(diag_p, str_flatten(str_c("J", seq(60, 70, 1)), "|"))|
                   str_detect(diag_p, str_flatten(str_c("J", seq(80, 86, 1)), "|"))|
                   str_detect(diag_p, str_flatten(str_c("J", seq(90, 99, 1)), "|")), 1, 0),
    # all-cause CVD
    all_cvd = ifelse(str_detect(diag_p, str_flatten(str_c("I", seq(10, 79, 1)), "|")), 1, 0),
    # myocardial infarction
    mi = ifelse(str_detect(diag_p, "I21|I22"), 1, 0),
    # mental health illness
    all_mh = ifelse(str_detect(diag_p, str_c("F01|F02|F03|F04|F05|F06|F07|F08|F09|", str_flatten(str_c("F", seq(10, 99, 1)), "|"))), 1, 0),
    
    # age at time of service (categories)
    agecatserv = case_when(
      agecatserv %in% c("", "-") ~ NA,
      agecatserv == "01" ~ "<1",
      agecatserv == "02" ~ "1-4",
      agecatserv == "03" ~ "5-9",
      agecatserv == "04" ~ "10-14",
      agecatserv == "05" ~ "15-19",
      agecatserv == "06" ~ "20-24",
      agecatserv == "07" ~ "25-29",
      agecatserv == "08" ~ "30-34",
      agecatserv == "09" ~ "35-39",
      agecatserv == "10" ~ "40-44",
      agecatserv == "11" ~ "45-49",
      agecatserv == "12" ~ "50-54",
      agecatserv == "13" ~ "55-59",
      agecatserv == "14" ~ "60-64",
      agecatserv == "15" ~ "65-69",
      agecatserv == "16" ~ "70-74",
      agecatserv == "17" ~ "75-79",
      agecatserv == "18" ~ "80-84",
      agecatserv == "19" ~ "85+",
      TRUE ~ NA
    ),
    
    #sex
    sex = ifelse(sex %in% c("", "-", "U"), NA, sex),
    
    #ethnicity
    ethnicity = case_when(
      ethncty == "E1" ~ "Hispanic or Latino",
      ethncty == "E2" ~ "Not Hispanic/Latino",
      TRUE ~ NA
    ),
    
    #date of service
    date_of_service = mdy(serv_dt),
    
    # racial categories
    race_cat = case_when(
      race_grp %in% c("-", "", "0") ~ "Unknown/Invalid/Blank",
      race_grp == "1" ~ "White",
      race_grp == "2" ~ "Black/AfAm",
      race_grp == "3" ~ "Hisp/Lat",
      race_grp == "4" ~ "Asian",
      race_grp == "5" ~ "AI/AN",
      race_grp == "6" ~ "NH/PI",
      race_grp == "7" ~ "Multiracial",
      race_grp == "8" ~ "Other"
    )
    
  ) %>% 
  select(-c(dx_prin:odx24), -c(diag_p:odiag24)) 

pdd_with_icd_2016 <- combined_pdd %>% 
  mutate(
    year = year(mdy(admtdate)),
    month = month(mdy(admtdate))
  ) %>% 
  filter(year %in% 2016) %>% 
  mutate(
    #all heat related
    heat_related = ifelse(str_detect(diag_p, "T67|X30\\.|X32\\.|E86\\."), 1, 0),
    #all-cause respiratory diseases
    all_resp = ifelse(str_detect(diag_p, str_flatten(str_c("J", seq(00, 99, 1)), "|")), 1, 0),
    asthma = ifelse(str_detect(diag_p, "J45"), 1, 0),
    copd = ifelse(str_detect(diag_p, str_flatten(c("J41", "J42", "J43", "J44"), "|")), 1, 0),
    #respiratory tract infections
    rti = ifelse(str_detect(diag_p, str_flatten(str_c("J", seq(00, 18, 1)), "|"))|str_detect(diag_p, str_flatten(str_c("J", seq(20, 22, 1)), "|")), 1, 0),
    #pneumonia w/o flu
    pneu_wo_flu = ifelse(str_detect(diag_p, str_flatten(str_c("J", seq(12, 18, 1)), "|")), 1, 0),
    #chronic respiratory diseases
    crd = ifelse(str_detect(diag_p, str_flatten(str_c("J", seq(30, 40, 1)), "|"))|
                   str_detect(diag_p, str_flatten(str_c("J", seq(46, 49, 1)), "|"))|
                   str_detect(diag_p, str_flatten(str_c("J", seq(60, 70, 1)), "|"))|
                   str_detect(diag_p, str_flatten(str_c("J", seq(80, 86, 1)), "|"))|
                   str_detect(diag_p, str_flatten(str_c("J", seq(90, 99, 1)), "|")), 1, 0),
    # all-cause CVD
    all_cvd = ifelse(str_detect(diag_p, str_flatten(str_c("I", seq(10, 79, 1)), "|")), 1, 0),
    # myocardial infarction
    mi = ifelse(str_detect(diag_p, "I21|I22"), 1, 0),
    # mental health illness
    all_mh = ifelse(str_detect(diag_p, str_c("F01|F02|F03|F04|F05|F06|F07|F08|F09|", str_flatten(str_c("F", seq(10, 99, 1)), "|"))), 1, 0),
    
    #sex
    sex = case_when(
      sex == "1" ~ "M",
      sex == "2" ~ "F",
      TRUE ~ NA
    ),
    
    #ethnicity
    ethnicity = case_when(
      ethncty == "1" ~ "Hispanic or Latino",
      ethncty == "2" ~ "Not Hispanic/Latino",
      TRUE ~ NA
    ),
    
    #date of service
    date_of_admission = mdy(admtdate),
    
    # racial categories
    race_cat = case_when(
      race_grp == "0" ~ "Unknown/Invalid/Blank",
      race_grp == "1" ~ "White",
      race_grp == "2" ~ "Black/AfAm",
      race_grp == "3" ~ "Hisp/Lat",
      race_grp == "4" ~ "Asian/PI",
      race_grp == "5" ~ "AI/AN",
      race_grp == "6" ~ "Other"
    )
    
  ) %>% 
  select(-c(diag_p:odiag24)) 

pdd_with_icd_2022 <- combined_pdd %>% 
  mutate(
    year = year(mdy(admtdate)),
    month = month(mdy(admtdate))
  ) %>% 
  filter(year %in% 2017:2022) %>% 
  mutate(
    #all heat related
    heat_related = ifelse(str_detect(diag_p, "T67|X30\\.|X32\\.|E86\\."), 1, 0),
    #all-cause respiratory diseases
    all_resp = ifelse(str_detect(diag_p, str_flatten(str_c("J", seq(00, 99, 1)), "|")), 1, 0),
    asthma = ifelse(str_detect(diag_p, "J45"), 1, 0),
    copd = ifelse(str_detect(diag_p, str_flatten(c("J41", "J42", "J43", "J44"), "|")), 1, 0),
    #respiratory tract infections
    rti = ifelse(str_detect(diag_p, str_flatten(str_c("J", seq(00, 18, 1)), "|"))|str_detect(diag_p, str_flatten(str_c("J", seq(20, 22, 1)), "|")), 1, 0),
    #pneumonia w/o flu
    pneu_wo_flu = ifelse(str_detect(diag_p, str_flatten(str_c("J", seq(12, 18, 1)), "|")), 1, 0),
    #chronic respiratory diseases
    crd = ifelse(str_detect(diag_p, str_flatten(str_c("J", seq(30, 40, 1)), "|"))|
                   str_detect(diag_p, str_flatten(str_c("J", seq(46, 49, 1)), "|"))|
                   str_detect(diag_p, str_flatten(str_c("J", seq(60, 70, 1)), "|"))|
                   str_detect(diag_p, str_flatten(str_c("J", seq(80, 86, 1)), "|"))|
                   str_detect(diag_p, str_flatten(str_c("J", seq(90, 99, 1)), "|")), 1, 0),
    # all-cause CVD
    all_cvd = ifelse(str_detect(diag_p, str_flatten(str_c("I", seq(10, 79, 1)), "|")), 1, 0),
    # myocardial infarction
    mi = ifelse(str_detect(diag_p, "I21|I22"), 1, 0),
    # mental health illness
    all_mh = ifelse(str_detect(diag_p, str_c("F01|F02|F03|F04|F05|F06|F07|F08|F09|", str_flatten(str_c("F", seq(10, 99, 1)), "|"))), 1, 0),
    
    #sex
    sex = ifelse(sex %in% c("", "-", "U"), NA, sex),
    
    #ethnicity
    ethnicity = case_when(
      ethncty == "1" ~ "Hispanic or Latino",
      ethncty == "2" ~ "Not Hispanic/Latino",
      TRUE ~ NA
    ),
    
    #date of service
    date_of_admission = mdy(admtdate),

    # racial categories
    race_cat = case_when(
      race_grp %in% c("-", "", "0") ~ "Unknown/Invalid/Blank",
      race_grp == "1" ~ "White",
      race_grp == "2" ~ "Black/AfAm",
      race_grp == "3" ~ "Hisp/Lat",
      race_grp == "4" ~ "Asian",
      race_grp == "5" ~ "AI/AN",
      race_grp == "6" ~ "NH/PI",
      race_grp == "7" ~ "Multiracial",
      race_grp == "8" ~ "Other"
    )
    
  ) %>% 
  select(-c(diag_p:odiag24)) 

### Concatenate files ----

ed_with_icd_complete <- bind_rows(
  ed_with_icd_2018,
  ed_with_icd_2022,
)

pdd_with_icd_complete <- bind_rows(
  pdd_with_icd_2016,
  pdd_with_icd_2022,
)

### Aggregation: all cases by ZIP-day ----

ed_with_icd_complete <- readRDS("/Volumes/nthakur_grp_HCAI_shared/Andrew/data/interim/ed_icd_complete.rds")
pdd_with_icd_complete <- readRDS("/Volumes/nthakur_grp_HCAI_shared/Andrew/data/interim/pdd_icd_complete.rds")

ed_with_icd_zcta_day <- ed_with_icd_complete %>% 
  group_by(patzip, date = date_of_service) %>% 
  summarise(
    n_edvs = n(),  
    heat_related = sum(heat_related),
    all_resp = sum(all_resp),
    asthma = sum(asthma),
    copd = sum(copd),
    rti = sum(rti),
    pneu_wo_flu = sum(pneu_wo_flu),
    crd = sum(crd),
    all_cvd = sum(all_cvd),
    mi = sum(mi),
    all_mh = sum(all_mh)
  )

pdd_with_icd_zcta_day <- pdd_with_icd_complete %>% 
  group_by(patzip, date = date_of_admission) %>% 
  summarise(
    n_edvs = n(),  
    heat_related = sum(heat_related),
    all_resp = sum(all_resp),
    asthma = sum(asthma),
    copd = sum(copd),
    rti = sum(rti),
    pneu_wo_flu = sum(pneu_wo_flu),
    crd = sum(crd),
    all_cvd = sum(all_cvd),
    mi = sum(mi),
    all_mh = sum(all_mh)
  )


## Save files ----

write_rds(pdd_with_icd_zcta_day, file = str_c(pathway, "pdd_with_icd_zcta_day.rds"))
write_rds(ed_with_icd_zcta_day, file = str_c(pathway, "ed_with_icd_zcta_day.rds"))




