USE hr_attrition;

-- ===== A. Data understanding and preparation (Q1-Q3) =====
-- A1 
-- (a)
SELECT 
    'departments' AS table_name, COUNT(*) AS row_count
FROM
    departments 
UNION ALL SELECT 
    'employees', COUNT(*)
FROM
    employees 
UNION ALL SELECT 
    'exit_interviews', COUNT(*)
FROM
    exit_interviews 
UNION ALL SELECT 
    'salary_bands', COUNT(*)
FROM
    salary_bands;
    
SELECT COUNT(*) AS total_employees,
       SUM(attrition = 'Yes') AS leavers,
       ROUND(100.0 * SUM(attrition = 'Yes') / COUNT(*), 2) AS attrition_rate_pct
FROM employees;

-- ================================================================
-- Q2. Data validation checks
-- Write one query that returns a check name and a violation count for each of these: (1) attrition =
-- 'Yes' but exit_date is NULL; (2) attrition = 'No' but exit_date is present; (3) exit_date earlier
-- than hire_date; (4) missing job_satisfaction; (5) leavers without an exit interview; (6)
-- monthly_income outside the employee's salary band.
-- ================================================================
-- 2.1 
SELECT 'Attrition=Yes but exit_date is NULL' AS check_name, COUNT(*) AS violations
FROM employees
WHERE attrition = 'Yes' AND exit_date IS NULL
UNION ALL
SELECT 'Attrition=No but exit_date present', COUNT(*)
FROM employees
WHERE attrition = 'No' AND exit_date IS NOT NULL
UNION ALL
SELECT 'exit_date earlier than hire_date', COUNT(*)
FROM employees
WHERE exit_date < hire_date
UNION ALL
SELECT 'Missing job_satisfaction', COUNT(*)
FROM employees
WHERE job_satisfaction IS NULL
UNION ALL
SELECT 'Leavers without exit interview', COUNT(*)
FROM employees e
LEFT JOIN exit_interviews x ON e.emp_id = x.emp_id
WHERE e.attrition = 'Yes' AND x.emp_id IS NULL
UNION ALL
SELECT 'monthly_income outside salary band', COUNT(*)
FROM employees e
JOIN salary_bands sb ON e.job_level = sb.job_level
WHERE e.monthly_income < sb.band_min OR e.monthly_income > sb.band_max;

-- ================================================================
-- Q3. Feature view for analysis
-- Create a view v_employee_features that adds to each employee: dept_name, age_band (<30, 30-39,
-- 40-49, 50+), tenure_years, tenure_band (<1 yr, 1-3 yrs, 3-6 yrs, 6-10 yrs, 10+ yrs), compa_ratio
-- (rounded to 2 decimals) and compa_band (<0.90, 0.90-1.10, >1.10). Replace a missing job_satisfaction
-- with 3 (the median). Keep all other employee columns.
-- ================================================================
CREATE OR REPLACE VIEW v_employee_features AS
SELECT t.*,
       CASE WHEN t.age < 30 THEN '<30'
            WHEN t.age < 40 THEN '30-39'
            WHEN t.age < 50 THEN '40-49'
            ELSE '50+' END AS age_band,
       CASE WHEN t.tenure_years < 1  THEN '<1 yr'
            WHEN t.tenure_years < 3  THEN '1-3 yrs'
            WHEN t.tenure_years < 6  THEN '3-6 yrs'
            WHEN t.tenure_years < 10 THEN '6-10 yrs'
            ELSE '10+ yrs' END AS tenure_band,
       CASE WHEN t.compa_ratio < 0.90  THEN '<0.90'
            WHEN t.compa_ratio <= 1.10 THEN '0.90-1.10'
            ELSE '>1.10' END AS compa_band
