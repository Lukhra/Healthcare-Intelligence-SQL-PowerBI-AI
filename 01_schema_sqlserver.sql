CREATE TABLE hospital (
  hospital_id INT NOT NULL PRIMARY KEY,
  hospital_code NVARCHAR(180) NOT NULL,
  hospital_name NVARCHAR(180) NOT NULL,
  region NVARCHAR(180) NOT NULL,
  hospital_type NVARCHAR(180) NOT NULL
);

CREATE TABLE department (
  department_id INT NOT NULL PRIMARY KEY,
  hospital_id INT NOT NULL REFERENCES hospital(hospital_id),
  department_name NVARCHAR(180) NOT NULL,
  service_line NVARCHAR(180) NOT NULL
);

CREATE TABLE specialty (
  specialty_id INT NOT NULL PRIMARY KEY,
  specialty_name NVARCHAR(180) NOT NULL,
  description NVARCHAR(180) NOT NULL
);

CREATE TABLE clinical_role (
  clinical_role_id INT NOT NULL PRIMARY KEY,
  role_name NVARCHAR(180) NOT NULL,
  scope_description NVARCHAR(180) NOT NULL,
  seniority_level INT NOT NULL
);

CREATE TABLE responsibility (
  responsibility_id INT NOT NULL PRIMARY KEY,
  responsibility_name NVARCHAR(180) NOT NULL,
  domain NVARCHAR(180) NOT NULL,
  expected_evidence NVARCHAR(180) NOT NULL
);

CREATE TABLE role_responsibility (
  role_responsibility_id INT NOT NULL PRIMARY KEY,
  clinical_role_id INT NOT NULL REFERENCES clinical_role(clinical_role_id),
  responsibility_id INT NOT NULL REFERENCES responsibility(responsibility_id),
  accountability_type NVARCHAR(180) NOT NULL,
  UNIQUE (clinical_role_id, responsibility_id)
);

CREATE TABLE doctor (
  doctor_id INT NOT NULL PRIMARY KEY,
  department_id INT NOT NULL REFERENCES department(department_id),
  specialty_id INT NOT NULL REFERENCES specialty(specialty_id),
  clinical_role_id INT NOT NULL REFERENCES clinical_role(clinical_role_id),
  doctor_code NVARCHAR(180) NOT NULL,
  display_name NVARCHAR(180) NOT NULL,
  hire_date DATE NOT NULL,
  fte DECIMAL(18,2) NOT NULL,
  CHECK (fte > 0 AND fte <= 1)
);

CREATE TABLE doctor_assignment (
  doctor_assignment_id INT NOT NULL PRIMARY KEY,
  doctor_id INT NOT NULL REFERENCES doctor(doctor_id),
  department_id INT NOT NULL REFERENCES department(department_id),
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  allocation_fte DECIMAL(18,2) NOT NULL,
  UNIQUE (doctor_id, department_id, start_date),
  CHECK (start_date <= end_date),
  CHECK (allocation_fte > 0 AND allocation_fte <= 1)
);

CREATE TABLE doctor_responsibility (
  doctor_responsibility_id INT NOT NULL PRIMARY KEY,
  doctor_id INT NOT NULL REFERENCES doctor(doctor_id),
  responsibility_id INT NOT NULL REFERENCES responsibility(responsibility_id),
  effective_date DATE NOT NULL,
  accountability_type NVARCHAR(180) NOT NULL,
  UNIQUE (doctor_id, responsibility_id)
);

CREATE TABLE doctor_supervision (
  doctor_supervision_id INT NOT NULL PRIMARY KEY,
  doctor_id INT NOT NULL REFERENCES doctor(doctor_id),
  supervisor_doctor_id INT NOT NULL REFERENCES doctor(doctor_id),
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  UNIQUE (doctor_id, start_date),
  CHECK (doctor_id <> supervisor_doctor_id),
  CHECK (start_date <= end_date)
);

CREATE TABLE ward (
  ward_id INT NOT NULL PRIMARY KEY,
  department_id INT NOT NULL REFERENCES department(department_id),
  ward_name NVARCHAR(180) NOT NULL,
  licensed_beds INT NOT NULL
);

CREATE TABLE bed (
  bed_id INT NOT NULL PRIMARY KEY,
  ward_id INT NOT NULL REFERENCES ward(ward_id),
  bed_code NVARCHAR(180) NOT NULL,
  bed_type NVARCHAR(180) NOT NULL
);

