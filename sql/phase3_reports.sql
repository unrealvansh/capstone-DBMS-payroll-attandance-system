USE payroll_attendance;

SELECT e.emp_id,
       CONCAT(e.first_name, ' ', e.last_name) AS employee_name,
       SUM(CASE WHEN a.status = 'Present' THEN 1 ELSE 0 END) AS present_days,
       SUM(CASE WHEN a.status = 'Absent' THEN 1 ELSE 0 END) AS absent_days,
       SUM(CASE WHEN a.status = 'Half-Day' THEN 1 ELSE 0 END) AS halfday_count,
       SUM(CASE WHEN a.is_late = 1 THEN 1 ELSE 0 END) AS late_count,
       COUNT(a.att_id) AS total_working_days
FROM employees e
LEFT JOIN attendance a ON e.emp_id = a.emp_id
    AND MONTH(a.att_date) = 9 AND YEAR(a.att_date) = 2026
GROUP BY e.emp_id, e.first_name, e.last_name
ORDER BY e.emp_id;

SELECT s.salary_id,
       CONCAT(e.first_name, ' ', e.last_name) AS employee_name,
       e.designation, d.dept_name,
       s.pay_month, s.pay_year,
       s.base_salary, s.hra, s.da,
       (s.base_salary + s.hra + s.da) AS gross_salary,
       s.pf, s.tax,
       (s.pf + s.tax) AS total_deductions,
       s.net_salary
FROM salary s
JOIN employees e ON s.emp_id = e.emp_id
JOIN departments d ON e.dept_id = d.dept_id
WHERE s.emp_id = 3 AND s.pay_month = 9 AND s.pay_year = 2026;

SELECT a.att_date,
       CONCAT(e.first_name, ' ', e.last_name) AS employee_name,
       e.designation,
       a.check_in,
       TIMEDIFF(a.check_in, '09:30:00') AS late_by
FROM attendance a
JOIN employees e ON a.emp_id = e.emp_id
WHERE a.is_late = 1
    AND MONTH(a.att_date) = 9 AND YEAR(a.att_date) = 2026
ORDER BY a.att_date, a.check_in DESC;

EXPLAIN SELECT e.emp_id, CONCAT(e.first_name, ' ', e.last_name) AS name,
       COUNT(*) AS present_days
FROM employees e
JOIN attendance a ON e.emp_id = a.emp_id
WHERE a.status = 'Present' AND MONTH(a.att_date) = 9 AND YEAR(a.att_date) = 2026
GROUP BY e.emp_id;

CREATE INDEX idx_att_emp_date ON attendance(emp_id, att_date);
CREATE INDEX idx_att_status ON attendance(status);
CREATE INDEX idx_att_late ON attendance(is_late);
CREATE INDEX idx_sal_emp_month ON salary(emp_id, pay_month, pay_year);
CREATE INDEX idx_leave_emp ON leaves(emp_id, status);

EXPLAIN SELECT e.emp_id, CONCAT(e.first_name, ' ', e.last_name) AS name,
       COUNT(*) AS present_days
FROM employees e
JOIN attendance a ON e.emp_id = a.emp_id
WHERE a.status = 'Present' AND MONTH(a.att_date) = 9 AND YEAR(a.att_date) = 2026
GROUP BY e.emp_id;