FROM (
    SELECT e.emp_id, e.gender, e.age, e.marital_status, e.education,
           e.dept_id, d.dept_name, e.job_role, e.job_level,
           e.hire_date, e.exit_date, e.monthly_income, e.overtime,
           COALESCE(e.job_satisfaction, 3) AS job_satisfaction,
           e.work_life_balance, e.performance_rating,
           e.years_since_last_promotion, e.distance_from_home_km,
           e.training_hours_last_year, e.attrition,
           ROUND(DATEDIFF(COALESCE(e.exit_date, '2024-12-31'), e.hire_date) / 365.25, 2) AS tenure_years,
           ROUND(e.monthly_income / ((sb.band_min + sb.band_max) / 2), 2) AS compa_ratio
    FROM employees e
    LEFT JOIN departments  d  ON e.dept_id   = d.dept_id
    LEFT JOIN salary_bands sb ON e.job_level = sb.job_level
) t;

SELECT COUNT(*) AS employees_in_view FROM v_employee_features;

-- ===== B. Who is leaving (Q4-Q8) =====
-- ================================================================
-- Q4. Attrition by department
-- For each department show headcount, leavers and attrition rate %. Rank from highest to lowest rate.
-- ================================================================
SELECT dept_name,
       COUNT(*)                               AS headcount,
       SUM(attrition = 'Yes')                 AS leavers,
       ROUND(100 * AVG(attrition = 'Yes'), 2) AS attrition_rate_pct
FROM v_employee_features
GROUP BY dept_name
ORDER BY attrition_rate_pct DESC;


-- ================================================================
-- Q5. Highest-attrition job roles
-- Which 5 job roles have the highest attrition rate? Only consider roles with at least 30 employees.
-- ================================================================
SELECT job_role,
       dept_name,
       COUNT(*)                               AS headcount,
       SUM(attrition = 'Yes')                 AS leavers,
       ROUND(100 * AVG(attrition = 'Yes'), 2) AS attrition_rate_pct
FROM v_employee_features
GROUP BY job_role, dept_name
HAVING COUNT(*) >= 30
ORDER BY attrition_rate_pct DESC
LIMIT 5;


-- ================================================================
-- Q6. Age band and gender
-- Show the attrition rate by age band, with separate columns for male and female attrition rates.
-- ================================================================
SELECT age_band,
       COUNT(*)                                                                    AS headcount,
       ROUND(100 * AVG(attrition = 'Yes'), 2)                                      AS attrition_pct,
       ROUND(100 * AVG(CASE WHEN gender = 'Male'   THEN attrition = 'Yes' END), 2) AS male_attrition_pct,
       ROUND(100 * AVG(CASE WHEN gender = 'Female' THEN attrition = 'Yes' END), 2) AS female_attrition_pct
FROM v_employee_features
GROUP BY age_band
ORDER BY MIN(age);


-- ================================================================
-- Q7. Overtime × satisfaction
-- Compare attrition for employees who work overtime vs not, split by job satisfaction (Low = 1–2, High
-- = 3–4). Show headcount, leavers and attrition %.
-- ================================================================
SELECT overtime,
       CASE WHEN job_satisfaction <= 2 THEN 'Low' ELSE 'High' END AS satisfaction,
       COUNT(*)                               AS headcount,
       SUM(attrition = 'Yes')                 AS leavers,
       ROUND(100 * AVG(attrition = 'Yes'), 2) AS attrition_pct
FROM v_employee_features
GROUP BY overtime, satisfaction
ORDER BY overtime, satisfaction;


-- ================================================================
-- Q8. Tenure bands
-- At what point in their career at Nexora do people leave? Show headcount, leavers and attrition % by
-- tenure band (ordered from shortest to longest).
-- ================================================================
SELECT tenure_band,
       COUNT(*)                               AS headcount,
       SUM(attrition = 'Yes')                 AS leavers,
       ROUND(100 * AVG(attrition = 'Yes'), 2) AS attrition_pct
FROM v_employee_features
GROUP BY tenure_band
ORDER BY MIN(tenure_years);

-- ===== C. Why are they leaving (Q9-Q12) =====
-- ================================================================
-- Q9. Pay competitiveness
-- Does being paid below the band midpoint increase attrition? Show headcount and attrition % by compa
-- band, and the average compa-ratio of each band.
-- ================================================================
SELECT compa_band,
       COUNT(*)                               AS headcount,
       ROUND(AVG(compa_ratio), 2)             AS avg_compa_ratio,
       SUM(attrition = 'Yes')                 AS leavers,
       ROUND(100 * AVG(attrition = 'Yes'), 2) AS attrition_pct