CREATE TABLE staff_shift (
  staff_shift_id INT NOT NULL PRIMARY KEY,
  doctor_id INT NOT NULL REFERENCES doctor(doctor_id),
  department_id INT NOT NULL REFERENCES department(department_id),
  shift_date DATE NOT NULL,
  shift_type NVARCHAR(180) NOT NULL,
  scheduled_hours DECIMAL(18,2) NOT NULL,
  worked_hours DECIMAL(18,2) NOT NULL,
  UNIQUE (doctor_id, shift_date)
);

CREATE TABLE patient (
  patient_id INT NOT NULL PRIMARY KEY,
  patient_code NVARCHAR(180) NOT NULL,
  birth_date DATE NOT NULL,
  sex NVARCHAR(180) NOT NULL,
  region NVARCHAR(180) NOT NULL,
  deprivation_quintile NVARCHAR(180) NOT NULL
);

CREATE TABLE referral_source (
  referral_source_id INT NOT NULL PRIMARY KEY,
  source_name NVARCHAR(180) NOT NULL
);

CREATE TABLE diagnosis (
  diagnosis_id INT NOT NULL PRIMARY KEY,
  diagnosis_code NVARCHAR(180) NOT NULL,
  diagnosis_group NVARCHAR(180) NOT NULL,
  diagnosis_name NVARCHAR(180) NOT NULL
);

CREATE TABLE procedure_type (
  procedure_type_id INT NOT NULL PRIMARY KEY,
  procedure_code NVARCHAR(180) NOT NULL,
  procedure_name NVARCHAR(180) NOT NULL,
  procedure_group NVARCHAR(180) NOT NULL,
  typical_minutes INT NOT NULL
);

CREATE TABLE medication (
  medication_id INT NOT NULL PRIMARY KEY,
  medication_code NVARCHAR(180) NOT NULL,
  medication_group NVARCHAR(180) NOT NULL,
  medication_name NVARCHAR(180) NOT NULL
);

CREATE TABLE date_dim (
  date_dim_id INT NOT NULL PRIMARY KEY,
  calendar_date DATE NOT NULL,
  year INT NOT NULL,
  quarter INT NOT NULL,
  month INT NOT NULL,
  month_name NVARCHAR(180) NOT NULL,
  day_of_month INT NOT NULL,
  weekday NVARCHAR(180) NOT NULL,
  is_weekend INT NOT NULL,
  UNIQUE (calendar_date)
);

CREATE TABLE referral (
  referral_id INT NOT NULL PRIMARY KEY,
  patient_id INT NOT NULL REFERENCES patient(patient_id),
  department_id INT NOT NULL REFERENCES department(department_id),
  referral_source_id INT NOT NULL REFERENCES referral_source(referral_source_id),
  referral_date DATE NOT NULL,
  priority NVARCHAR(180) NOT NULL,
  referral_status NVARCHAR(180) NOT NULL
);

CREATE TABLE appointment (
  appointment_id INT NOT NULL PRIMARY KEY,
  referral_id INT NOT NULL REFERENCES referral(referral_id),
  doctor_id INT NOT NULL REFERENCES doctor(doctor_id),
  booked_date DATE NOT NULL,
  appointment_date DATE NOT NULL,
  appointment_status NVARCHAR(180) NOT NULL,
  planned_minutes INT NOT NULL,
  CHECK (booked_date <= appointment_date)
);

CREATE TABLE encounter (
  encounter_id INT NOT NULL PRIMARY KEY,
  appointment_id INT NOT NULL REFERENCES appointment(appointment_id),
  doctor_id INT NOT NULL REFERENCES doctor(doctor_id),
  arrival_time DATETIME2(0) NOT NULL,
  seen_time DATETIME2(0) NOT NULL,
  departure_time DATETIME2(0) NOT NULL,
  encounter_type NVARCHAR(180) NOT NULL,
  acuity INT NOT NULL,
  wait_minutes INT NOT NULL,
  UNIQUE (appointment_id),
  CHECK (arrival_time <= seen_time AND seen_time <= departure_time),
  CHECK (wait_minutes >= 0),
  CHECK (acuity BETWEEN 1 AND 5)
);

