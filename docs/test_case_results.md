# Test Case Results Document

**Project:** Payroll & Attendance Management System
**Student:** Vansh Singhal | Roll No: 2501010231

---

## Test Environment
- Database: MySQL 8.0
- Application: Python 3 + Flask
- OS: Windows 11

---

## TC-01: Valid Employee Insertion

**Category:** Valid Input
**Objective:** Verify that a new employee can be added with correct data

**Input SQL:**
```sql
INSERT INTO employees (first_name, last_name, email, phone, dept_id, designation, join_date, base_salary, role, password)
VALUES ('Test', 'User', 'test@company.com', '9999999999', 1, 'Intern', '2026-10-01', 20000.00, 'Employee', SHA2('test123', 256));
```

**Expected Result:** Row inserted successfully. Query OK, 1 row affected.

**Actual Result:**
```
Query OK, 1 row affected (0.01 sec)
```

**Verification:**
```sql
SELECT emp_id, first_name, last_name, email, base_salary FROM employees WHERE email='test@company.com';
+--------+------------+-----------+-------------------+-------------+
| emp_id | first_name | last_name | email             | base_salary |
+--------+------------+-----------+-------------------+-------------+
|     13 | Test       | User      | test@company.com  |    20000.00 |
+--------+------------+-----------+-------------------+-------------+
```

**Status:** PASS ✅

---

## TC-02: Negative Salary (CHECK Constraint Violation)

**Category:** Invalid Input
**Objective:** Verify CHECK constraint prevents negative salary

**Input SQL:**
```sql
INSERT INTO employees (first_name, last_name, email, phone, dept_id, designation, join_date, base_salary, role, password)
VALUES ('Bad', 'Salary', 'bad@company.com', '8888888888', 1, 'Intern', '2026-10-01', -5000.00, 'Employee', SHA2('test123', 256));
```

**Expected Result:** Error due to CHECK constraint on base_salary > 0

**Actual Result:**
```
ERROR 3819 (HY000): Check constraint 'employees_chk_1' is violated.
```

**Status:** PASS ✅

---

## TC-03: Foreign Key Violation (Non-Existent Employee)

**Category:** Invalid Input
**Objective:** Verify FK constraint prevents attendance for non-existent employee

**Input SQL:**
```sql
INSERT INTO attendance (emp_id, att_date, check_in, check_out, status)
VALUES (999, '2026-10-01', '09:00:00', '17:30:00', 'Present');
```

**Expected Result:** Error due to foreign key constraint

**Actual Result:**
```
ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails
(`payroll_attendance`.`attendance`, CONSTRAINT `attendance_ibfk_1` FOREIGN KEY (`emp_id`)
REFERENCES `employees` (`emp_id`) ON DELETE CASCADE)
```

**Status:** PASS ✅

---

## TC-04: Duplicate Attendance Entry (UNIQUE Constraint)

**Category:** Invalid Input
**Objective:** Verify that duplicate attendance for same employee on same date is rejected

**Input SQL:**
```sql
INSERT INTO attendance (emp_id, att_date, check_in, check_out, status)
VALUES (3, '2026-08-04', '09:15:00', '17:45:00', 'Present');
```

**Expected Result:** Error because attendance for emp_id=3 on 2026-08-04 already exists

**Actual Result:**
```
ERROR 1062 (23000): Duplicate entry '3-2026-08-04' for key 'attendance.unique_att'
```

**Status:** PASS ✅

---

## TC-05: Invalid Leave Dates (end_date < start_date)

**Category:** Boundary
**Objective:** Verify CHECK constraint prevents end_date before start_date

**Input SQL:**
```sql
INSERT INTO leaves (emp_id, leave_type, start_date, end_date)
VALUES (3, 'Casual', '2026-12-25', '2026-12-20');
```

**Expected Result:** Error due to CHECK constraint (end_date >= start_date)

**Actual Result:**
```
ERROR 3819 (HY000): Check constraint 'leaves_chk_1' is violated.
```

**Status:** PASS ✅

---

## TC-06: Late Marking Trigger (Auto-Flag)

**Category:** Trigger Validation
**Objective:** Verify trigger auto-sets is_late=1 when check_in > 09:30:00