FROM v_employee_features
GROUP BY compa_band
ORDER BY MIN(compa_ratio);


-- ================================================================
-- Q10. Promotion stagnation
-- Group employees by years since last promotion (0-1, 2-3, 4+) and show attrition % for each group.
-- ================================================================
SELECT CASE WHEN years_since_last_promotion <= 1 THEN '0-1'
            WHEN years_since_last_promotion <= 3 THEN '2-3'
            ELSE '4+' END AS promotion_gap,
       COUNT(*)                               AS headcount,
       SUM(attrition = 'Yes')                 AS leavers,
       ROUND(100 * AVG(attrition = 'Yes'), 2) AS attrition_pct
FROM v_employee_features
GROUP BY promotion_gap
ORDER BY MIN(years_since_last_promotion);


-- ================================================================
-- Q11. Commute distance
-- Group employees by distance from home (0-10 km, 11-20 km, 21+ km) and compare attrition %.
-- ================================================================
SELECT CASE WHEN distance_from_home_km <= 10 THEN '0-10 km'
            WHEN distance_from_home_km <= 20 THEN '11-20 km'
            ELSE '21+ km' END AS distance_band,
       COUNT(*)                               AS headcount,
       ROUND(100 * AVG(attrition = 'Yes'), 2) AS attrition_pct
FROM v_employee_features
GROUP BY distance_band
ORDER BY MIN(distance_from_home_km);


-- ================================================================
-- Q12. Exit reasons
-- (a) What are the exit reasons overall (count, % share, % who would recommend Nexora)? (b) What is
-- the single most common exit reason in each department?
-- ================================================================
-- 12 (a)
SELECT exit_reason,
       COUNT(*)                                         AS leavers,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_share,
       ROUND(100 * AVG(would_recommend = 'Yes'), 2)     AS would_recommend_pct
FROM exit_interviews
GROUP BY exit_reason
ORDER BY leavers DESC;

-- 12 (b)
WITH reasons AS (
    SELECT f.dept_name,
           x.exit_reason,
           COUNT(*) AS leavers,
           ROW_NUMBER() OVER (PARTITION BY f.dept_name ORDER BY COUNT(*) DESC) AS rn
    FROM exit_interviews x
    JOIN v_employee_features f ON x.emp_id = f.emp_id
    GROUP BY f.dept_name, x.exit_reason
)
SELECT dept_name,
       exit_reason AS top_exit_reason,
       leavers
FROM reasons
WHERE rn = 1
ORDER BY dept_name;

-- 12 (b)
WITH reasons AS (
    SELECT f.dept_name,
           x.exit_reason,
           COUNT(*) AS leavers,
           ROW_NUMBER() OVER (PARTITION BY f.dept_name ORDER BY COUNT(*) DESC) AS rn
    FROM exit_interviews x
    JOIN v_employee_features f ON x.emp_id = f.emp_id
    GROUP BY f.dept_name, x.exit_reason
)
SELECT dept_name,
       exit_reason AS top_exit_reason,
       leavers
FROM reasons
WHERE rn = 1
ORDER BY dept_name;


-- ===== D. Risk, cost and trend (Q13-Q16) =====

-- ================================================================
-- Q13. Build and validate a risk score
-- Create a view v_employee_risk that gives every employee a risk_score: overtime = Yes (+2),
-- job_satisfaction ≤ 2 (+2), years_since_last_promotion ≥ 4 (+1), compa_ratio < 0.90 (+1), age < 30
-- (+1), work_life_balance ≤ 2 (+1). Then validate the score: show headcount and attrition % for score
-- bands Low (0-2), Medium (3-4), High (5+).
-- ================================================================
CREATE OR REPLACE VIEW v_employee_risk AS
SELECT f.*,
       (f.overtime = 'Yes') * 2
     + (f.job_satisfaction <= 2) * 2
     + (f.years_since_last_promotion >= 4)
     + (f.compa_ratio < 0.90)
     + (f.age < 30)
     + (f.work_life_balance <= 2) AS risk_score
