# Lukhra Healthcare Analytics — semantic model v1
**Synthetic teaching project.** No NHS patient records, actual hospitals or clinician identities. SQL Server source is the target; SQLite is the tested local database.

## Import model
Use the 6 SQL views as fact tables, not all 38 operational tables as active relationships in one report. Turn off Power BI automatic relationship detection, set single-direction dimension-to-fact filters, and avoid bidirectional/ambiguous paths. All 38 operational tables are linked in SQL through enforced primary/foreign keys. Use direct keys from the flattened views for reporting.

| Dimension (unique key) | Facts and matching columns |
|---|---|
| hospital (hospital_id) | all 6 views except vw_doctor_accountability (add hospital_id via department if desired) |
| department (department_id) | all 6 views |
| patient (patient_id) | vw_patient_pathway, vw_treatment_detail, vw_waiting_list |
| doctor (doctor_id) | vw_patient_pathway, vw_doctor_performance_monthly, vw_treatment_detail, vw_doctor_accountability |
| clinical_role (clinical_role_id) | vw_doctor_performance_monthly, vw_doctor_accountability |
| specialty (specialty_id) | vw_doctor_performance_monthly |
| procedure_type (procedure_type_id) | vw_treatment_detail |
| responsibility (responsibility_id) | vw_doctor_accountability |
| Date (calendar_date) | vw_patient_pathway.referral_date (active; appointment_date inactive), vw_treatment_detail.treatment_date |
| Date (date_dim_id) | vw_capacity_daily.date_dim_id, vw_waiting_list.date_dim_id |
| Month (month_start) | vw_doctor_performance_monthly.report_month converted to first-of-month Date; department_budget_monthly.date_dim_id mapped to month_start |

Use a separate Month table (one row per month) for monthly reports. Do not also connect hospital → department → doctor dimensions in this flattened semantic layer; use direct fact links. Doctor/specialty/role attributes can be merged into Doctor in Power Query if needed, but avoid duplicate active paths. For detailed task drill-through import doctor_task as a fact with doctor_id, department_id and assignment date; join doctor_responsibility in Power Query to expose responsibility_id, or use doctor_responsibility_id as a separate dimension key. Control role-playing dates with inactive relationships or separate Date tables.

## Measures (DAX examples; use correct table names)
```dax
Referrals = COUNTROWS(vw_patient_pathway)
Unique Patients = DISTINCTCOUNT(vw_patient_pathway[patient_id])
Attended Appointments = CALCULATE(COUNTROWS(vw_patient_pathway), vw_patient_pathway[appointment_status] = "Completed")
Average Referral Wait Days = CALCULATE(AVERAGE(vw_patient_pathway[referral_to_appointment_days]), vw_patient_pathway[appointment_status] = "Completed")
Average Clinic Wait Minutes = AVERAGE(vw_patient_pathway[wait_minutes])
Bed Occupancy % = DIVIDE(SUM(vw_capacity_daily[occupied_beds]), SUM(vw_capacity_daily[staffed_beds]))
Treatment Completion % = DIVIDE(CALCULATE(COUNTROWS(vw_treatment_detail), vw_treatment_detail[treatment_status]="Completed"), COUNTROWS(vw_treatment_detail))
Latest Waiting Pathways = VAR LastSnapshot = CALCULATE(MAX(vw_waiting_list[date_dim_id]), REMOVEFILTERS(department), REMOVEFILTERS(hospital), REMOVEFILTERS(patient), REMOVEFILTERS(vw_waiting_list[priority])) RETURN CALCULATE(COUNTROWS(vw_waiting_list), vw_waiting_list[date_dim_id] = LastSnapshot)
Pathways Waiting >18 Weeks = VAR LastSnapshot = CALCULATE(MAX(vw_waiting_list[date_dim_id]), REMOVEFILTERS(department), REMOVEFILTERS(hospital), REMOVEFILTERS(patient), REMOVEFILTERS(vw_waiting_list[priority])) RETURN CALCULATE(COUNTROWS(vw_waiting_list), vw_waiting_list[date_dim_id] = LastSnapshot, vw_waiting_list[days_waiting] > 126)
Doctor Encounters = SUM(vw_doctor_performance_monthly[encounters])
Doctor Worked Hours = SUM(vw_doctor_performance_monthly[worked_hours])
Encounters per Worked Hour = DIVIDE([Doctor Encounters], [Doctor Worked Hours])
Doctor Task Completion % = DIVIDE(SUM(vw_doctor_performance_monthly[tasks_completed]), SUM(vw_doctor_performance_monthly[tasks_assigned]))
Doctor Tasks On Time % = DIVIDE(SUM(vw_doctor_performance_monthly[tasks_on_time]), SUM(vw_doctor_performance_monthly[tasks_assigned]))
Crude Complication % = DIVIDE(SUM(vw_doctor_performance_monthly[complications]), SUM(vw_doctor_performance_monthly[reviewed_treatments]))
Mean Patient Experience = DIVIDE(SUM(vw_doctor_performance_monthly[experience_score_sum]), SUM(vw_doctor_performance_monthly[feedback_count]))
High Acuity Share = DIVIDE(SUM(vw_doctor_performance_monthly[high_acuity_encounters]), [Doctor Encounters])
```
The waiting-list grain is referral/snapshot; pathways are not unique people. For unique waiting patients use DISTINCTCOUNT(patient_id) at the selected snapshot. Rate measures should use sums of numerator and denominator, not average percentages; use month/department/specialty grain and denominators. Do not interpret crude complication rates as physician quality, compare clinicians across specialties, or rank with tiny denominators.

## Dashboard pages
1. Executive overview — referral volume, attended appointments, current waiting pathways, bed occupancy, treatment completion.
2. Waiting times — referral-to-attended days vs minutes in clinic; monthly point-in-time waiting list, priority, >126 days as a teaching threshold (not official NHS RTT compliance).
3. Hospital/ward capacity — staffed, occupied and closed bed-days, utilization, equipment, daily staffing.
4. Treatment and diagnostic performance — procedures, completion, review coverage, crude complications, lab turnaround.
5. Doctor accountability — doctor → specialty → role → responsibilities → supervisor, assigned tasks, task completion, on-time share.
6. Doctor workload and case mix — attended encounters, worked hours, high-acuity share, follow-up, feedback and outcome coverage. Show case mix and volume context.
7. Department operations — headcount, budget vs actual, equipment availability, waits.
8. AI analytics — referral delay modelling demonstration and demand forecasts; see AI_Readiness.md. No clinical advice or deployment.

## Import verification
Compare table counts against table_counts.csv and the SQLite validation report. Test Power BI slices by month/hospital/doctor. Power BI Desktop and SQL Server scripts were not executed in this environment; no PBIX is claimed.
