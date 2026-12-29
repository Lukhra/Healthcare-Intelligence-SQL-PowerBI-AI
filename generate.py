from pathlib import Path
import sqlite3,csv,random,datetime as dt,math,json,collections
ROOT=Path(__file__).resolve().parent
CSV=ROOT/'csv'; CSV.mkdir(exist_ok=True)
R=random.Random(8026)
BASE=dt.date(2025,1,1)
END=dt.date(2026,12,28)
def iso(d): return d.isoformat()
def day(): return BASE+dt.timedelta(days=R.randrange((END-BASE).days+1))
def ts(d,h=9,m=0): return f'{d.isoformat()} {h:02}:{m:02}:00'
def pick(x): return R.choice(x)
def money(x): return round(x,2)
def clamp(x,a,b): return min(b,max(a,x))
def field(name,typ='INTEGER',ref=None,nullable=False):
    return (name,typ,ref,nullable)
I=lambda n:field(n)
T=lambda n:field(n,'TEXT')
D=lambda n:field(n,'DATE')
DT=lambda n:field(n,'DATETIME')
N=lambda n:field(n,'REAL')
F=lambda n,t,nullable=False:field(n,'INTEGER',t,nullable)
schema={}
data={}
def table(name,*cols):
    schema[name]=[I(name+'_id'),*cols]; data[name]=[]
def add(name,*values):
    row=(len(data[name])+1,*values)
    assert len(row)==len(schema[name]),(name,row,schema[name])
    data[name].append(row); return row[0]
def rows(t):return data[t]
def by(t,id):return data[t][id-1]
def idof(t):return pick(rows(t))[0]
# Reference and organisational dimensions
table('hospital',T('hospital_code'),T('hospital_name'),T('region'),T('hospital_type'))
table('department',F('hospital_id','hospital'),T('department_name'),T('service_line'))
table('specialty',T('specialty_name'),T('description'))
table('clinical_role',T('role_name'),T('scope_description'),I('seniority_level'))
table('responsibility',T('responsibility_name'),T('domain'),T('expected_evidence'))
table('role_responsibility',F('clinical_role_id','clinical_role'),F('responsibility_id','responsibility'),T('accountability_type'))
table('doctor',F('department_id','department'),F('specialty_id','specialty'),F('clinical_role_id','clinical_role'),T('doctor_code'),T('display_name'),D('hire_date'),N('fte'))
table('doctor_assignment',F('doctor_id','doctor'),F('department_id','department'),D('start_date'),D('end_date'),N('allocation_fte'))
table('doctor_responsibility',F('doctor_id','doctor'),F('responsibility_id','responsibility'),D('effective_date'),T('accountability_type'))
table('doctor_supervision',F('doctor_id','doctor'),F('supervisor_doctor_id','doctor'),D('start_date'),D('end_date'))
table('ward',F('department_id','department'),T('ward_name'),I('licensed_beds'))
table('bed',F('ward_id','ward'),T('bed_code'),T('bed_type'))
table('staff_shift',F('doctor_id','doctor'),F('department_id','department'),D('shift_date'),T('shift_type'),N('scheduled_hours'),N('worked_hours'))
table('patient',T('patient_code'),D('birth_date'),T('sex'),T('region'),T('deprivation_quintile'))
table('referral_source',T('source_name'))
table('diagnosis',T('diagnosis_code'),T('diagnosis_group'),T('diagnosis_name'))
table('procedure_type',T('procedure_code'),T('procedure_name'),T('procedure_group'),I('typical_minutes'))
table('medication',T('medication_code'),T('medication_group'),T('medication_name'))
table('date_dim',D('calendar_date'),I('year'),I('quarter'),I('month'),T('month_name'),I('day_of_month'),T('weekday'),I('is_weekend'))
# Facts at explicit grains
table('referral',F('patient_id','patient'),F('department_id','department'),F('referral_source_id','referral_source'),D('referral_date'),T('priority'),T('referral_status'))
table('appointment',F('referral_id','referral'),F('doctor_id','doctor'),D('booked_date'),D('appointment_date'),T('appointment_status'),I('planned_minutes'))
table('encounter',F('appointment_id','appointment'),F('doctor_id','doctor'),DT('arrival_time'),DT('seen_time'),DT('departure_time'),T('encounter_type'),I('acuity'),I('wait_minutes'))
table('encounter_diagnosis',F('encounter_id','encounter'),F('diagnosis_id','diagnosis'),T('diagnosis_type'))
table('admission',F('encounter_id','encounter'),F('ward_id','ward'),F('bed_id','bed'),D('admission_date'),D('discharge_date'),T('discharge_status'),I('length_of_stay_days'))
table('bed_capacity_daily',F('ward_id','ward'),F('date_dim_id','date_dim'),I('staffed_beds'),I('occupied_beds'),I('closed_beds'))
table('treatment',F('encounter_id','encounter'),F('doctor_id','doctor'),F('procedure_type_id','procedure_type'),D('treatment_date'),T('treatment_status'),I('duration_minutes'),N('estimated_cost_gbp'))
table('treatment_outcome',F('treatment_id','treatment'),D('review_date'),T('outcome_status'),I('follow_up_required'),I('complication_flag'))
table('prescription',F('encounter_id','encounter'),F('doctor_id','doctor'),F('medication_id','medication'),D('prescribed_date'),I('course_days'))
table('lab_order',F('encounter_id','encounter'),F('doctor_id','doctor'),DT('ordered_at'),DT('resulted_at'),T('test_group'),T('result_category'),I('turnaround_minutes'))
table('follow_up',F('treatment_id','treatment'),F('doctor_id','doctor'),D('due_date'),F('completed_encounter_id','encounter',True),T('follow_up_status'))
table('patient_feedback',F('encounter_id','encounter'),D('survey_date'),I('communication_score'),I('experience_score'),T('feedback_category'))
table('safety_event',F('encounter_id','encounter'),D('reported_date'),T('event_category'),T('severity'),T('review_status'))
table('doctor_task',F('doctor_id','doctor'),F('doctor_responsibility_id','doctor_responsibility'),F('department_id','department'),D('assigned_date'),D('due_date'),D('completed_date'),T('task_status'))
table('department_budget_monthly',F('department_id','department'),F('date_dim_id','date_dim'),N('budget_gbp'),N('actual_cost_gbp'))
table('equipment',F('department_id','department'),T('equipment_type'),T('asset_code'),T('operational_status'))
table('equipment_utilization_daily',F('equipment_id','equipment'),F('date_dim_id','date_dim'),N('available_hours'),N('used_hours'),N('downtime_hours'))
table('workforce_daily',F('department_id','department'),F('date_dim_id','date_dim'),I('planned_staff'),I('actual_staff'),N('absence_hours'))
table('waiting_list_snapshot',F('referral_id','referral'),F('date_dim_id','date_dim'),I('days_waiting'),T('pathway_status'))
# 38 related tables
for j,reg in enumerate(['London','East of England','South East','Midlands','North West']):
    add('hospital',f'H{j+1:02}',f'Fictional {reg} General Hospital',reg,'Acute general')
