# HR-Attrition-Analysis

## 📊 HR Attrition & Workforce Analytics (MySQL)

An end-to-end SQL case study that explores employee attrition at a fictional company, **Nexora Technologies**: who is leaving, why they leave, what it costs, and which current employees are most likely to leave next.

> **Dataset disclosure:** This project uses synthetic employee data created for educational purposes. Nexora Technologies is a fictional organization.

---

## 🎯 Objective

To help the CHRO, department heads and the CFO understand attrition in 2024 and design targeted retention actions, using SQL to answer six business questions.

## ❓ Business Questions

| # | Question | Queries |
|---|---|---|
| BQ1 | Which departments and job roles have the highest attrition? | Q4, Q5 |
| BQ2 | At what tenure do people leave? | Q8 |
| BQ3 | Does overtime combined with low satisfaction drive attrition? | Q7 |
| BQ4 | Does pay below the band midpoint increase attrition? | Q9 |
| BQ5 | What does attrition cost, by department? | Q14 |
| BQ6 | Who is at risk now, and what is the exposure? | Q13, Q15 |

Additional analysis covers age and gender (Q6), promotion gap (Q10), commute distance (Q11), exit reasons (Q12) and monthly exits with a rolling average (Q16).

---

## 🛠️ Tools Used

* MySQL 8.0
* MySQL Workbench
* Microsoft Excel (used only to plot query results)
* Microsoft PowerPoint (final business report)

## 🗂️ Dataset

| Table | Description | Rows |
|---|---|---|
| `departments` | Department name and location | 6 |
| `employees` | One row per employee active in 2024: demographics, role, pay, engagement scores, attrition flag, hire and exit dates | 1,800 |
| `salary_bands` | Minimum and maximum monthly salary per job level | 5 |
| `exit_interviews` | Exit reason and "would recommend" answer for leavers | 250 |

**Relationships (foreign keys):**
* `employees.dept_id` → `departments.dept_id`
* `employees.job_level` → `salary_bands.job_level`
* `exit_interviews.emp_id` → `employees.emp_id`
* ![ER diagram](screenshots/er_diagram.png)

Snapshot date: 2024-12-31. Each employee has at most one exit interview in this data.

> Data files are not included in this repository.

---

## 🧹 Data Cleaning and Validation

| Issue | Records | Handling |
|---|---|---|
| Missing `job_satisfaction` | 18 | Replaced with 3 (the median) in `v_employee_features` |
| Leavers without an exit interview | 48 (16%) | Kept in the analysis; exit reasons use the 250 interviews |
| Monthly income outside the salary band | 137 (7.6%) | Reported for HR review, values not changed |
| Date and attrition flag conflicts | 0 | No fix needed |

Also validated: 1,800 unique employee IDs, no NULLs in critical columns, only Yes/No in the attrition flag, and row counts preserved after joins.

## 📐 Metric Definitions

| Metric | Calculation |
|---|---|
| Attrition rate | Leavers ÷ all employee records × 100 |
| Tenure | (Exit date, or 2024-12-31 for current staff, minus hire date) ÷ 365.25 |
| Compa-ratio | Monthly income ÷ ((band minimum + band maximum) ÷ 2) |
| Replacement cost | 6 × monthly income of each leaver |
| Risk score | Sum of six rule-based risk points |

**Risk score points:** overtime = Yes (+2), job satisfaction ≤ 2 (+2), 4+ years since last promotion (+1), compa-ratio below 0.90 (+1), age under 30 (+1), work-life balance ≤ 2 (+1). Bands: Low 0-2, Medium 3-4, High 5+.

> The risk score is a rule-based heuristic, not a predicted probability of resignation.

---

## 💡 Key Insights