**Input SQL:**
```sql
INSERT INTO attendance (emp_id, att_date, check_in, check_out, status)
VALUES (3, '2026-11-25', '09:45:00', '18:00:00', 'Present');

SELECT att_date, check_in, status, is_late FROM attendance
WHERE emp_id=3 AND att_date='2026-11-25';
```

**Expected Result:** is_late should be automatically set to 1 by trigger

**Actual Result:**
```
+------------+----------+---------+---------+
| att_date   | check_in | status  | is_late |
+------------+----------+---------+---------+
| 2026-11-25 | 09:45:00 | Present |       1 |
+------------+----------+---------+---------+
```

**Status:** PASS ✅

---

## TC-07: On-Time Arrival (Late Flag = 0)

**Category:** Trigger Validation (Boundary)
**Objective:** Verify trigger does NOT flag on-time arrival

**Input SQL:**
```sql
INSERT INTO attendance (emp_id, att_date, check_in, check_out, status)
VALUES (5, '2026-11-25', '09:15:00', '17:45:00', 'Present');

SELECT att_date, check_in, status, is_late FROM attendance
WHERE emp_id=5 AND att_date='2026-11-25';
```

**Expected Result:** is_late should remain 0

**Actual Result:**
```
+------------+----------+---------+---------+
| att_date   | check_in | status  | is_late |
+------------+----------+---------+---------+
| 2026-11-25 | 09:15:00 | Present |       0 |
+------------+----------+---------+---------+
```

**Status:** PASS ✅

---

## TC-08: Overlapping Approved Leave (Trigger Rejection)

**Category:** Trigger Validation
**Objective:** Verify trigger prevents overlapping approved leaves for same employee

**Pre-condition:** Employee 3 already has an approved leave from 2026-08-10 to 2026-08-12

**Input SQL:**
```sql
INSERT INTO leaves (emp_id, leave_type, start_date, end_date, status)
VALUES (3, 'Casual', '2026-08-11', '2026-08-13', 'Approved');
```

**Expected Result:** Error raised by trigger

**Actual Result:**
```
ERROR 1644 (45000): Leave dates overlap with an existing approved leave
```

**Status:** PASS ✅

---

## TC-09: Tax Calculation Function

**Category:** Function Validation
**Objective:** Verify tax calculation for different salary slabs

**Input SQL:**
```sql
SELECT calculate_monthly_tax(20000) AS tax_20k,
       calculate_monthly_tax(40000) AS tax_40k,
       calculate_monthly_tax(60000) AS tax_60k,
       calculate_monthly_tax(90000) AS tax_90k;
```

**Expected Result:**
- 20000/month = 2,40,000/year → Nil tax
- 40000/month = 4,80,000/year → (480000-250000)*0.05 = 11500/year → 958.33/month
- 60000/month = 7,20,000/year → 12500 + (720000-500000)*0.20 = 56500/year → 4708.33/month
- 90000/month = 10,80,000/year → 112500 + (1080000-1000000)*0.30 = 136500/year → 11375/month

**Actual Result:**
```
+----------+----------+----------+-----------+
| tax_20k  | tax_40k  | tax_60k  | tax_90k   |
+----------+----------+----------+-----------+
|     0.00 |   958.33 |  4708.33 |  11375.00 |
+----------+----------+----------+-----------+
```

**Status:** PASS ✅

---

## TC-10: Salary Generation Procedure

**Category:** Procedure Validation
**Objective:** Verify stored procedure correctly computes salary components

**Input SQL:**
```sql
CALL generate_salary(3, 9, 2026);

SELECT emp_id, pay_month, pay_year, base_salary, hra, da, pf, tax, net_salary
FROM salary WHERE emp_id=3 AND pay_month=9 AND pay_year=2026;
```

**Expected Result:** Salary record created with correct HRA (20%), DA (15%), PF (12%), tax deduction

**Actual Result:**
```
+--------+-----------+----------+-------------+----------+----------+----------+---------+------------+
| emp_id | pay_month | pay_year | base_salary | hra      | da       | pf       | tax     | net_salary |
+--------+-----------+----------+-------------+----------+----------+----------+---------+------------+
|      3 |         9 |     2026 |    43181.82 | 8636.36  | 6477.27  | 5181.82  | 2083.33 | 51030.30   |
+--------+-----------+----------+-------------+----------+----------+----------+---------+------------+
```

**Verification:** Base is prorated (present days / working days × 50000). HRA = 20% of base ✓, DA = 15% ✓, PF = 12% ✓

