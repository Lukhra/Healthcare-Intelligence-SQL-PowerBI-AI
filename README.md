# Lukhra Healthcare Intelligence
### SQL · Power BI-ready analytics · AI baseline

A reproducible synthetic UK-style healthcare analytics platform, built as a data engineering and BI portfolio project by **Krishan Kumar Lukhra**.

[Portfolio — Lukhra Data Academy](https://lukhra-data-academy.netlify.app/) · [YouTube](https://www.youtube.com/@KrishanLukhra)

> Educational simulation. All patient, clinician, hospital, operational and outcome data are fictional. This is not an NHS system, clinical tool, or deployed Power BI report.

## Project at a glance

| Metric | Verified result |
|---|---:|
| Relational tables | 38 |
| Source records | 781,334 |
| Enforced foreign keys | 56 |
| Synthetic patient profiles | 15,000 |
| Synthetic doctors | 400 |
| Hospitals / departments | 5 / 50 |
| SQL reporting views | 6 |
| SQLite integrity & consistency checks | 17/17 passed |

### Why this project?
Healthcare reporting requires consistent patient pathways, accountable clinical roles, reliable operational data and caution around outcome interpretation. The project models the journey from referral to encounter and treatment, adds bed and equipment capacity, and connects each doctor's department, assignments, responsibilities, tasks, shift records and supervision.

## Project showcase

![Project overview](Healthcare_Showcase_Cover.png)

[Watch the 36-second showcase video](Lukhra_Healthcare_Intelligence_Showcase.mp4)

## Ready-to-download datasets

- [All 38 original CSV tables](Healthcare_Source_CSVs.zip)
- [Ready-to-query SQLite database](Healthcare_SQLite_Database.zip)
- [Six reporting view exports and AI training/holdout CSV](Healthcare_View_Exports.zip)

These archives contain generated synthetic data. Extract them into the repository directory if you prefer to use the saved outputs instead of regenerating them.

## Architecture

```mermaid
flowchart LR
    A[Deterministic Python data generator] --> B[38 relational CSV files]
    A --> C[SQLite database]
    B --> D[SQL Server loader]
    C --> E[6 reporting views]
    D --> E
    E --> F[Power BI semantic model design]
    E --> G[AI delay baseline]
```

- **Relational model:** every table has a primary key; 56 declared foreign keys; indexed links and tested constraints.
- **Reporting layer:** separate pathway, capacity, treatment, current/waiting history, accountability and doctor-month views.
- **Doctor accountability:** role responsibilities, individual task assignment, supervision, workload, case mix, feedback and review coverage.
- **AI experiment:** chronological training/holdout split using a transparent median prediction baseline. No clinical deployment.

[Full 38-table ERD](ERD_All_38_Tables.svg) · [Doctor accountability ERD](ERD_Doctor_Accountability.svg) · [Data dictionary](data_dictionary.csv)

## Reproduce the data (no paid tools required)

Python 3 standard library is sufficient. From the repository folder:

```powershell
python generate.py
python ai_wait_baseline.py
```

The generator recreates the full SQLite file plus all 38 source CSVs deterministically using seed 8026, and runs integrity checks. Generated output is ignored by Git so users can reproduce it locally without bloating commit history. See [table counts](table_counts.csv), [relationship keys](relationships.csv) and [validation report](validation_report.json).

## Query the data
Use [SQLite example queries](05_analysis_sqlite.sql). To import to SQL Server on Windows, first run the generator, ensure SQL Server is running, and use the supplied PowerShell 5.1 loader:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\02_Load_SQLServer.ps1 -Server ".\SQLEXPRESS" -Database "LukhraHealthcareSynthetic"
```

Review the script first. The execution-policy setting applies only to that process. This creates a new database and refuses to overwrite an existing one. See [SQL Server schema](01_schema_sqlserver.sql), [SQL Server views](03_views_sqlserver.sql), and [SQL Server example queries](05_analysis_sqlserver.sql). SQL Server execution has not yet been tested in a live SQL Server instance.

## Power BI report design

[Power BI semantic model & DAX measures](PowerBI_Model.md) describes the planned report: executive overview, waiting times, capacity, treatment performance, doctor accountability, workload/case mix, departmental operations, and AI analytics.

**Status:** native Power BI Desktop .pbix and SQL Server integration are next-stage deliverables, not included as validated executions. The demonstration video presents actual synthetic SQL-derived analytics and the model, not a Power BI Desktop screen recording.

## AI baseline results

| Held-out synthetic referral wait MAE | Days |
|---|---:|
| Global median baseline | 35.21 |
| Department × priority median | 26.73 |

13,150 training encounters with outcomes before 2026-01-01; 7,755 holdout referrals from January–June 2026. Evaluation covers attended pathways only and has selection/censoring limitations. The result illustrates methodology, not validated real-world prediction performance.

[AI readiness and limitations](AI_Readiness.md) · [Metrics](ai_baseline_metrics.json)

## Validation

17 checks completed without violations: foreign keys, bed overlap, occupancy reconciliation, appointment timing, doctor/department and responsibility consistency, reporting view totals, timestamp rules and SQLite integrity. [Validation SQL](04_validation_sqlite.sql)

For real deployment, requirements would include validated source data, governance, clinical and information-security review, stronger modelling, monitoring, and prospective validation. Synthetic clinician metrics must not be used as rankings or claims of competence.

## Author

**Krishan Kumar Lukhra** — Data Analytics, BI, SQL, Python and applied AI  
[More projects and portfolio](https://lukhra-data-academy.netlify.app/)