FROM v_employee_features f;
SELECT CASE WHEN risk_score <= 2 THEN 'Low (0-2)'
            WHEN risk_score <= 4 THEN 'Medium (3-4)'
            ELSE 'High (5+)' END AS risk_band,
       COUNT(*)                               AS headcount,
       SUM(attrition = 'Yes')                 AS leavers,
       ROUND(100 * AVG(attrition = 'Yes'), 2) AS attrition_pct
FROM v_employee_risk
GROUP BY risk_band
ORDER BY MIN(risk_score);


-- ================================================================
-- Q14. Cost of attrition
-- Using the replacement-cost rule (6 × monthly income), calculate for each department: leavers, total
-- replacement cost, average cost per leaver and the department's share of total cost.
-- ================================================================
SELECT dept_name,
       COUNT(*)                                          AS leavers,
       SUM(6 * monthly_income)                           AS replacement_cost,
       ROUND(AVG(6 * monthly_income), 0)                 AS avg_cost_per_leaver,
       ROUND(100 * SUM(6 * monthly_income)
             / SUM(SUM(6 * monthly_income)) OVER (), 2)  AS share_of_total_cost_pct
FROM v_employee_features
WHERE attrition = 'Yes'
GROUP BY dept_name
ORDER BY replacement_cost DESC;


-- ================================================================
-- Q15. Current high-risk employees
-- Among current employees (attrition = 'No'), how many have a risk score of 5 or more in each
-- department? Show active headcount, high-risk count, high-risk % and the replacement-cost exposure (6
-- × monthly income of the high-risk group).
-- ================================================================
SELECT dept_name,
       COUNT(*)                                                                 AS active_employees,
       SUM(risk_score >= 5)                                                     AS high_risk_employees,
       ROUND(100 * AVG(risk_score >= 5), 2)                                     AS high_risk_pct,
       COALESCE(SUM(CASE WHEN risk_score >= 5 THEN 6 * monthly_income END), 0)  AS replacement_cost_exposure
FROM v_employee_risk
WHERE attrition = 'No'
GROUP BY dept_name
ORDER BY high_risk_employees DESC;


