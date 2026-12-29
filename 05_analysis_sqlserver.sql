-- SQL Server; use the newly imported synthetic database.
-- Hospital throughput and waiting times
SELECT h.hospital_name, COUNT_BIG(*) AS referrals,
       SUM(CASE WHEN p.referral_status='Waiting' THEN 1 ELSE 0 END) AS currently_waiting,
       AVG(CAST(CASE WHEN p.appointment_status='Completed' THEN p.referral_to_appointment_days END AS decimal(12,2))) AS avg_wait_to_attended_days,
       AVG(CAST(p.wait_minutes AS decimal(12,2))) AS avg_in_clinic_wait_minutes
FROM vw_patient_pathway p JOIN hospital h ON h.hospital_id=p.hospital_id
GROUP BY h.hospital_name;
-- Latest point-in-time waiting list, NOT historical rows added together
SELECT d.department_name,w.priority,COUNT_BIG(*) AS waiting,
       AVG(CAST(w.days_waiting AS decimal(12,2))) AS avg_days,
       SUM(CASE WHEN w.days_waiting>126 THEN 1 ELSE 0 END) AS over_18_weeks
FROM vw_waiting_list w JOIN department d ON d.department_id=w.department_id
WHERE w.date_dim_id=(SELECT MAX(date_dim_id) FROM date_dim)
GROUP BY d.department_name,w.priority;
-- Bed occupancy: weighted utilization across ward-days
SELECT h.hospital_name,SUM(c.occupied_beds) occupied_bed_days,SUM(c.staffed_beds) staffed_bed_days,
       100.0*SUM(c.occupied_beds)/NULLIF(SUM(c.staffed_beds),0) AS occupancy_pct
FROM vw_capacity_daily c JOIN hospital h ON h.hospital_id=c.hospital_id GROUP BY h.hospital_name;
-- Doctor role, workload, task completion and outcome context: no league table
SELECT doc.doctor_code,r.role_name,sp.specialty_name,SUM(m.encounters) AS encounters,
       SUM(m.worked_hours) AS worked_hours,SUM(m.high_acuity_encounters) AS high_acuity,
       SUM(m.tasks_assigned) AS assigned_tasks,SUM(m.tasks_completed) AS completed_tasks,
       100.0*SUM(m.tasks_on_time)/NULLIF(SUM(m.tasks_assigned),0) AS on_time_pct_assigned,
       SUM(m.reviewed_treatments) AS reviewed_treatments,SUM(m.complications) AS complications,
       100.0*SUM(m.complications)/NULLIF(SUM(m.reviewed_treatments),0) AS crude_complication_pct,
       1.0*SUM(m.experience_score_sum)/NULLIF(SUM(m.feedback_count),0) AS mean_feedback
FROM vw_doctor_performance_monthly m JOIN doctor doc ON doc.doctor_id=m.doctor_id
JOIN clinical_role r ON r.clinical_role_id=doc.clinical_role_id JOIN specialty sp ON sp.specialty_id=doc.specialty_id
GROUP BY doc.doctor_code,r.role_name,sp.specialty_name;
-- Accountability matrix
SELECT d.doctor_code,dp.department_name,r.role_name,a.responsibility_name,a.accountability_type,a.expected_evidence,
       supervisor.doctor_code AS supervisor_code
FROM vw_doctor_accountability a JOIN doctor d ON d.doctor_id=a.doctor_id
JOIN department dp ON dp.department_id=a.department_id JOIN clinical_role r ON r.clinical_role_id=a.clinical_role_id
LEFT JOIN doctor_supervision s ON s.doctor_id=d.doctor_id LEFT JOIN doctor supervisor ON supervisor.doctor_id=s.supervisor_doctor_id
ORDER BY d.doctor_code,a.responsibility_name;
-- Treatment outcome coverage and crude outcome by procedure group
SELECT p.procedure_group, COUNT_BIG(*) AS treatment_attempts,
  SUM(CASE WHEN t.treatment_status='Completed' THEN 1 ELSE 0 END) completed,
  COUNT(t.outcome_status) reviewed,
  SUM(COALESCE(t.complication_flag,0)) complications
FROM vw_treatment_detail t JOIN procedure_type p ON p.procedure_type_id=t.procedure_type_id
GROUP BY p.procedure_group;
