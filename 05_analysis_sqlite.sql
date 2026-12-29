SELECT hospital_id,COUNT(*) AS referrals,
 SUM(CASE WHEN referral_status='Waiting' THEN 1 ELSE 0 END) AS currently_waiting,
 AVG(CASE WHEN appointment_status='Completed' THEN referral_to_appointment_days END) AS avg_attended_wait_days
FROM vw_patient_pathway GROUP BY hospital_id;
SELECT department_id,priority,COUNT(*) AS waiting,AVG(days_waiting) AS avg_days
FROM vw_waiting_list WHERE date_dim_id=(SELECT MAX(date_dim_id) FROM date_dim)
GROUP BY department_id,priority;
SELECT hospital_id,SUM(occupied_beds) AS occupied_bed_days,SUM(staffed_beds) AS staffed_bed_days,
 100.0*SUM(occupied_beds)/NULLIF(SUM(staffed_beds),0) AS occupancy_pct
FROM vw_capacity_daily GROUP BY hospital_id;
SELECT doctor_id,SUM(encounters) AS encounters,SUM(worked_hours) AS worked_hours,
 SUM(high_acuity_encounters) AS high_acuity,SUM(tasks_assigned) AS tasks_assigned,
 SUM(tasks_completed) AS tasks_completed,100.0*SUM(tasks_on_time)/NULLIF(SUM(tasks_assigned),0) AS on_time_pct,
 SUM(reviewed_treatments) AS reviewed_treatments,
 100.0*SUM(complications)/NULLIF(SUM(reviewed_treatments),0) AS crude_complication_pct
FROM vw_doctor_performance_monthly GROUP BY doctor_id;
SELECT * FROM vw_doctor_accountability ORDER BY doctor_id,responsibility_id;