CREATE TABLE encounter_diagnosis (
  encounter_diagnosis_id INT NOT NULL PRIMARY KEY,
  encounter_id INT NOT NULL REFERENCES encounter(encounter_id),
  diagnosis_id INT NOT NULL REFERENCES diagnosis(diagnosis_id),
  diagnosis_type NVARCHAR(180) NOT NULL,
  UNIQUE (encounter_id, diagnosis_id)
);

CREATE TABLE admission (
  admission_id INT NOT NULL PRIMARY KEY,
  encounter_id INT NOT NULL REFERENCES encounter(encounter_id),
  ward_id INT NOT NULL REFERENCES ward(ward_id),
  bed_id INT NOT NULL REFERENCES bed(bed_id),
  admission_date DATE NOT NULL,
  discharge_date DATE NOT NULL,
  discharge_status NVARCHAR(180) NOT NULL,
  length_of_stay_days INT NOT NULL,
  UNIQUE (encounter_id),
  CHECK (admission_date <= discharge_date),
  CHECK (length_of_stay_days > 0)
);

CREATE TABLE bed_capacity_daily (
  bed_capacity_daily_id INT NOT NULL PRIMARY KEY,
  ward_id INT NOT NULL REFERENCES ward(ward_id),
  date_dim_id INT NOT NULL REFERENCES date_dim(date_dim_id),
  staffed_beds INT NOT NULL,
  occupied_beds INT NOT NULL,
  closed_beds INT NOT NULL,
  UNIQUE (ward_id, date_dim_id),
  CHECK (occupied_beds >= 0 AND occupied_beds <= staffed_beds),
  CHECK (closed_beds >= 0)
);

CREATE TABLE treatment (
  treatment_id INT NOT NULL PRIMARY KEY,
  encounter_id INT NOT NULL REFERENCES encounter(encounter_id),
  doctor_id INT NOT NULL REFERENCES doctor(doctor_id),
  procedure_type_id INT NOT NULL REFERENCES procedure_type(procedure_type_id),
  treatment_date DATE NOT NULL,
  treatment_status NVARCHAR(180) NOT NULL,
  duration_minutes INT NOT NULL,
  estimated_cost_gbp DECIMAL(18,2) NOT NULL,
  CHECK (duration_minutes >= 0),
  CHECK (estimated_cost_gbp >= 0)
);

CREATE TABLE treatment_outcome (
  treatment_outcome_id INT NOT NULL PRIMARY KEY,
  treatment_id INT NOT NULL REFERENCES treatment(treatment_id),
  review_date DATE NOT NULL,
  outcome_status NVARCHAR(180) NOT NULL,
  follow_up_required INT NOT NULL,
  complication_flag INT NOT NULL,
  UNIQUE (treatment_id)
);

CREATE TABLE prescription (
  prescription_id INT NOT NULL PRIMARY KEY,
  encounter_id INT NOT NULL REFERENCES encounter(encounter_id),
  doctor_id INT NOT NULL REFERENCES doctor(doctor_id),
  medication_id INT NOT NULL REFERENCES medication(medication_id),
  prescribed_date DATE NOT NULL,
  course_days INT NOT NULL
);

CREATE TABLE lab_order (
  lab_order_id INT NOT NULL PRIMARY KEY,
  encounter_id INT NOT NULL REFERENCES encounter(encounter_id),
  doctor_id INT NOT NULL REFERENCES doctor(doctor_id),
  ordered_at DATETIME2(0) NOT NULL,
  resulted_at DATETIME2(0) NOT NULL,
  test_group NVARCHAR(180) NOT NULL,
  result_category NVARCHAR(180) NOT NULL,
  turnaround_minutes INT NOT NULL
);

CREATE TABLE follow_up (
  follow_up_id INT NOT NULL PRIMARY KEY,
  treatment_id INT NOT NULL REFERENCES treatment(treatment_id),
  doctor_id INT NOT NULL REFERENCES doctor(doctor_id),
  due_date DATE NOT NULL,
  completed_encounter_id INT NULL REFERENCES encounter(encounter_id),
  follow_up_status NVARCHAR(180) NOT NULL,
  UNIQUE (treatment_id)
);

CREATE TABLE patient_feedback (
  patient_feedback_id INT NOT NULL PRIMARY KEY,
  encounter_id INT NOT NULL REFERENCES encounter(encounter_id),
  survey_date DATE NOT NULL,
  communication_score INT NOT NULL,
  experience_score INT NOT NULL,
  feedback_category NVARCHAR(180) NOT NULL,
  UNIQUE (encounter_id),
  CHECK (communication_score BETWEEN 1 AND 5),
  CHECK (experience_score BETWEEN 1 AND 5)
);

