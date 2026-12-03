# =============================================================================
# DS 6335 Final Project - analysis.R
# Understanding missed clinic appointments: SQL in R with DuckDB
#
# Part B: eight reproducible SQL queries (a-h) run with DBI::dbGetQuery()
# Part C: SQL editing commands on a separate table (action_log)
#
# How to run (from the project folder, in a fresh R session):
#   source("Final_project_generate_data.R")   # creates DS6335_clinic_project.duckdb
#   source("analysis.R")
#
# Analysis population (unless a task says otherwise): appointments with
# status 'Completed' or 'Missed'. missed = 1 for 'Missed', 0 for 'Completed'.
# 'Cancelled' is excluded from the denominator of every missed rate.
# The supplied source tables (patients, clinics, appointments) are never modified.
# =============================================================================

library(DBI)
library(duckdb)
options(width = 120)

db_file <- "DS6335_clinic_project.duckdb"



# Fresh connection to the supplied database
con = dbConnect(duckdb(), dbdir = db_file)
# Small helper: print a label, then the result table without row numbers
show_result <- function(label, df) {
  cat("\n", strrep("=", 78), "\n", label, "\n", strrep("=", 78), "\n", sep = "")
  print(df, row.names = FALSE)
  invisible(df)
}




# Reusable SQL fragment: 1 if Missed, 0 if Completed
missed_flag <- "CASE WHEN a.status = 'Missed' THEN 1 ELSE 0 END"

# =============================================================================
# PART B - SQL in R: reproducible queries
# =============================================================================

# ---- B.a  Table names, then row count of each table -------------------------
tables_b_a = dbGetQuery(con, "Show Tables")
show_result("B.a (1) Table names in the database", dbGetQuery(con, "Show Tables"))

