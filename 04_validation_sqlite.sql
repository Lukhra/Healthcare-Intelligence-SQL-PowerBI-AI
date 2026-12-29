-- foreign_key_violations
SELECT COUNT(*) FROM pragma_foreign_key_check;
-- doctor_department_mismatch
SELECT COUNT(*) FROM encounter e JOIN doctor d ON d.doctor_id=e.doctor_id JOIN appointment a ON a.appointment_id=e.appointment_id JOIN referral r ON r.referral_id=a.referral_id WHERE d.department_id<>r.department_id;
-- task_responsibility_mismatch
SELECT COUNT(*) FROM doctor_task t JOIN doctor_responsibility d ON d.doctor_responsibility_id=t.doctor_responsibility_id WHERE t.doctor_id<>d.doctor_id;
-- admission_bed_ward_mismatch
SELECT COUNT(*) FROM admission a JOIN bed b ON b.bed_id=a.bed_id WHERE a.ward_id<>b.ward_id;
-- bed_overlap
SELECT COUNT(*) FROM admission a JOIN admission b ON a.bed_id=b.bed_id AND a.admission_id<b.admission_id AND a.admission_date<b.discharge_date AND b.admission_date<a.discharge_date;
-- capacity_mismatch
SELECT COUNT(*) FROM bed_capacity_daily c JOIN ward w ON w.ward_id=c.ward_id WHERE c.staffed_beds+c.closed_beds<>w.licensed_beds OR c.occupied_beds>c.staffed_beds;
-- capacity_vs_admitted_bed_days
SELECT ABS((SELECT SUM(occupied_beds) FROM bed_capacity_daily)-(SELECT SUM(length_of_stay_days) FROM admission));
-- duplicate_doctor_month
SELECT COUNT(*) FROM (SELECT doctor_id,report_month FROM vw_doctor_performance_monthly GROUP BY doctor_id,report_month HAVING COUNT(*)>1);
-- doctor_view_encounter_reconciliation
SELECT ABS((SELECT SUM(encounters) FROM vw_doctor_performance_monthly)-(SELECT COUNT(*) FROM encounter));
-- doctor_view_treatment_reconciliation
SELECT ABS((SELECT SUM(treatment_attempts) FROM vw_doctor_performance_monthly)-(SELECT COUNT(*) FROM treatment));
-- doctor_view_task_reconciliation
SELECT ABS((SELECT SUM(tasks_assigned) FROM vw_doctor_performance_monthly)-(SELECT COUNT(*) FROM doctor_task));
-- waiting_snapshot_date_mismatch
SELECT COUNT(*) FROM waiting_list_snapshot w JOIN referral r ON r.referral_id=w.referral_id JOIN date_dim d ON d.date_dim_id=w.date_dim_id WHERE w.days_waiting<>CAST(julianday(d.calendar_date)-julianday(r.referral_date) AS INTEGER);
-- treatment_doctor_mismatch
SELECT COUNT(*) FROM treatment t JOIN encounter e ON e.encounter_id=t.encounter_id WHERE t.doctor_id<>e.doctor_id;
-- supervisor_wrong_department
SELECT COUNT(*) FROM doctor_supervision s JOIN doctor d ON d.doctor_id=s.doctor_id JOIN doctor p ON p.doctor_id=s.supervisor_doctor_id WHERE d.department_id<>p.department_id OR p.clinical_role_id<>1;
-- encounter_without_shift
SELECT COUNT(*) FROM encounter e LEFT JOIN staff_shift s ON s.doctor_id=e.doctor_id AND s.shift_date=substr(e.arrival_time,1,10) WHERE s.staff_shift_id IS NULL;
-- waiting_after_appointment
SELECT COUNT(*) FROM waiting_list_snapshot w JOIN date_dim d ON d.date_dim_id=w.date_dim_id JOIN appointment a ON a.referral_id=w.referral_id WHERE d.calendar_date>=a.appointment_date;
-- future_encounter
SELECT COUNT(*) FROM encounter WHERE substr(arrival_time,1,10) > "2026-12-28";