-- ================================================================
-- Q16. Monthly exits with rolling average
-- Show the number of exits per month in 2024 and a 3-month rolling average. Which months were the
-- worst?
-- ================================================================
WITH monthly AS (
    SELECT DATE_FORMAT(exit_date, '%Y-%m') AS exit_month,
           COUNT(*)                        AS exits
    FROM employees
    WHERE exit_date BETWEEN '2024-01-01' AND '2024-12-31'
    GROUP BY DATE_FORMAT(exit_date, '%Y-%m')
)
SELECT exit_month,
       exits,
       ROUND(AVG(exits) OVER (ORDER BY exit_month
                              ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS rolling_3m_avg
FROM monthly
ORDER BY exit_month;

-- ===== E. Database objects and performance (Q17-Q18) =====

-- ================================================================
-- Q17. Stored procedure: high-risk list
-- Create a stored procedure sp_high_risk_employees(IN p_dept VARCHAR(50), IN p_min_score INT) that
-- lists current employees (attrition = 'No') in the given department with risk_score ≥ p_min_score,
-- highest score first. Call it for 'Sales' and a minimum score of 5.
-- ================================================================
DROP PROCEDURE IF EXISTS sp_high_risk_employees;

DELIMITER //

CREATE PROCEDURE sp_high_risk_employees(IN p_dept VARCHAR(50), IN p_min_score INT)
BEGIN
    SELECT emp_id,
           dept_name,
           job_role,
           age,
           monthly_income,
           overtime,
           job_satisfaction,
           work_life_balance,
           years_since_last_promotion,
           compa_ratio,
           risk_score
    FROM v_employee_risk
    WHERE attrition = 'No'
      AND dept_name = p_dept
      AND risk_score >= p_min_score
    ORDER BY risk_score DESC, monthly_income DESC;
END //

DELIMITER ;
CALL sp_high_risk_employees('Sales', 5);

-- ================================================================
-- Q18. Index and EXPLAIN
-- HR dashboards constantly filter employees by department and attrition. (a) Run EXPLAIN for SELECT
-- COUNT(*) FROM employees WHERE dept_id = 1 AND attrition = 'Yes'. (b) Create a composite index on
-- employees(dept_id, attrition). (c) Run EXPLAIN again and describe what changed.
-- ================================================================
-- (a) Before Index
EXPLAIN SELECT COUNT(*) FROM employees WHERE dept_id = 1 AND attrition = 'Yes';
-- (b) Composite index 
CREATE INDEX idx_emp_dept_attrition ON employees(dept_id, attrition);
-- (c) After Index 
EXPLAIN SELECT COUNT(*) FROM employees WHERE dept_id = 1 AND attrition = 'Yes';


-- ===== F. Foreign keys (used for the ER diagram) =====
-- Run once only; re-running gives a duplicate constraint error
ALTER TABLE employees
  ADD CONSTRAINT fk_emp_dept FOREIGN KEY (dept_id) REFERENCES departments(dept_id);

ALTER TABLE employees
  ADD CONSTRAINT fk_emp_band FOREIGN KEY (job_level) REFERENCES salary_bands(job_level);

ALTER TABLE exit_interviews
  ADD CONSTRAINT fk_exit_emp FOREIGN KEY (emp_id) REFERENCES employees(emp_id);


-- ===== G. Recommendation impact query (Slide 10) =====
-- Assumption: 50% of the gap to the benchmark group is closed
WITH r AS (
  SELECT
    AVG(CASE WHEN risk_score >= 5 THEN attrition = 'Yes' END) AS high_rate,
    AVG(CASE WHEN risk_score BETWEEN 3 AND 4 THEN attrition = 'Yes' END) AS med_rate
  FROM v_employee_risk
),
g AS (
  SELECT 'R1 Retention plan: current high-risk staff' AS action,
         COUNT(*) AS group_size,
         (SELECT high_rate FROM r) AS current_rate,
         (SELECT med_rate FROM r) AS target_rate,
         AVG(6 * monthly_income) AS avg_cost
  FROM v_employee_risk
  WHERE attrition = 'No' AND risk_score >= 5
  UNION ALL
  SELECT 'R2 Overtime cap: overtime + low satisfaction',
         COUNT(*),
         AVG(attrition = 'Yes'),
         (SELECT AVG(attrition = 'Yes') FROM v_employee_features
          WHERE overtime = 'No' AND job_satisfaction <= 2),
         AVG(CASE WHEN attrition = 'Yes' THEN 6 * monthly_income END)
  FROM v_employee_features
  WHERE overtime = 'Yes' AND job_satisfaction <= 2
  UNION ALL
  SELECT 'R3 Pay correction: compa-ratio < 0.90',
         COUNT(*),
         AVG(attrition = 'Yes'),
         (SELECT AVG(attrition = 'Yes') FROM v_employee_features
          WHERE compa_band = '0.90-1.10'),
         AVG(CASE WHEN attrition = 'Yes' THEN 6 * monthly_income END)
  FROM v_employee_features
  WHERE compa_band = '<0.90'
  UNION ALL
  SELECT 'R4 Onboarding: tenure under 1 year',
         COUNT(*),
         AVG(attrition = 'Yes'),
         (SELECT AVG(attrition = 'Yes') FROM v_employee_features
          WHERE tenure_band = '1-3 yrs'),
         AVG(CASE WHEN attrition = 'Yes' THEN 6 * monthly_income END)
  FROM v_employee_features
  WHERE tenure_band = '<1 yr'
)
SELECT action, group_size,
       ROUND(100 * current_rate, 2) AS current_rate_pct,
       ROUND(100 * target_rate, 2) AS target_rate_pct,
       ROUND(group_size * (current_rate - target_rate) * 0.5, 1) AS exits_avoided,
       ROUND(group_size * (current_rate - target_rate) * 0.5 * avg_cost, 0) AS est_saving
FROM g;