services=[('Emergency Medicine','Urgent care'),('Cardiology','Medicine'),('Orthopaedics','Surgery'),('General Surgery','Surgery'),('Respiratory','Medicine'),('Neurology','Medicine'),('Oncology','Specialist care'),('Paediatrics','Children'),('Diagnostics','Diagnostics'),('General Medicine','Medicine')]
for s,l in services: add('specialty',s,f'Synthetic {s} specialty')
for h in rows('hospital'):
    for s,l in services:add('department',h[0],s,l)
roles=[('Consultant','Clinical leadership, complex case oversight',4),('Specialty Doctor','Independent clinical work within agreed scope',3),('Registrar','Clinical care and escalation',2),('Foundation Doctor','Supervised assessment and care',1)]
for a in roles:add('clinical_role',*a)
resps=[('Patient assessment','Clinical','Documented assessment'),('Treatment planning','Clinical','Documented treatment plan'),('Procedure delivery','Clinical','Procedure record'),('Clinical documentation','Governance','Completed record'),('Escalation and handover','Safety','Handover record'),('Follow-up review','Clinical','Follow-up record'),('Medication review','Safety','Review record'),('Incident review','Governance','Review completed'),('Supervision and mentoring','Leadership','Supervision record'),('Rota and workload oversight','Leadership','Rota review'),('Multidisciplinary coordination','Leadership','MDT review'),('Quality improvement','Governance','Audit or action record')]
for a in resps:add('responsibility',*a)
for role in rows('clinical_role'):
    for r in rows('responsibility'):
        if r[0]<=7 or role[0]<=2:
            acct='Accountable' if role[0]==1 else ('Responsible' if r[0]<=7 else 'Contributor')
            add('role_responsibility',role[0],r[0],acct)
