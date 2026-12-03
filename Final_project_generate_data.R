# DS 6335 Final Project: synthetic patient, clinic, and appointment database.
# All records are simulated; no real patient information is used.
# Run this file in RStudio from your project folder.

rm(list=ls())
library(DBI)
library(duckdb)
set.seed(6335)

patients <- data.frame(
  patient_id = 1:450,
  age = sample(18:85, 450, replace = TRUE),
  insurance = sample(c("Private", "Medicaid", "Medicare", "Uninsured"), 450,
                     replace = TRUE, prob = c(.39,.28,.20,.13)),
  distance_km = round(pmax(.5, rgamma(450, shape=2.2, scale=4.2)),1),
  preferred_language = sample(c("English","Spanish"),450,replace=TRUE,
                              prob=c(.64,.36)),
  stringsAsFactors = FALSE
)
patients$insurance[sample(450,18)] <- NA_character_
patients$distance_km[sample(450,32)] <- NA_real_

clinics <- data.frame(
  clinic_id = 1:6,
  clinic_name = c("Mesa","Valley","Sunset","Central","Eastside","Horizon"),
  neighborhood = c("West","South","North","Central","East","Far East"),
  stringsAsFactors = FALSE
)

n <- 2400
pat_id <- sample(1:420,n,replace=TRUE)
clinic_id <- sample(1:5,n,replace=TRUE,prob=c(.22,.17,.20,.25,.16))
lead_days <- sample(0:45,n,replace=TRUE)
visit_type <- sample(c("Primary care","Specialty","Follow-up"),n,replace=TRUE,
                     prob=c(.50,.24,.26))
reminder_sent <- rbinom(n,1,plogis(1.1-.012*lead_days+.12*(clinic_id==4)))
date <- as.Date('2026-01-01') + sample(0:242,n,replace=TRUE)
p_age <- patients$age[pat_id]
p_dist <- patients$distance_km[pat_id]
p_dist[is.na(p_dist)] <- 10
eta <- -1.65 + .026 * lead_days - .43 * reminder_sent + .014 * (p_dist-10) -
       .008 * (p_age-50) + .18 * (clinic_id==5)
p_miss <- plogis(eta)
status <- ifelse(runif(n)<.09,'Cancelled',
                 ifelse(runif(n)<p_miss,'Missed','Completed'))
appointments <- data.frame(
  appointment_id=100001:(100000+n), patient_id=pat_id, clinic_id=clinic_id,
  appointment_date=as.character(date), lead_days=lead_days,
  reminder_sent=reminder_sent,visit_type=visit_type,status=status,
  stringsAsFactors=FALSE
)

# Patients 421:450 have no appointment records. Clinic 6 has no appointments.
file <- 'DS6335_clinic_project.duckdb'
if (file.exists(file)) file.remove(file)
con <- dbConnect(duckdb(), dbdir=file)
dbWriteTable(con,'patients',patients,overwrite=TRUE)
dbWriteTable(con,'clinics',clinics,overwrite=TRUE)
dbWriteTable(con,'appointments',appointments,overwrite=TRUE)
stopifnot(dbGetQuery(con,'SELECT COUNT(*) AS n FROM patients')$n==450,
          dbGetQuery(con,'SELECT COUNT(*) AS n FROM clinics')$n==6,
          dbGetQuery(con,'SELECT COUNT(*) AS n FROM appointments')$n==2400)
dbDisconnect(con,shutdown=TRUE)
cat('Created',file,'with 450 patients, 6 clinics, and 2400 appointments.\n')