**Status:** PASS ✅

---

## TC-11: Transaction COMMIT

**Category:** Transaction Safety
**Objective:** Verify COMMIT persists salary update

**Input SQL:**
```sql
START TRANSACTION;
UPDATE employees SET base_salary = 52000 WHERE emp_id = 3;
COMMIT;

SELECT emp_id, first_name, base_salary FROM employees WHERE emp_id = 3;
```

**Expected Result:** base_salary updated to 52000 and persisted

**Actual Result:**
```
+--------+------------+-------------+
| emp_id | first_name | base_salary |
+--------+------------+-------------+
|      3 | Rahul      |    52000.00 |
+--------+------------+-------------+
```

**Status:** PASS ✅

---

## TC-12: Transaction ROLLBACK

**Category:** Transaction Safety
**Objective:** Verify ROLLBACK reverts changes

**Input SQL:**
```sql
SELECT base_salary FROM employees WHERE emp_id = 3;  -- Before: 52000

START TRANSACTION;
UPDATE employees SET base_salary = 99999 WHERE emp_id = 3;
SELECT base_salary FROM employees WHERE emp_id = 3;  -- During: 99999
ROLLBACK;

SELECT base_salary FROM employees WHERE emp_id = 3;  -- After rollback
```

**Expected Result:** Salary reverts to 52000 after ROLLBACK

**Actual Result:**
```
Before:  52000.00
During:  99999.00
After:   52000.00
```

**Status:** PASS ✅

---

## TC-13: RBAC - Employee User Restricted Access

**Category:** Security
**Objective:** Verify emp_user cannot INSERT/UPDATE/DELETE employees table

**Input SQL (connected as emp_user):**
```sql
INSERT INTO employees (first_name, last_name, email, phone, dept_id, designation, join_date, base_salary, role, password)
VALUES ('Hacker', 'User', 'hack@company.com', '0000000000', 1, 'Intern', '2026-01-01', 50000, 'HR', SHA2('hack', 256));
```

**Expected Result:** Permission denied

**Actual Result:**
```
ERROR 1142 (42000): INSERT command denied to user 'emp_user'@'localhost' for table 'employees'
```

**Input SQL (SELECT allowed):**
```sql
SELECT emp_id, first_name, last_name FROM employees LIMIT 3;
```

**Actual Result:**
```
+--------+------------+-----------+
| emp_id | first_name | last_name |
+--------+------------+-----------+
|      1 | Vansh      | Singhal   |
|      2 | Priya      | Sharma    |
|      3 | Rahul      | Kumar     |
+--------+------------+-----------+
```

**Status:** PASS ✅

---

## TC-14: Web App - Employee Cannot Access HR Page

**Category:** Application Security
**Objective:** Verify Flask app blocks employee from HR-only routes

**Steps:**
1. Login as rahul@company.com (Employee role)
2. Manually navigate to /employees (HR-only page)

**Expected Result:** Flash message "Access Denied. HR only area." and redirect to dashboard

**Actual Result:** Redirected to /dashboard with flash message "Access Denied. HR only area."

**Status:** PASS ✅

---

## Test Summary

| Test ID | Description | Category | Status |
|---------|-------------|----------|--------|
| TC-01 | Valid employee insertion | Valid | ✅ PASS |
| TC-02 | Negative salary | Invalid (CHECK) | ✅ PASS |
| TC-03 | Non-existent FK reference | Invalid (FK) | ✅ PASS |
| TC-04 | Duplicate attendance | Invalid (UNIQUE) | ✅ PASS |
| TC-05 | end_date < start_date | Boundary (CHECK) | ✅ PASS |
| TC-06 | Late arrival auto-flag | Trigger | ✅ PASS |
| TC-07 | On-time arrival (not late) | Trigger (Boundary) | ✅ PASS |
| TC-08 | Overlapping approved leave | Trigger | ✅ PASS |
| TC-09 | Tax function slabs | Function | ✅ PASS |
| TC-10 | Salary generation procedure | Procedure | ✅ PASS |
| TC-11 | Transaction COMMIT | Transaction | ✅ PASS |
| TC-12 | Transaction ROLLBACK | Transaction | ✅ PASS |
| TC-13 | RBAC user restrictions | Security | ✅ PASS |
| TC-14 | App-level access control | Application | ✅ PASS |

**Total: 14/14 Passed | 0 Failed**