deptdocs=collections.defaultdict(list)
for dep in rows('department'):
    for j in range(8):
        role=[1,1,2,2,3,3,4,4][j]
        doc=add('doctor',dep[0],(dep[0]-1)%10+1,role,f'DOC{len(rows("doctor"))+1:04}',f'Synthetic Doctor {len(rows("doctor"))+1:04}',iso(dt.date(2017+R.randrange(7),R.randrange(1,13),1)),pick([.8,1.,1.,1.]))
        deptdocs[dep[0]].append(doc)
        add('doctor_assignment',doc,dep[0],iso(BASE),iso(END),by('doctor',doc)[-1])
        for rr in rows('role_responsibility'):
            if rr[1]==role:add('doctor_responsibility',doc,rr[2],iso(BASE),rr[3])
        if role!=1:add('doctor_supervision',doc,deptdocs[dep[0]][j%2],iso(BASE),iso(END))
wardbeds=collections.defaultdict(list); depwards=collections.defaultdict(list)
for dep in rows('department'):
    for j in range(2):
        n=R.randint(8,18); w=add('ward',dep[0],f'{dep[2]} Ward {j+1}',n); depwards[dep[0]].append(w)
        for k in range(n):wardbeds[w].append(add('bed',w,f'W{w:03}-B{k+1:02}',pick(['Standard','Standard','Monitored'])))
for s in ['GP','Emergency department','Internal referral','Community service','Specialist referral']:add('referral_source',s)
for j,(s,l) in enumerate(services):
    for n in range(4):add('diagnosis',f'SYN-D{j+1:02}{n+1}',s,f'{s} condition group {n+1}')
for j,(s,l) in enumerate(services):
    for n,typ in enumerate(['Assessment','Diagnostic test','Therapeutic procedure']):add('procedure_type',f'SYN-P{j+1:02}{n+1}',f'{s} {typ}',typ,[30,45,60][n])
for j,g in enumerate(['Analgesic','Antimicrobial','Respiratory','Cardiovascular','Supportive care','Other']):
    for k in range(3):add('medication',f'SYN-M{j+1:02}{k+1}',g,f'Fictional {g} item {k+1}')
