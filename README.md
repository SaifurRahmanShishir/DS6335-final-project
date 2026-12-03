# DS 6335 Final Project: Understanding Missed Clinic Appointments

Individual consulting project for DS 6335. The analysis uses SQL (DuckDB, run from R with DBI) to study missed clinic appointments in a **synthetic** patient, clinic and appointment database. All records are simulated; no real patient information is used.

## Repository contents

| File | Purpose |
|------|---------|
| `Final_project_generate_data.R` | Supplied script that creates `DS6335_clinic_project.duckdb` (450 patients, 6 clinics, 2,400 appointments; seed 6335). |
| `analysis.R` | Runs Part B (eight SQL tasks a–h, join cardinality checks, supplementary queries S1–S3) and Part C (`action_log` editing commands). |
| `report.pdf` | Final report (sections A–E, SQL output appendix, AI use log). |
| `.gitignore` | Excludes the generated `*.duckdb` database, R temporary files and secrets. |

The database file is **not** committed. Regenerate it with the commands below.

## Requirements

- R (4.x) and the packages `DBI` and `duckdb`.

## Exact commands to reproduce the results

Open R or RStudio **in this repository folder** (for example, open the folder as an RStudio project, or use `setwd()`), start a fresh session, and run:

```r
install.packages(c("DBI", "duckdb"))      # once, if not already installed

source("Final_project_generate_data.R")   # creates DS6335_clinic_project.duckdb
source("analysis.R")                      # runs all queries and the action_log edits
```

Or, from a terminal in this folder:

```bash
Rscript Final_project_generate_data.R
Rscript analysis.R
```

`analysis.R` prints a label before every result and ends with `analysis.R finished successfully.` It never modifies the three source tables: `action_log` is created, edited and dropped within the script, so the script can be run repeatedly on the same database.

**Troubleshooting:** DuckDB locks the database file while a connection is open. If you see a lock error, close other R sessions or RStudio connections to `DS6335_clinic_project.duckdb` and run again.

## Analysis population

Unless a task says otherwise, rates use only appointments with status `Completed` or `Missed` (`missed = 1` for Missed, `0` for Completed). Cancelled appointments are excluded from both numerator and denominator.

## Git workflow

- `main`: data-generation script, README and `.gitignore`.
- `analysis-dev` (working branch): `analysis.R` (Parts B and C) and the report.
- `analysis-dev` was merged into `main` with a merge commit (`git merge --no-ff`).
