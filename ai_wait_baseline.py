"""Educational delay baseline only; not a clinical or NHS decision system."""
import sqlite3,csv,json,statistics
from pathlib import Path
from collections import defaultdict
root=Path(__file__).resolve().parent
db=sqlite3.connect(root/'Healthcare_Analytics.sqlite')
q="""
SELECT referral_id,department_id,hospital_id,priority,referral_date,appointment_date,referral_to_appointment_days
FROM vw_patient_pathway
WHERE appointment_status='Completed' AND referral_to_appointment_days IS NOT NULL
"""
r=db.execute(q).fetchall()
# Temporal split with labels available at training cutoff; incomplete/open pathways excluded.
train=[x for x in r if x[5]<'2026-01-01']
test=[x for x in r if '2026-01-01'<=x[4]<'2026-07-01']
g=defaultdict(list)
for x in train:g[(x[1],x[3])].append(x[6])
default=statistics.median(x[6] for x in train)
med={k:statistics.median(v) for k,v in g.items()}
def pred(x):return med.get((x[1],x[3]),default)
metrics={'model':'historical median by department and priority','train_n':len(train),'test_n':len(test),'global_median_baseline_MAE_days':round(statistics.mean(abs(x[6]-default) for x in test),2),'segment_median_MAE_days':round(statistics.mean(abs(x[6]-pred(x)) for x in test),2),'training_outcomes_before':'2026-01-01','test_referrals_from':'2026-01-01','test_referrals_until_exclusive':'2026-07-01','limitations':'Synthetic data; attended appointments only; censored/open/refused pathways excluded; not for real scheduling or clinical decisions.'}
with (root/'ai_delay_training_and_test.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['referral_id','department_id','hospital_id','priority','referral_date','actual_appointment_date_label_only','actual_wait_days_label','split','prediction_days_test_only'])
    for x in train:w.writerow([*x,'train',''])
    for x in test:w.writerow([*x,'test',pred(x)])
(root/'ai_baseline_metrics.json').write_text(json.dumps(metrics,indent=2))
print(metrics)