dates={}
for i in range((END-BASE).days+1):
    d=BASE+dt.timedelta(days=i); dates[d]=add('date_dim',iso(d),d.year,(d.month-1)//3+1,d.month,d.strftime('%B'),d.day,d.strftime('%A'),int(d.weekday()>=5))
for i in range(15000):
    age=R.randrange(1,96); birth=dt.date(2026-age,R.randrange(1,13),R.randrange(1,29))
    add('patient',f'SYN-PAT{i+1:06}',iso(birth),pick(['Female','Male','Other/unknown']),pick([x[3] for x in rows('hospital')]),str(R.randint(1,5)))
# Shifts and tasks linked to assigned doctor role
docresp=collections.defaultdict(list)
for x in rows('doctor_responsibility'):docresp[x[1]].append(x[0])
for doctor in rows('doctor'):
    for d in dates:
        if (d.weekday()<5 and R.random()<.73) or (d.weekday()>=5 and R.random()<.18):
            h=pick([6.,8.,10.,12.]); add('staff_shift',doctor[0],doctor[1],iso(d),pick(['Day','Evening','Night']),h,round(clamp(h+R.gauss(0,.5),0,14),1))
    for k in range(30):
        d=day(); due=min(END,d+dt.timedelta(days=R.randint(1,14))); done=min(END,d+dt.timedelta(days=R.randint(0,18)))
        completed=R.random()<.88
        add('doctor_task',doctor[0],pick(docresp[doctor[0]]),doctor[1],iso(d),iso(due),iso(done) if completed else None,'Completed' if completed else ('Overdue' if due<END else 'Open'))
# Simulate referral and appointment pathway, multiple referrals per patient, appointment dates censored at snapshot
admit_occupancy=collections.defaultdict(set)
treated=[]
for j in range(38000):
    p=idof('patient'); dep=idof('department'); d=day(); priority=pick(['Routine','Routine','Routine','Urgent','Urgent','Emergency'])
    delay=0 if priority=='Emergency' else R.randint(1,32) if priority=='Urgent' else R.randint(7,170)
    scheduled=d+dt.timedelta(days=delay)
    status='Waiting' if scheduled>END or R.random()<.07 else pick(['Completed','Completed','Completed','Completed','Completed','Completed','Cancelled','Did not attend'])
    ref=add('referral',p,dep,idof('referral_source'),iso(d),priority,status)
    if status=='Waiting':continue
    doc=pick(deptdocs[dep]); book=min(scheduled,d+dt.timedelta(days=R.randint(0,4)))
    app=add('appointment',ref,doc,iso(book),iso(scheduled),status,pick([20,30,45,60]))
    if status!='Completed':continue
    acuity=R.choices([1,2,3,4,5],[10,25,35,20,10])[0]
    wait=max(0,int(R.gauss(42 if priority=='Emergency' else 27,21))); h=R.randint(7,16)
    start=dt.datetime.combine(scheduled,dt.time(h,R.randrange(60)))
    seen=start+dt.timedelta(minutes=wait); leave=seen+dt.timedelta(minutes=R.randint(20,100))
    enc=add('encounter',app,doc,start.isoformat(' '),seen.isoformat(' '),leave.isoformat(' '),'Emergency' if priority=='Emergency' else 'Outpatient',acuity,wait)
    st=(dep-1)%10
    primary=st*4+R.randint(1,4)
    add('encounter_diagnosis',enc,primary,'Primary')
    if R.random()<.25:
        secondary=idof('diagnosis')
        if secondary!=primary:add('encounter_diagnosis',enc,secondary,'Secondary')
    if R.random()<.34 and scheduled<END:
        w=pick(depwards[dep]); los=min((END-scheduled).days,R.randint(1,9))
        possible=[b for b in wardbeds[w] if all(b not in admit_occupancy[(w,scheduled+dt.timedelta(days=x))] for x in range(los))]
        if possible:
            b=pick(possible)
            for x in range(los):admit_occupancy[(w,scheduled+dt.timedelta(days=x))].add(b)
            add('admission',enc,w,b,iso(scheduled),iso(scheduled+dt.timedelta(days=los)),pick(['Home','Home','Home','Transfer','Community care']),los)
    for k in range(1+int(R.random()<.22)):
        proc=st*3+R.randint(1,3)
        duration=R.randint(15,120); tstatus=pick(['Completed','Completed','Completed','Completed','Deferred'])
        treat=add('treatment',enc,doc,proc,iso(scheduled),tstatus,duration if tstatus=='Completed' else 0,money(duration*R.uniform(5,15)) if tstatus=='Completed' else 0)
        if tstatus=='Completed' and scheduled+dt.timedelta(days=7)<=END:
            issue=R.random()<(.015+.012*acuity)
            rev=scheduled+dt.timedelta(days=7)
            outcome='Complication' if issue else pick(['Improved','Improved','Improved','Stable','Requires review'])
            fu=int(issue or outcome=='Requires review')
            add('treatment_outcome',treat,iso(rev),outcome,fu,int(issue))
            if fu:
                due=rev+dt.timedelta(days=R.randint(7,28))
                if due<=END:add('follow_up',treat,doc,iso(due),None,'Overdue' if due<END else 'Due')
                else:add('follow_up',treat,doc,iso(due),None,'Scheduled')
    if R.random()<.68:add('prescription',enc,doc,idof('medication'),iso(scheduled),R.randint(3,30))
    if R.random()<.76:
        turnaround=R.randint(25,400); ordered=seen; result=ordered+dt.timedelta(minutes=turnaround)
        if result.date()<=END:add('lab_order',enc,doc,ordered.isoformat(' '),result.isoformat(' '),pick(['Blood','Imaging','Pathology','Physiology']),'Flagged' if R.random()<.16 else 'Routine',turnaround)
    if R.random()<.58:
        scr=clamp(int(R.gauss(4.3-wait/200,.8)+.5),1,5)
        add('patient_feedback',enc,iso(min(END,scheduled+dt.timedelta(days=1))),scr,clamp(scr+R.choice([-1,0,0,1]),1,5),pick(['Communication','Waiting','Care experience']))
    if R.random()<.047:add('safety_event',enc,iso(scheduled),pick(['Process deviation','Documentation issue','Equipment issue','Near miss']),'Low' if R.random()<.8 else 'Moderate',pick(['Reviewed','Open','Under review']))
# Complete a subset of follow-up records by creating a dedicated encounter and appointment; avoid impossible links
existing_fu=list(rows('follow_up'))
for f in existing_fu:
    due=dt.date.fromisoformat(f[3])
    if due>END or R.random()>.70:continue
    tr=by('treatment',f[1]); orig=by('encounter',tr[1]); ap=by('appointment',orig[1]); ref=by('referral',ap[1])
    d=min(END,due+dt.timedelta(days=R.randint(0,5))); doc=f[2]
    newref=add('referral',ref[1],ref[2],3,iso(dt.date.fromisoformat(tr[4])), 'Routine','Completed')
    newapp=add('appointment',newref,doc,iso(dt.date.fromisoformat(tr[4])),iso(d),'Completed',30)
    newenc=add('encounter',newapp,doc,ts(d,10),ts(d,10,15),ts(d,10,45),'Follow-up',2,15)
    data['follow_up'][f[0]-1]=(f[0],f[1],doc,f[3],newenc,'Completed')
# Historical date-consistent waiting list: point-in-time monthly snapshots, including future-resolved pathways
snapshot_dates=[d for d in dates if (d+dt.timedelta(days=1)).month!=d.month or d==END]
ap_by_ref={a[1]:a for a in rows('appointment')}
for r in rows('referral'):
    started=dt.date.fromisoformat(r[4])
    ap=ap_by_ref.get(r[0])
    ended=dt.date.fromisoformat(ap[4]) if ap else None
    for snap in snapshot_dates:
        if started<=snap and (ended is None or snap<ended):
            add('waiting_list_snapshot',r[0],dates[snap],(snap-started).days,'Waiting')
# Every encounter doctor has a synthetic day-duty roster on encounter date.
shift_index={(x[1],x[3]):x[0] for x in rows('staff_shift')}
for e in rows('encounter'):
    key=(e[2],e[3][:10])
    if key in shift_index:
        ix=shift_index[key]-1; old=rows('staff_shift')[ix]
        data['staff_shift'][ix]=(*old[:4],'Day',old[5],old[6])
    else:
        shift_index[key]=add('staff_shift',e[2],by('doctor',e[2])[1],key[1],'Day',8.0,8.0)
# Capacity equals recorded bed occupancy; no overlapping stays, closed beds cannot be occupied
for w in rows('ward'):
    for d,dk in dates.items():
        occ=len(admit_occupancy[(w[0],d)])
        closed=R.randint(0,min(2,w[3]-occ));add('bed_capacity_daily',w[0],dk,w[3]-closed,occ,closed)
for dep in rows('department'):
    for d,dk in dates.items():
        if d.day==1:
            budget=R.uniform(85000,180000);add('department_budget_monthly',dep[0],dk,money(budget),money(budget*R.uniform(.88,1.17)))
        planned=R.randint(12,30);actual=max(1,planned-R.randint(-2,5));add('workforce_daily',dep[0],dk,planned,actual,round(max(0,planned-actual)*7.5,1))
    for k in range(3):
        eq=add('equipment',dep[0],pick(['Monitor','Diagnostic workstation','Procedure station']),f'EQ{len(rows("equipment"))+1:04}','Operational')
        for d,dk in dates.items():
            down=round(R.choice([0,0,0,1,2,3]),1);avail=12-down;add('equipment_utilization_daily',eq,dk,avail,round(avail*R.uniform(.15,.97),1),down)
# SQL schema, SQL Server schema and CSV exports
unique={'staff_shift':['doctor_id','shift_date'],'role_responsibility':['clinical_role_id','responsibility_id'],'doctor_assignment':['doctor_id','department_id','start_date'],'doctor_responsibility':['doctor_id','responsibility_id'],'doctor_supervision':['doctor_id','start_date'],'bed_capacity_daily':['ward_id','date_dim_id'],'department_budget_monthly':['department_id','date_dim_id'],'equipment_utilization_daily':['equipment_id','date_dim_id'],'workforce_daily':['department_id','date_dim_id'],'waiting_list_snapshot':['referral_id','date_dim_id'],'date_dim':['calendar_date'],'encounter':['appointment_id'],'admission':['encounter_id'],'treatment_outcome':['treatment_id'],'follow_up':['treatment_id'],'patient_feedback':['encounter_id'],'encounter_diagnosis':['encounter_id','diagnosis_id']}
# Add consistency constraints on data domains
checks={'doctor':['fte > 0 AND fte <= 1'],'doctor_assignment':['start_date <= end_date','allocation_fte > 0 AND allocation_fte <= 1'],'doctor_supervision':['doctor_id <> supervisor_doctor_id','start_date <= end_date'],'appointment':['booked_date <= appointment_date'],'encounter':['arrival_time <= seen_time AND seen_time <= departure_time','wait_minutes >= 0','acuity BETWEEN 1 AND 5'],'admission':['admission_date <= discharge_date','length_of_stay_days > 0'],'bed_capacity_daily':['occupied_beds >= 0 AND occupied_beds <= staffed_beds','closed_beds >= 0'],'treatment':['duration_minutes >= 0','estimated_cost_gbp >= 0'],'doctor_task':['assigned_date <= due_date','completed_date IS NULL OR completed_date >= assigned_date'],'equipment_utilization_daily':['used_hours >= 0 AND used_hours <= available_hours','downtime_hours >= 0'],'patient_feedback':['communication_score BETWEEN 1 AND 5','experience_score BETWEEN 1 AND 5'],'waiting_list_snapshot':['days_waiting >= 0']}
def ddl(server=False):
    lines=[]
    for t,cols in schema.items():
        coldefs=[]
        for n,typ,ref,nullable in cols:
            m={'TEXT':'NVARCHAR(180)','DATE':'DATE','DATETIME':'DATETIME2(0)','REAL':'DECIMAL(18,2)','INTEGER':'INT'} if server else {'TEXT':'TEXT','DATE':'TEXT','DATETIME':'TEXT','REAL':'REAL','INTEGER':'INTEGER'}
            nullable=nullable or (t=='doctor_task' and n=='completed_date')
            s=f'  {n} {m[typ]}'+(' NULL' if nullable else ' NOT NULL')
            if n==t+'_id':s+=' PRIMARY KEY'
            if ref:s+=f' REFERENCES {ref}({ref}_id)'
            coldefs.append(s)
        if t in unique:coldefs.append('  UNIQUE ('+', '.join(unique[t])+')')
        for check in checks.get(t,[]):coldefs.append(f'  CHECK ({check})')
        lines.append(f'CREATE TABLE {t} (\n'+',\n'.join(coldefs)+'\n);')
    for t,cols in schema.items():
        for n,typ,ref,nullable in cols:
            if ref:lines.append(f'CREATE INDEX ix_{t}_{n} ON {t}({n});')
    return '\n\n'.join(lines)+'\n'
(ROOT/'01_schema_sqlite.sql').write_text(ddl())
(ROOT/'01_schema_sqlserver.sql').write_text(ddl(True))
db=ROOT/'Healthcare_Analytics.sqlite'
if db.exists():db.unlink()
con=sqlite3.connect(db);con.execute('PRAGMA foreign_keys=ON');con.executescript(ddl())
for t,cols in schema.items():
    with (CSV/f'{t}.csv').open('w',newline='',encoding='utf-8') as f:
        w=csv.writer(f);w.writerow([c[0] for c in cols]);w.writerows(data[t])
    con.executemany(f'INSERT INTO {t} VALUES ('+','.join('?'*len(cols))+')',data[t])
con.commit()
# Views intentionally preaggregate one-to-many tables before combining.
views="""
CREATE VIEW vw_patient_pathway AS
SELECT r.referral_id,r.patient_id,r.department_id,d.hospital_id,r.referral_date,r.priority,r.referral_status,
       a.appointment_id,a.appointment_date,a.doctor_id,a.appointment_status,e.encounter_id,e.wait_minutes,e.acuity,
       CASE WHEN a.appointment_date IS NOT NULL THEN CAST(julianday(a.appointment_date)-julianday(r.referral_date) AS INTEGER) END AS referral_to_appointment_days
FROM referral r JOIN department d ON d.department_id=r.department_id
LEFT JOIN appointment a ON a.referral_id=r.referral_id LEFT JOIN encounter e ON e.appointment_id=a.appointment_id;
CREATE VIEW vw_doctor_performance_monthly AS
WITH month_keys AS (SELECT doctor_id,substr(shift_date,1,7) AS report_month FROM staff_shift GROUP BY doctor_id,substr(shift_date,1,7)
UNION SELECT doctor_id,substr(arrival_time,1,7) FROM encounter GROUP BY doctor_id,substr(arrival_time,1,7)
UNION SELECT doctor_id,substr(treatment_date,1,7) FROM treatment GROUP BY doctor_id,substr(treatment_date,1,7)
UNION SELECT doctor_id,substr(assigned_date,1,7) FROM doctor_task GROUP BY doctor_id,substr(assigned_date,1,7)),
s AS (SELECT doctor_id,substr(shift_date,1,7) m,SUM(scheduled_hours) scheduled_hours,SUM(worked_hours) worked_hours FROM staff_shift GROUP BY doctor_id,substr(shift_date,1,7)),
e AS (SELECT doctor_id,substr(arrival_time,1,7) m,COUNT(*) encounters,SUM(wait_minutes) total_wait_minutes,SUM(acuity) acuity_sum,SUM(CASE WHEN acuity>=4 THEN 1 ELSE 0 END) high_acuity_encounters FROM encounter GROUP BY doctor_id,substr(arrival_time,1,7)),
t AS (SELECT t.doctor_id,substr(t.treatment_date,1,7) m,COUNT(*) treatment_attempts,SUM(CASE WHEN t.treatment_status='Completed' THEN 1 ELSE 0 END) completed_treatments,COUNT(o.treatment_outcome_id) reviewed_treatments,COALESCE(SUM(o.complication_flag),0) complications,SUM(t.estimated_cost_gbp) treatment_cost FROM treatment t LEFT JOIN treatment_outcome o ON o.treatment_id=t.treatment_id GROUP BY t.doctor_id,substr(t.treatment_date,1,7)),
q AS (SELECT doctor_id,substr(assigned_date,1,7) m,COUNT(*) tasks_assigned,SUM(CASE WHEN task_status='Completed' THEN 1 ELSE 0 END) tasks_completed,SUM(CASE WHEN completed_date<=due_date THEN 1 ELSE 0 END) tasks_on_time FROM doctor_task GROUP BY doctor_id,substr(assigned_date,1,7)),
f AS (SELECT e.doctor_id,substr(e.arrival_time,1,7) m,COUNT(*) feedback_count,SUM(p.experience_score) experience_score_sum FROM patient_feedback p JOIN encounter e ON e.encounter_id=p.encounter_id GROUP BY e.doctor_id,substr(e.arrival_time,1,7))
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
CREATE VIEW vw_capacity_daily AS
SELECT c.date_dim_id,c.ward_id,w.department_id,d.hospital_id,c.staffed_beds,c.occupied_beds,c.closed_beds
FROM bed_capacity_daily c JOIN ward w ON w.ward_id=c.ward_id JOIN department d ON d.department_id=w.department_id;
CREATE VIEW vw_treatment_detail AS
SELECT t.*,e.acuity,a.referral_id,r.patient_id,r.department_id,d.hospital_id,o.outcome_status,o.review_date,o.complication_flag,o.follow_up_required
FROM treatment t JOIN encounter e ON e.encounter_id=t.encounter_id JOIN appointment a ON a.appointment_id=e.appointment_id JOIN referral r ON r.referral_id=a.referral_id JOIN department d ON d.department_id=r.department_id LEFT JOIN treatment_outcome o ON o.treatment_id=t.treatment_id;
CREATE VIEW vw_doctor_accountability AS
SELECT dr.doctor_responsibility_id,dr.doctor_id,d.department_id,d.clinical_role_id,dr.responsibility_id,dr.accountability_type,dr.effective_date,r.responsibility_name,r.domain,r.expected_evidence
FROM doctor_responsibility dr JOIN doctor d ON d.doctor_id=dr.doctor_id JOIN responsibility r ON r.responsibility_id=dr.responsibility_id;
CREATE VIEW vw_waiting_list AS
SELECT w.waiting_list_snapshot_id,w.referral_id,w.date_dim_id,w.days_waiting,w.pathway_status,r.patient_id,r.department_id,d.hospital_id,r.priority
FROM waiting_list_snapshot w JOIN referral r ON r.referral_id=w.referral_id JOIN department d ON d.department_id=r.department_id;
"""
# SQL Server adaptation
import re
serverviews=re.sub(r'substr\(([^,]+),1,7\)',r'CONVERT(char(7),\1,126)',views)
serverviews=serverviews.replace('CAST(julianday(a.appointment_date)-julianday(r.referral_date) AS INTEGER)','DATEDIFF(day,r.referral_date,a.appointment_date)')
(ROOT/'03_views_sqlite.sql').write_text(views)
(ROOT/'03_views_sqlserver.sql').write_text('\nGO\n'.join(x.strip()+';' for x in serverviews.split(';') if x.strip())+'\nGO\n')
con.executescript(views)
# Data dictionary and relationship graph
with (ROOT/'data_dictionary.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['table','column','type','key','references','nullable'])
    for t,cols in schema.items():
        for n,typ,ref,nullable in cols:w.writerow([t,n,typ,'PK' if n==t+'_id' else 'FK' if ref else '',f'{ref}.{ref}_id' if ref else '',nullable or (t=='doctor_task' and n=='completed_date')])
with (ROOT/'relationships.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['parent_table','parent_key','child_table','child_key','cardinality'])
    for t,cols in schema.items():
        for n,typ,ref,nullable in cols:
            if ref:w.writerow([ref,ref+'_id',t,n,'one-to-many (or unique child for selected facts)'])
# Integrity and semantic consistency tests
tests={
 'foreign_key_violations':'SELECT COUNT(*) FROM pragma_foreign_key_check',
 'doctor_department_mismatch':'SELECT COUNT(*) FROM encounter e JOIN doctor d ON d.doctor_id=e.doctor_id JOIN appointment a ON a.appointment_id=e.appointment_id JOIN referral r ON r.referral_id=a.referral_id WHERE d.department_id<>r.department_id',
 'task_responsibility_mismatch':'SELECT COUNT(*) FROM doctor_task t JOIN doctor_responsibility d ON d.doctor_responsibility_id=t.doctor_responsibility_id WHERE t.doctor_id<>d.doctor_id',
 'admission_bed_ward_mismatch':'SELECT COUNT(*) FROM admission a JOIN bed b ON b.bed_id=a.bed_id WHERE a.ward_id<>b.ward_id',
 'bed_overlap':'SELECT COUNT(*) FROM admission a JOIN admission b ON a.bed_id=b.bed_id AND a.admission_id<b.admission_id AND a.admission_date<b.discharge_date AND b.admission_date<a.discharge_date',
 'capacity_mismatch':'SELECT COUNT(*) FROM bed_capacity_daily c JOIN ward w ON w.ward_id=c.ward_id WHERE c.staffed_beds+c.closed_beds<>w.licensed_beds OR c.occupied_beds>c.staffed_beds',
 'capacity_vs_admitted_bed_days':'SELECT ABS((SELECT SUM(occupied_beds) FROM bed_capacity_daily)-(SELECT SUM(length_of_stay_days) FROM admission))',
 'duplicate_doctor_month':'SELECT COUNT(*) FROM (SELECT doctor_id,report_month FROM vw_doctor_performance_monthly GROUP BY doctor_id,report_month HAVING COUNT(*)>1)',
 'doctor_view_encounter_reconciliation':'SELECT ABS((SELECT SUM(encounters) FROM vw_doctor_performance_monthly)-(SELECT COUNT(*) FROM encounter))',
 'doctor_view_treatment_reconciliation':'SELECT ABS((SELECT SUM(treatment_attempts) FROM vw_doctor_performance_monthly)-(SELECT COUNT(*) FROM treatment))',
 'doctor_view_task_reconciliation':'SELECT ABS((SELECT SUM(tasks_assigned) FROM vw_doctor_performance_monthly)-(SELECT COUNT(*) FROM doctor_task))',
 'waiting_snapshot_date_mismatch':'SELECT COUNT(*) FROM waiting_list_snapshot w JOIN referral r ON r.referral_id=w.referral_id JOIN date_dim d ON d.date_dim_id=w.date_dim_id WHERE w.days_waiting<>CAST(julianday(d.calendar_date)-julianday(r.referral_date) AS INTEGER)',
 'treatment_doctor_mismatch':'SELECT COUNT(*) FROM treatment t JOIN encounter e ON e.encounter_id=t.encounter_id WHERE t.doctor_id<>e.doctor_id',
 'supervisor_wrong_department':'SELECT COUNT(*) FROM doctor_supervision s JOIN doctor d ON d.doctor_id=s.doctor_id JOIN doctor p ON p.doctor_id=s.supervisor_doctor_id WHERE d.department_id<>p.department_id OR p.clinical_role_id<>1',
 'encounter_without_shift':"SELECT COUNT(*) FROM encounter e LEFT JOIN staff_shift s ON s.doctor_id=e.doctor_id AND s.shift_date=substr(e.arrival_time,1,10) WHERE s.staff_shift_id IS NULL",
 'waiting_after_appointment':"SELECT COUNT(*) FROM waiting_list_snapshot w JOIN date_dim d ON d.date_dim_id=w.date_dim_id JOIN appointment a ON a.referral_id=w.referral_id WHERE d.calendar_date>=a.appointment_date",
 'future_encounter':'SELECT COUNT(*) FROM encounter WHERE substr(arrival_time,1,10) > "2026-12-28"',
}
results={k:con.execute(v).fetchone()[0] for k,v in tests.items()}
assert all(v==0 for v in results.values()),results
assert con.execute('PRAGMA integrity_check').fetchone()[0]=='ok'
counts={t:con.execute(f'SELECT COUNT(*) FROM {t}').fetchone()[0] for t in schema}
summary={'tables':len(schema),'foreign_key_relationships':sum(1 for c in schema.values() for x in c if x[2]),'total_rows':sum(counts.values()),'row_counts':counts,'views':6,'integrity_check':'ok','zero_violation_tests':results,'date_range':[iso(BASE),iso(END)],'seed':8026,'synthetic':True}
(ROOT/'validation_report.json').write_text(json.dumps(summary,indent=2))
(ROOT/'04_validation_sqlite.sql').write_text('\n'.join(f'-- {k}\n{v};' for k,v in tests.items()))
with (ROOT/'table_counts.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['table','rows']);w.writerows(counts.items())
con.close()
print(json.dumps(summary,indent=2))
