CREATE VIEW vw_patient_pathway AS
SELECT r.referral_id,r.patient_id,r.department_id,d.hospital_id,r.referral_date,r.priority,r.referral_status,
       a.appointment_id,a.appointment_date,a.doctor_id,a.appointment_status,e.encounter_id,e.wait_minutes,e.acuity,
       CASE WHEN a.appointment_date IS NOT NULL THEN DATEDIFF(day,r.referral_date,a.appointment_date) END AS referral_to_appointment_days
FROM referral r JOIN department d ON d.department_id=r.department_id
LEFT JOIN appointment a ON a.referral_id=r.referral_id LEFT JOIN encounter e ON e.appointment_id=a.appointment_id;
GO
CREATE VIEW vw_doctor_performance_monthly AS
WITH month_keys AS (SELECT doctor_id,CONVERT(char(7),shift_date,126) AS report_month FROM staff_shift GROUP BY doctor_id,CONVERT(char(7),shift_date,126)
UNION SELECT doctor_id,CONVERT(char(7),arrival_time,126) FROM encounter GROUP BY doctor_id,CONVERT(char(7),arrival_time,126)
UNION SELECT doctor_id,CONVERT(char(7),treatment_date,126) FROM treatment GROUP BY doctor_id,CONVERT(char(7),treatment_date,126)
UNION SELECT doctor_id,CONVERT(char(7),assigned_date,126) FROM doctor_task GROUP BY doctor_id,CONVERT(char(7),assigned_date,126)),
s AS (SELECT doctor_id,CONVERT(char(7),shift_date,126) m,SUM(scheduled_hours) scheduled_hours,SUM(worked_hours) worked_hours FROM staff_shift GROUP BY doctor_id,CONVERT(char(7),shift_date,126)),
e AS (SELECT doctor_id,CONVERT(char(7),arrival_time,126) m,COUNT(*) encounters,SUM(wait_minutes) total_wait_minutes,SUM(acuity) acuity_sum,SUM(CASE WHEN acuity>=4 THEN 1 ELSE 0 END) high_acuity_encounters FROM encounter GROUP BY doctor_id,CONVERT(char(7),arrival_time,126)),
t AS (SELECT t.doctor_id,CONVERT(char(7),t.treatment_date,126) m,COUNT(*) treatment_attempts,SUM(CASE WHEN t.treatment_status='Completed' THEN 1 ELSE 0 END) completed_treatments,COUNT(o.treatment_outcome_id) reviewed_treatments,COALESCE(SUM(o.complication_flag),0) complications,SUM(t.estimated_cost_gbp) treatment_cost FROM treatment t LEFT JOIN treatment_outcome o ON o.treatment_id=t.treatment_id GROUP BY t.doctor_id,CONVERT(char(7),t.treatment_date,126)),
q AS (SELECT doctor_id,CONVERT(char(7),assigned_date,126) m,COUNT(*) tasks_assigned,SUM(CASE WHEN task_status='Completed' THEN 1 ELSE 0 END) tasks_completed,SUM(CASE WHEN completed_date<=due_date THEN 1 ELSE 0 END) tasks_on_time FROM doctor_task GROUP BY doctor_id,CONVERT(char(7),assigned_date,126)),
f AS (SELECT e.doctor_id,CONVERT(char(7),e.arrival_time,126) m,COUNT(*) feedback_count,SUM(p.experience_score) experience_score_sum FROM patient_feedback p JOIN encounter e ON e.encounter_id=p.encounter_id GROUP BY e.doctor_id,CONVERT(char(7),e.arrival_time,126))
SELECT k.doctor_id,k.report_month,d.department_id,d.specialty_id,d.clinical_role_id,dp.hospital_id,
COALESCE(s.scheduled_hours,0) scheduled_hours,COALESCE(s.worked_hours,0) worked_hours,
COALESCE(e.encounters,0) encounters,COALESCE(e.total_wait_minutes,0) total_wait_minutes,COALESCE(e.acuity_sum,0) acuity_sum,COALESCE(e.high_acuity_encounters,0) high_acuity_encounters,
COALESCE(t.treatment_attempts,0) treatment_attempts,COALESCE(t.completed_treatments,0) completed_treatments,COALESCE(t.reviewed_treatments,0) reviewed_treatments,COALESCE(t.complications,0) complications,COALESCE(t.treatment_cost,0) treatment_cost,
COALESCE(q.tasks_assigned,0) tasks_assigned,COALESCE(q.tasks_completed,0) tasks_completed,COALESCE(q.tasks_on_time,0) tasks_on_time,
COALESCE(f.feedback_count,0) feedback_count,COALESCE(f.experience_score_sum,0) experience_score_sum
FROM month_keys k JOIN doctor d ON d.doctor_id=k.doctor_id JOIN department dp ON dp.department_id=d.department_id
LEFT JOIN s ON s.doctor_id=k.doctor_id AND s.m=k.report_month
LEFT JOIN e ON e.doctor_id=k.doctor_id AND e.m=k.report_month
LEFT JOIN t ON t.doctor_id=k.doctor_id AND t.m=k.report_month
LEFT JOIN q ON q.doctor_id=k.doctor_id AND q.m=k.report_month
LEFT JOIN f ON f.doctor_id=k.doctor_id AND f.m=k.report_month;
GO
CREATE VIEW vw_capacity_daily AS
SELECT c.date_dim_id,c.ward_id,w.department_id,d.hospital_id,c.staffed_beds,c.occupied_beds,c.closed_beds
FROM bed_capacity_daily c JOIN ward w ON w.ward_id=c.ward_id JOIN department d ON d.department_id=w.department_id;
GO
CREATE VIEW vw_treatment_detail AS
SELECT t.*,e.acuity,a.referral_id,r.patient_id,r.department_id,d.hospital_id,o.outcome_status,o.review_date,o.complication_flag,o.follow_up_required
FROM treatment t JOIN encounter e ON e.encounter_id=t.encounter_id JOIN appointment a ON a.appointment_id=e.appointment_id JOIN referral r ON r.referral_id=a.referral_id JOIN department d ON d.department_id=r.department_id LEFT JOIN treatment_outcome o ON o.treatment_id=t.treatment_id;
GO
CREATE VIEW vw_doctor_accountability AS
SELECT dr.doctor_responsibility_id,dr.doctor_id,d.department_id,d.clinical_role_id,dr.responsibility_id,dr.accountability_type,dr.effective_date,r.responsibility_name,r.domain,r.expected_evidence
FROM doctor_responsibility dr JOIN doctor d ON d.doctor_id=dr.doctor_id JOIN responsibility r ON r.responsibility_id=dr.responsibility_id;
GO
CREATE VIEW vw_waiting_list AS
SELECT w.waiting_list_snapshot_id,w.referral_id,w.date_dim_id,w.days_waiting,w.pathway_status,r.patient_id,r.department_id,d.hospital_id,r.priority
FROM waiting_list_snapshot w JOIN referral r ON r.referral_id=w.referral_id JOIN department d ON d.department_id=r.department_id;
GO