* **Overall attrition:** 298 of 1,800 employees left in 2024 (16.56%).
* **Sales is the hotspot:** 21.69% attrition (100 of 461). Sales Representative alone is 24.02% (55 of 229).
* **The first year is critical:** 47.70% of employees with under 1 year of tenure left (83 of 174), falling to 0.62% at 10+ years. The first three years account for 218 of 298 leavers (about 73%).
* **Overtime with low satisfaction:** 40.44% attrition (55 of 136), about 4x the 9.52% of no-overtime, high-satisfaction staff.
* **Pay and promotion:** employees under 0.90 compa-ratio leave at 22.61% (85 of 376) versus 14.85% near the midpoint. Employees with 4+ years without promotion leave at 23.08% (75 of 325).
* **Commute:** employees living 21+ km away leave at 23.63%.
* **Exit reasons:** Work-Life Balance (26.80%), Better Salary (24.40%) and Career Growth (20.00%) are the top reasons.
* **Cost:** replacing the 298 leavers of 2024 costs an estimated 115,841,400. Sales (30.13%) and R&D (28.37%) account for 58.5% of it.
* **Risk score:** attrition rises from 10.89% (Low) to 22.89% (Medium) and 40.00% (High). 75 employees still active at 2024-12-31 are high-risk, with an estimated replacement-cost exposure of 27,678,000.

> These findings show association, not proven cause.

## ✅ Recommendations

| Action | Estimated impact | Success KPI |
|---|---|---|
| Retention plan for the 75 high-risk current employees | About 6 fewer exits, about 2.4M saved | Retention rate of the 75 high-risk employees |
| Cap overtime for staff with low satisfaction | About 15 fewer exits, about 6.4M saved | Overtime hours and attrition rate of the group |
| Correct pay for employees under 0.90 compa-ratio | About 15 fewer exits, about 4.9M saved | Share of employees within their salary band |
| First-year onboarding and mentoring programme | About 22 fewer exits, about 8.3M saved | First-year retention rate |

Impact = group size × (current attrition − benchmark attrition) × 50% of the gap closed × average replacement cost. These are scenario estimates, not guarantees, and the groups overlap, so the impacts should not be added.

---

## 🧱 Database Objects

* **Views:** `v_employee_features` (tenure, age, compa-ratio and bands), `v_employee_risk` (risk score)
* **Stored procedure:** `sp_high_risk_employees(p_dept, p_min_score)` lists current employees above a risk threshold
* **Index:** `idx_emp_dept_attrition` on `employees(dept_id, attrition)`. EXPLAIN changed from a full table scan (type = ALL, 1,800 rows) to an index lookup (type = ref, about 100 rows)
* **Foreign keys:** `fk_emp_dept`, `fk_emp_band`, `fk_exit_emp`

## 📁 Repository Structure

```
HR-Attrition-Analysis/
│
├── data/
│   ├── departments.csv
│   ├── employees.csv
│   ├── exit_interviews.csv
│   └── salary_bands.csv
│
├── sql/
│   └── HR_Attrition_Full_Script.sql
│
├── presentation/
│   ├── HR_Attrition.pptx
│   └── HR_Attrition.pdf
│
├── screenshots/
│   └── (ER diagram, query outputs, charts)
│
└── README.md
```

## ▶️ How to Run

1. Install MySQL 8.0 or later and MySQL Workbench.
2. Create the `hr_attrition` database and load the four tables (`departments`, `employees`, `salary_bands`, `exit_interviews`) from the CSV files in the `data/` folder (in Workbench: right-click the table, then Table Data Import Wizard).
3. Open `sql/HR_Attrition_Full_Script.sql` in MySQL Workbench.
4. Run the sections in order (A to H). Section F adds the foreign keys and should be run only once, because running it again gives a duplicate constraint error.
5. Run `SELECT COUNT(*)` on each table and check the counts against the dataset table above.

---

## ⚠️ Limitations

* Synthetic data from a single year (2024), so there is no multi-year trend.
* Findings show association, not proven cause (overtime and low satisfaction overlap).
* The risk score weights are rule-based and were checked on the same data, not on a holdout set.
* Exit reasons cover only 250 of 298 leavers.
* Replacement cost uses a flat 6 × monthly income rule, and the impact estimates assume 50% of the gap closes.

## 🚀 Future Scope

* Build an interactive Power BI dashboard on `v_employee_risk`.
* Fit the risk weights with logistic regression and test on a holdout set.
* Add multi-year data to track trends and seasonality.
* Pilot the recommended actions and compare attrition before and after.

## 📚 What I Learned

This project helped me improve my skills in SQL joins, CTEs and window functions, views and stored procedures, indexing with EXPLAIN, data validation, and turning query results into business recommendations.