CREATE TABLE safety_event (
  safety_event_id INT NOT NULL PRIMARY KEY,
  encounter_id INT NOT NULL REFERENCES encounter(encounter_id),
  reported_date DATE NOT NULL,
  event_category NVARCHAR(180) NOT NULL,
  severity NVARCHAR(180) NOT NULL,
  review_status NVARCHAR(180) NOT NULL
);

CREATE TABLE doctor_task (
  doctor_task_id INT NOT NULL PRIMARY KEY,
  doctor_id INT NOT NULL REFERENCES doctor(doctor_id),
  doctor_responsibility_id INT NOT NULL REFERENCES doctor_responsibility(doctor_responsibility_id),
  department_id INT NOT NULL REFERENCES department(department_id),
  assigned_date DATE NOT NULL,
  due_date DATE NOT NULL,
  completed_date DATE NULL,
  task_status NVARCHAR(180) NOT NULL,
  CHECK (assigned_date <= due_date),
  CHECK (completed_date IS NULL OR completed_date >= assigned_date)
);

CREATE TABLE department_budget_monthly (
  department_budget_monthly_id INT NOT NULL PRIMARY KEY,
  department_id INT NOT NULL REFERENCES department(department_id),
  date_dim_id INT NOT NULL REFERENCES date_dim(date_dim_id),
  budget_gbp DECIMAL(18,2) NOT NULL,
  actual_cost_gbp DECIMAL(18,2) NOT NULL,
  UNIQUE (department_id, date_dim_id)
);

CREATE TABLE equipment (
  equipment_id INT NOT NULL PRIMARY KEY,
  department_id INT NOT NULL REFERENCES department(department_id),
  equipment_type NVARCHAR(180) NOT NULL,
  asset_code NVARCHAR(180) NOT NULL,
  operational_status NVARCHAR(180) NOT NULL
);

CREATE TABLE equipment_utilization_daily (
  equipment_utilization_daily_id INT NOT NULL PRIMARY KEY,
  equipment_id INT NOT NULL REFERENCES equipment(equipment_id),
  date_dim_id INT NOT NULL REFERENCES date_dim(date_dim_id),
  available_hours DECIMAL(18,2) NOT NULL,
  used_hours DECIMAL(18,2) NOT NULL,
  downtime_hours DECIMAL(18,2) NOT NULL,
  UNIQUE (equipment_id, date_dim_id),
  CHECK (used_hours >= 0 AND used_hours <= available_hours),
  CHECK (downtime_hours >= 0)
);

CREATE TABLE workforce_daily (
  workforce_daily_id INT NOT NULL PRIMARY KEY,
  department_id INT NOT NULL REFERENCES department(department_id),
  date_dim_id INT NOT NULL REFERENCES date_dim(date_dim_id),
  planned_staff INT NOT NULL,
  actual_staff INT NOT NULL,
  absence_hours DECIMAL(18,2) NOT NULL,
  UNIQUE (department_id, date_dim_id)
);

CREATE TABLE waiting_list_snapshot (
  waiting_list_snapshot_id INT NOT NULL PRIMARY KEY,
  referral_id INT NOT NULL REFERENCES referral(referral_id),
  date_dim_id INT NOT NULL REFERENCES date_dim(date_dim_id),
  days_waiting INT NOT NULL,
  pathway_status NVARCHAR(180) NOT NULL,
  UNIQUE (referral_id, date_dim_id),
  CHECK (days_waiting >= 0)
);

CREATE INDEX ix_department_hospital_id ON department(hospital_id);

CREATE INDEX ix_role_responsibility_clinical_role_id ON role_responsibility(clinical_role_id);

CREATE INDEX ix_role_responsibility_responsibility_id ON role_responsibility(responsibility_id);

CREATE INDEX ix_doctor_department_id ON doctor(department_id);

CREATE INDEX ix_doctor_specialty_id ON doctor(specialty_id);

CREATE INDEX ix_doctor_clinical_role_id ON doctor(clinical_role_id);

CREATE INDEX ix_doctor_assignment_doctor_id ON doctor_assignment(doctor_id);

CREATE INDEX ix_doctor_assignment_department_id ON doctor_assignment(department_id);

CREATE INDEX ix_doctor_responsibility_doctor_id ON doctor_responsibility(doctor_id);