counts_b_a = dbGetQuery(con,"
           select 'appointments' as Table_name, count(*) as n_rows from appointments 
           Union all
           select 'clinics', count(*) from clinics
           Union all
           select 'patients', count(*) from patients")
show_result("B.a (2) Row count in each table", counts_b_a)




# ---- B.b  Appointments by status, sorted by count descending ----------------
status_b_b = dbGetQuery(con, "
           select status, count(*) as n_appointments from appointments 
           group by status
           order by n_appointments DESC")

show_result("B.b Appointments by status", status_b_b)











# ---- B.c  Missed rate by clinic (Completed/Missed only) ---------------------
# Numerator and denominator both come from the same Completed/Missed rows.
# NULLIF guards against a zero denominator: it returns NULL, never a made-up rate.

clinic_b_c = dbGetQuery(con, "
           Select c.clinic_name, count(a.appointment_id) as n_eligible,
           Sum(case when a.status = 'Missed' Then 1 else 0 end) as n_missed,
           Round(Sum(case when a.status = 'Missed' Then 1 else 0 end) / count(*), 3)
           as missed_rate
           from appointments as a 
           
           inner join patients as p on a.patient_id == p.patient_id 
           inner join clinics as c on c.clinic_id == a.clinic_id
           
           where a.status in ('Completed', 'Missed')
           group by c.clinic_name
           
           order by missed_rate Desc")
show_result("B.c Missed rate by clinic (INNER JOIN, Completed/Missed population)", clinic_b_c)

cat("Total eligible appointments across clinics:", sum(clinic_b_c$n_eligible),
    "| total missed:", sum(clinic_b_c$n_missed), "\n")




# ---- B.d  Patients with zero appointment records (LEFT JOIN) ----------------
# 'Zero appointment records' means no row of any status in appointments.
no_appt_count_b_d = dbGetQuery(con, "
           select count(*) as n_patients_zero_appointments from patients as p
           left join appointments as a on p.patient_id == a.patient_id
           where a.patient_id is NULL
           ")
show_result("B.d (1) Number of patients with zero appointment records", no_appt_count_b_d)


no_appt_ids_b_d = dbGetQuery(con, "
           select p.patient_id from patients as p
           left join appointments as a on p.patient_id == a.patient_id
           where a.patient_id is NULL 
           order by p.patient_id
           ")
cat("\nB.d (2) patient_id values with zero appointment records:\n")
cat(strwrap(paste(no_appt_ids_b_d$patient_id, collapse = ", "), width = 78), sep = "\n")


# An INNER JOIN keeps only patient_ids found in BOTH tables, so these patients
# (who have no matching appointment row) would be dropped and could not be counted.



# ---- B.e  Clinics with no appointments (ANTI JOIN) --------------------------
anti_b_e = dbGetQuery(con, "
           select c.clinic_id, c.clinic_name, c.neighborhood from clinics as c
           anti join appointments as a on c.clinic_id == a.clinic_id")

show_result("B.e (1) Clinics with no appointments (ANTI JOIN)", anti_b_e)


# Same result by swapping inputs: appointments RIGHT JOIN clinics keeps every
# clinic; clinics with no match have NULL in every appointments column.
right_b_e = dbGetQuery(con, "
          Select c.clinic_id, c.clinic_name, c.neighborhood
          from appointments a
          RIGHT JOIN clinics c on a.clinic_id = c.clinic_id
          where a.appointment_id IS NULL
        ")
show_result("B.e (2) Same result via RIGHT JOIN + IS NULL", right_b_e)
cat("ANTI JOIN and RIGHT JOIN + IS NULL results identical:",
    isTRUE(all.equal(anti_b_e, right_b_e, check.attributes = FALSE)), "\n")




# ---- B.f  Visit types with >= 100 eligible appointments (GROUP BY + HAVING) -
visit_b_f = dbGetQuery(con, "
           Select a.visit_type, count(*) as n_eligible, 
           sum(case when a.status = 'Missed' then 1 else 0 end) as n_completed_miss,
           Round(n_completed_miss/ n_eligible, 3) as missed_rate
           from appointments as a
           where a.status in ('Missed', 'Completed')
           group by a.visit_type
           having count(*) >= 100
           order by missed_rate desc")

show_result("B.f Visit types with at least 100 Completed/Missed appointments", visit_b_f)






# ---- B.g  FULL OUTER JOIN between clinics and appointments ------------------
full_count_b_g = dbGetQuery(con, "
           select count(*) as n_clinics_without_appts from clinics as c
           full outer join appointments as a on c.clinic_id == a.clinic_id
           where a.appointment_id is NULL")
show_result("B.g (1) FULL OUTER JOIN total row count (2400 matched + unmatched rows)",
     full_count_b_g)

full_unmatched_b_g = dbGetQuery(con, "
  SELECT c.clinic_id, c.clinic_name, a.appointment_id
  FROM clinics c
  FULL OUTER JOIN appointments a ON c.clinic_id = a.clinic_id
  WHERE a.appointment_id IS NULL
  ORDER BY c.clinic_id
")
show_result("B.g (2) Unmatched clinic rows (appointment_id IS NULL)", full_unmatched_b_g)



# ---- B.h  CROSS JOIN: every clinic x every distinct visit type --------------
cross_b_h = dbGetQuery(con, "
      SELECT c.clinic_id, c.clinic_name, v.visit_type
      FROM clinics c
      CROSS JOIN (SELECT DISTINCT visit_type FROM appointments) v
      ORDER BY c.clinic_id, v.visit_type
")
show_result("B.h CROSS JOIN of clinics and visit types", cross_b_h)
cat("Expected rows = 6 clinics x 3 visit types = 18 | returned:", nrow(cross_b_h), "\n")
stopifnot(nrow(cross_b_h) == 18)





# =============================================================================
# PART C - SQL editing commands on a separate table (source tables untouched)
# =============================================================================

# Helper to print the current contents of action_log
show_log <- function(label) {
  show_result(label, dbGetQuery(con, "SELECT * FROM action_log ORDER BY log_id"))
}

# Safety step so the script can be re-run even if a previous run stopped midway
invisible(dbExecute(con, "DROP TABLE IF EXISTS action_log"))


# CREATE TABLE IF NOT EXISTS with the two required defaults
invisible(dbExecute(con, "
  CREATE TABLE IF NOT EXISTS action_log (
    log_id   INTEGER,
    note     VARCHAR DEFAULT 'Pending',
    priority INTEGER DEFAULT 1
  )
"))

# INSERT INTO: two explicit rows, then one row that uses BOTH defaults
n = dbExecute(con, "
  INSERT INTO action_log (log_id, note, priority) VALUES
    (1, 'Ask director how missed vs cancelled is recorded', 3),
    (2, 'Review reminder process at Sunset clinic', 2)
")
n = n + dbExecute(con, "INSERT INTO action_log (log_id) VALUES (3)")  # both defaults
cat("\nRows inserted:", n, "\n")
show_log("C (1) action_log after INSERT (log_id 3 uses note and priority defaults)")


# UPDATE ... SET ... WHERE
n <- dbExecute(con, "
  UPDATE action_log
  SET note = 'Check missing distance_km values', priority = 2
  WHERE log_id = 3
")
cat("\nRows updated:", n, "\n")
show_log("C (2) action_log after UPDATE ... SET ... WHERE log_id = 3")


# DELETE FROM ... WHERE
n <- dbExecute(con, "DELETE FROM action_log WHERE log_id = 2")
cat("\nRows deleted:", n, "\n")
show_log("C (3) action_log after DELETE FROM ... WHERE log_id = 2")


# ALTER TABLE ADD COLUMN (then fill it for one row so the change is visible)
invisible(dbExecute(con, "ALTER TABLE action_log ADD COLUMN owner VARCHAR"))
invisible(dbExecute(con, "UPDATE action_log SET owner = 'Analyst' WHERE log_id = 1"))
show_log("C (4) action_log after ALTER TABLE ADD COLUMN owner")


# ALTER TABLE RENAME COLUMN
invisible(dbExecute(con, "ALTER TABLE action_log RENAME COLUMN note TO action_note"))
show_log("C (5) action_log after ALTER TABLE RENAME COLUMN note TO action_note")

# ALTER TABLE DROP COLUMN
invisible(dbExecute(con, "ALTER TABLE action_log DROP COLUMN owner"))
show_log("C (6) action_log after ALTER TABLE DROP COLUMN owner")

# DROP TABLE IF EXISTS, then confirm it is gone and the source tables are unchanged
invisible(dbExecute(con, "DROP TABLE IF EXISTS action_log"))
tables_after <- dbGetQuery(con, "SHOW TABLES")
show_result("C (7) Tables after DROP TABLE IF EXISTS action_log", tables_after)
final_counts <- dbGetQuery(con, "
  SELECT (SELECT COUNT(*) FROM patients)     AS patients,
         (SELECT COUNT(*) FROM clinics)      AS clinics,
         (SELECT COUNT(*) FROM appointments) AS appointments
")
show_result("C (8) Source tables unchanged after Part C", final_counts)
stopifnot(!("action_log" %in% tables_after$name),
          final_counts$patients == 450, final_counts$clinics == 6,
          final_counts$appointments == 2400)






# ---- Supplementary S1 (not a required task): lead-time band x reminder ------
# Used in the report and slides to show why the reminder comparison is confounded
# by lead time. Same Completed/Missed population and missed-rate definition.
lead_s1 <- dbGetQuery(con, paste0("
  SELECT CASE WHEN a.lead_days <= 7  THEN '00-07 days'
              WHEN a.lead_days <= 14 THEN '08-14 days'
              WHEN a.lead_days <= 30 THEN '15-30 days'
              ELSE '31-45 days' END AS lead_band,
         a.reminder_sent,
         COUNT(*) AS n_eligible,
         SUM(", missed_flag, ") AS n_missed,
         ROUND(SUM(", missed_flag, ") * 1.0 / NULLIF(COUNT(*), 0), 3) AS missed_rate
  FROM appointments a
  WHERE a.status IN ('Completed', 'Missed')
  GROUP BY lead_band, a.reminder_sent
  ORDER BY lead_band, a.reminder_sent
"))
show_result("S1 (supplementary) Missed rate by lead-time band and reminder status", lead_s1)

# ---- Supplementary S2: how much data is missing (used in Part D) ------------
missing_s2 <- dbGetQuery(con, "
  SELECT 'patients' AS level, COUNT(*) AS n_rows,
         SUM(CASE WHEN insurance   IS NULL THEN 1 ELSE 0 END) AS missing_insurance,
         SUM(CASE WHEN distance_km IS NULL THEN 1 ELSE 0 END) AS missing_distance
  FROM patients
  UNION ALL
  SELECT 'eligible appointments', COUNT(*),
         SUM(CASE WHEN p.insurance   IS NULL THEN 1 ELSE 0 END),
         SUM(CASE WHEN p.distance_km IS NULL THEN 1 ELSE 0 END)
  FROM appointments a
  INNER JOIN patients p ON a.patient_id = p.patient_id
  WHERE a.status IN ('Completed', 'Missed')
")
show_result("S2 (supplementary) Missing insurance and distance values", missing_s2)

# ---- Supplementary S3: repeated appointments per patient (used in Parts A, D)
repeat_s3 <- dbGetQuery(con, "
  SELECT COUNT(*) AS n_patients,
         MIN(n_appts) AS min_appts,
         MEDIAN(n_appts) AS median_appts,
         ROUND(AVG(n_appts), 2) AS mean_appts,
         MAX(n_appts) AS max_appts
  FROM (SELECT patient_id, COUNT(*) AS n_appts
        FROM appointments
        WHERE status IN ('Completed', 'Missed')
        GROUP BY patient_id) AS per_patient
")
show_result("S3 (supplementary) Completed/Missed appointments per patient", repeat_s3)







dbDisconnect(con, shutdown = TRUE)
cat("\nanalysis.R finished successfully.\n")