CREATE INDEX ix_doctor_responsibility_responsibility_id ON doctor_responsibility(responsibility_id);

CREATE INDEX ix_doctor_supervision_doctor_id ON doctor_supervision(doctor_id);

CREATE INDEX ix_doctor_supervision_supervisor_doctor_id ON doctor_supervision(supervisor_doctor_id);

CREATE INDEX ix_ward_department_id ON ward(department_id);

CREATE INDEX ix_bed_ward_id ON bed(ward_id);

CREATE INDEX ix_staff_shift_doctor_id ON staff_shift(doctor_id);

CREATE INDEX ix_staff_shift_department_id ON staff_shift(department_id);

CREATE INDEX ix_referral_patient_id ON referral(patient_id);

CREATE INDEX ix_referral_department_id ON referral(department_id);

CREATE INDEX ix_referral_referral_source_id ON referral(referral_source_id);

CREATE INDEX ix_appointment_referral_id ON appointment(referral_id);

CREATE INDEX ix_appointment_doctor_id ON appointment(doctor_id);

CREATE INDEX ix_encounter_appointment_id ON encounter(appointment_id);

CREATE INDEX ix_encounter_doctor_id ON encounter(doctor_id);

CREATE INDEX ix_encounter_diagnosis_encounter_id ON encounter_diagnosis(encounter_id);

CREATE INDEX ix_encounter_diagnosis_diagnosis_id ON encounter_diagnosis(diagnosis_id);

CREATE INDEX ix_admission_encounter_id ON admission(encounter_id);

CREATE INDEX ix_admission_ward_id ON admission(ward_id);

CREATE INDEX ix_admission_bed_id ON admission(bed_id);

CREATE INDEX ix_bed_capacity_daily_ward_id ON bed_capacity_daily(ward_id);

CREATE INDEX ix_bed_capacity_daily_date_dim_id ON bed_capacity_daily(date_dim_id);

CREATE INDEX ix_treatment_encounter_id ON treatment(encounter_id);

CREATE INDEX ix_treatment_doctor_id ON treatment(doctor_id);

CREATE INDEX ix_treatment_procedure_type_id ON treatment(procedure_type_id);

CREATE INDEX ix_treatment_outcome_treatment_id ON treatment_outcome(treatment_id);

CREATE INDEX ix_prescription_encounter_id ON prescription(encounter_id);

CREATE INDEX ix_prescription_doctor_id ON prescription(doctor_id);

CREATE INDEX ix_prescription_medication_id ON prescription(medication_id);

CREATE INDEX ix_lab_order_encounter_id ON lab_order(encounter_id);

CREATE INDEX ix_lab_order_doctor_id ON lab_order(doctor_id);

CREATE INDEX ix_follow_up_treatment_id ON follow_up(treatment_id);

CREATE INDEX ix_follow_up_doctor_id ON follow_up(doctor_id);

CREATE INDEX ix_follow_up_completed_encounter_id ON follow_up(completed_encounter_id);

CREATE INDEX ix_patient_feedback_encounter_id ON patient_feedback(encounter_id);

CREATE INDEX ix_safety_event_encounter_id ON safety_event(encounter_id);

CREATE INDEX ix_doctor_task_doctor_id ON doctor_task(doctor_id);

CREATE INDEX ix_doctor_task_doctor_responsibility_id ON doctor_task(doctor_responsibility_id);

CREATE INDEX ix_doctor_task_department_id ON doctor_task(department_id);

CREATE INDEX ix_department_budget_monthly_department_id ON department_budget_monthly(department_id);

CREATE INDEX ix_department_budget_monthly_date_dim_id ON department_budget_monthly(date_dim_id);

CREATE INDEX ix_equipment_department_id ON equipment(department_id);

CREATE INDEX ix_equipment_utilization_daily_equipment_id ON equipment_utilization_daily(equipment_id);

CREATE INDEX ix_equipment_utilization_daily_date_dim_id ON equipment_utilization_daily(date_dim_id);

CREATE INDEX ix_workforce_daily_department_id ON workforce_daily(department_id);

CREATE INDEX ix_workforce_daily_date_dim_id ON workforce_daily(date_dim_id);

CREATE INDEX ix_waiting_list_snapshot_referral_id ON waiting_list_snapshot(referral_id);

CREATE INDEX ix_waiting_list_snapshot_date_dim_id ON waiting_list_snapshot(date_dim_id);
