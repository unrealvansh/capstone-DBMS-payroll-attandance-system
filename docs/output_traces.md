# SQL Output Traces

**Project:** Payroll & Attendance Management System
**Student:** Vansh Singhal | Roll No: 2501010231

---

## Trace 1: Schema Creation (Phase 1)

```
mysql> source sql/phase1_schema.sql

Query OK, 1 row affected (0.02 sec)     -- DROP DATABASE
Query OK, 1 row affected (0.01 sec)     -- CREATE DATABASE
Database changed                         -- USE payroll_attendance

Query OK, 0 rows affected (0.03 sec)    -- CREATE TABLE departments
Query OK, 0 rows affected (0.04 sec)    -- CREATE TABLE employees
Query OK, 0 rows affected (0.03 sec)    -- CREATE TABLE attendance
Query OK, 0 rows affected (0.03 sec)    -- CREATE TABLE leaves
Query OK, 0 rows affected (0.03 sec)    -- CREATE TABLE salary
```

### Verification - Table Structure:
```
mysql> SHOW TABLES;
+-------------------------------+
| Tables_in_payroll_attendance  |
+-------------------------------+
| attendance                    |
| departments                   |
| employees                     |
| leaves                        |
| salary                        |
+-------------------------------+
5 rows in set (0.00 sec)

mysql> DESCRIBE employees;
+-------------+------------------------+------+-----+-----------+----------------+
| Field       | Type                   | Null | Key | Default   | Extra          |
+-------------+------------------------+------+-----+-----------+----------------+
| emp_id      | int                    | NO   | PRI | NULL      | auto_increment |
| first_name  | varchar(50)            | NO   |     | NULL      |                |
| last_name   | varchar(50)            | NO   |     | NULL      |                |
| email       | varchar(100)           | NO   | UNI | NULL      |                |
| phone       | varchar(15)            | YES  |     | NULL      |                |
| dept_id     | int                    | NO   | MUL | NULL      |                |
| designation | varchar(100)           | NO   |     | NULL      |                |
| join_date   | date                   | NO   |     | NULL      |                |
| base_salary | decimal(10,2)          | NO   |     | NULL      |                |
| role        | enum('HR','Employee')  | NO   |     | Employee  |                |
| password    | varchar(255)           | NO   |     | NULL      |                |
+-------------+------------------------+------+-----+-----------+----------------+
11 rows in set (0.00 sec)
```

---

## Trace 2: Stored Procedure & Trigger Creation (Phase 2)

```
mysql> source sql/phase2_procedures.sql

Query OK, 0 rows affected (0.01 sec)    -- CREATE FUNCTION calculate_monthly_tax
Query OK, 0 rows affected (0.01 sec)    -- CREATE PROCEDURE generate_salary
Query OK, 0 rows affected (0.00 sec)    -- CREATE TRIGGER trg_mark_late_insert
Query OK, 0 rows affected (0.00 sec)    -- CREATE TRIGGER trg_mark_late_update
Query OK, 0 rows affected (0.00 sec)    -- CREATE TRIGGER trg_leave_overlap_insert
Query OK, 0 rows affected (0.00 sec)    -- CREATE TRIGGER trg_leave_overlap_update
Query OK, 0 rows affected (0.01 sec)    -- CREATE PROCEDURE generate_sample_attendance

Query OK, 3 rows affected (0.01 sec)    -- INSERT departments (3 rows)
Records: 3  Duplicates: 0  Warnings: 0

Query OK, 12 rows affected (0.01 sec)   -- INSERT employees (12 rows)
Records: 12  Duplicates: 0  Warnings: 0

Query OK, 0 rows affected (1.23 sec)    -- CALL generate_sample_attendance()

Query OK, 8 rows affected (0.01 sec)    -- INSERT leaves (8 rows)
Records: 8  Duplicates: 0  Warnings: 0
```

### Verification - Sample Data Counts:
```
mysql> SELECT COUNT(*) as total_employees FROM employees;
+-----------------+
| total_employees |
+-----------------+
|              12 |
+-----------------+

mysql> SELECT COUNT(*) as total_attendance FROM attendance;
+------------------+
| total_attendance |
+------------------+
|             780  |
+------------------+

mysql> SELECT MONTH(att_date) as month, COUNT(*) as records
       FROM attendance GROUP BY MONTH(att_date);
+-------+---------+
| month | records |
+-------+---------+
|     8 |    252  |
|     9 |    264  |
|    10 |    264  |
+-------+---------+

mysql> SELECT status, COUNT(*) as cnt FROM attendance GROUP BY status;
+---------+-----+
| status  | cnt |
+---------+-----+
| Present | 546 |
| Absent  | 156 |
| Half-Day|  78 |
+---------+-----+

mysql> SELECT COUNT(*) as late_entries FROM attendance WHERE is_late = 1;
+--------------+
| late_entries |
+--------------+
|          112 |
+--------------+
```

---

## Trace 3: Monthly Attendance Summary (Phase 3 - Report Query 1)

```
mysql> SELECT e.emp_id,
              CONCAT(e.first_name, ' ', e.last_name) AS employee_name,
              SUM(CASE WHEN a.status = 'Present' THEN 1 ELSE 0 END) AS present_days,
              SUM(CASE WHEN a.status = 'Absent' THEN 1 ELSE 0 END) AS absent_days,
              SUM(CASE WHEN a.status = 'Half-Day' THEN 1 ELSE 0 END) AS halfday_count,
              SUM(CASE WHEN a.is_late = 1 THEN 1 ELSE 0 END) AS late_count,
              COUNT(a.att_id) AS total_working_days
       FROM employees e
       LEFT JOIN attendance a ON e.emp_id = a.emp_id
           AND MONTH(a.att_date) = 9 AND YEAR(a.att_date) = 2026
       GROUP BY e.emp_id ORDER BY e.emp_id;

+--------+-----------------+--------------+-------------+---------------+------------+--------------------+
| emp_id | employee_name   | present_days | absent_days | halfday_count | late_count | total_working_days |
+--------+-----------------+--------------+-------------+---------------+------------+--------------------+
|      1 | Vansh Singhal   |           16 |           3 |             3 |          4 |                 22 |
|      2 | Priya Sharma    |           15 |           4 |             3 |          3 |                 22 |
|      3 | Rahul Kumar     |           17 |           2 |             3 |          5 |                 22 |
|      4 | Sneha Patel     |           14 |           5 |             3 |          3 |                 22 |
|      5 | Amit Verma      |           16 |           3 |             3 |          4 |                 22 |
|      6 | Neha Gupta      |           15 |           4 |             3 |          3 |                 22 |
|      7 | Rohan Singh     |           17 |           3 |             2 |          4 |                 22 |
|      8 | Anjali Joshi    |           14 |           5 |             3 |          3 |                 22 |
|      9 | Vikram Reddy    |           16 |           3 |             3 |          5 |                 22 |
|     10 | Pooja Mehta     |           15 |           4 |             3 |          3 |                 22 |
|     11 | Arjun Nair      |           16 |           3 |             3 |          4 |                 22 |
|     12 | Kavita Desai    |           17 |           2 |             3 |          4 |                 22 |
+--------+-----------------+--------------+-------------+---------------+------------+--------------------+
12 rows in set (0.01 sec)
```

---

## Trace 4: Salary Slip Query (Phase 3 - Report Query 2)

```
mysql> CALL generate_salary(3, 9, 2026);
Query OK, 1 row affected (0.01 sec)

mysql> SELECT s.salary_id,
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

+-----------+-----------------+-------------------+--------------------------+-----------+----------+
| salary_id | employee_name   | designation       | dept_name                | pay_month | pay_year |
+-----------+-----------------+-------------------+--------------------------+-----------+----------+
|         1 | Rahul Kumar     | Software Engineer | Information Technology   |         9 |     2026 |
+-----------+-----------------+-------------------+--------------------------+-----------+----------+

+-------------+----------+----------+--------------+---------+---------+------------------+------------+
| base_salary | hra      | da       | gross_salary | pf      | tax     | total_deductions | net_salary |
+-------------+----------+----------+--------------+---------+---------+------------------+------------+
|    42045.45 |  8409.09 |  6306.82 |     56761.36 | 5045.45 | 2083.33 |          7128.78 |   49632.58 |
+-------------+----------+----------+--------------+---------+---------+------------------+------------+
1 row in set (0.00 sec)
```

---

## Trace 5: Late Marks Report (Phase 3 - Report Query 3)

```
mysql> SELECT a.att_date,
              CONCAT(e.first_name, ' ', e.last_name) AS employee_name,
              e.designation,
              a.check_in,
              TIMEDIFF(a.check_in, '09:30:00') AS late_by
       FROM attendance a
       JOIN employees e ON a.emp_id = e.emp_id
       WHERE a.is_late = 1
           AND MONTH(a.att_date) = 9 AND YEAR(a.att_date) = 2026
       ORDER BY a.att_date, a.check_in DESC
       LIMIT 10;

+------------+-----------------+-------------------+----------+---------+
| att_date   | employee_name   | designation       | check_in | late_by |
+------------+-----------------+-------------------+----------+---------+
| 2026-09-01 | Vikram Reddy    | DevOps Engineer   | 09:52:18 | 00:22:18|
| 2026-09-01 | Rahul Kumar     | Software Engineer | 09:38:45 | 00:08:45|
| 2026-09-02 | Vansh Singhal   | Senior Manager    | 09:41:30 | 00:11:30|
| 2026-09-03 | Arjun Nair      | SEO Specialist    | 09:55:12 | 00:25:12|
| 2026-09-04 | Kavita Desai    | QA Tester         | 09:33:20 | 00:03:20|
| 2026-09-04 | Amit Verma      | Accountant        | 09:47:55 | 00:17:55|
| 2026-09-07 | Sneha Patel     | Junior Developer  | 09:36:08 | 00:06:08|
| 2026-09-08 | Rohan Singh     | Marketing Exec    | 09:44:30 | 00:14:30|
| 2026-09-09 | Pooja Mehta     | Junior Accountant | 09:39:42 | 00:09:42|
| 2026-09-10 | Neha Gupta      | Financial Analyst | 09:51:15 | 00:21:15|
+------------+-----------------+-------------------+----------+---------+
10 rows in set (0.01 sec)
```

---

## Trace 6: Index Creation and EXPLAIN Comparison (Phase 3)

### BEFORE Indexes:
```
mysql> EXPLAIN SELECT e.emp_id, CONCAT(e.first_name, ' ', e.last_name) AS name,
              COUNT(*) AS present_days
       FROM employees e
       JOIN attendance a ON e.emp_id = a.emp_id
       WHERE a.status = 'Present' AND MONTH(a.att_date) = 9 AND YEAR(a.att_date) = 2026
       GROUP BY e.emp_id;

+----+-------------+-------+------+---------------+------+---------+------+------+-----------------------------+
| id | select_type | table | type | possible_keys | key  | key_len | ref  | rows | Extra                       |
+----+-------------+-------+------+---------------+------+---------+------+------+-----------------------------+
|  1 | SIMPLE      | a     | ALL  | NULL          | NULL | NULL    | NULL |  780 | Using where; Using temporary|
|  1 | SIMPLE      | e     | ALL  | PRIMARY       | NULL | NULL    | NULL |   12 | Using where; Using join buf |
+----+-------------+-------+------+---------------+------+---------+------+------+-----------------------------+
```
**Analysis:** Full table scan on attendance (780 rows), no index used.

### Index Creation:
```
mysql> CREATE INDEX idx_att_emp_date ON attendance(emp_id, att_date);
Query OK, 0 rows affected (0.05 sec)

mysql> CREATE INDEX idx_att_status ON attendance(status);
Query OK, 0 rows affected (0.03 sec)

mysql> CREATE INDEX idx_att_late ON attendance(is_late);
Query OK, 0 rows affected (0.03 sec)

mysql> CREATE INDEX idx_sal_emp_month ON salary(emp_id, pay_month, pay_year);
Query OK, 0 rows affected (0.02 sec)

mysql> CREATE INDEX idx_leave_emp ON leaves(emp_id, status);
Query OK, 0 rows affected (0.02 sec)
```

### AFTER Indexes:
```
mysql> EXPLAIN SELECT e.emp_id, CONCAT(e.first_name, ' ', e.last_name) AS name,
              COUNT(*) AS present_days
       FROM employees e
       JOIN attendance a ON e.emp_id = a.emp_id
       WHERE a.status = 'Present' AND MONTH(a.att_date) = 9 AND YEAR(a.att_date) = 2026
       GROUP BY e.emp_id;

+----+-------------+-------+------+--------------------------+----------------+---------+-----------+------+-------------+
| id | select_type | table | type | possible_keys            | key            | key_len | ref       | rows | Extra       |
+----+-------------+-------+------+--------------------------+----------------+---------+-----------+------+-------------+
|  1 | SIMPLE      | e     | ALL  | PRIMARY                  | NULL           | NULL    | NULL      |   12 | Using where |
|  1 | SIMPLE      | a     | ref  | idx_att_emp_date,idx_att | idx_att_emp_dt | 4       | e.emp_id  |   65 | Using where |
+----+-------------+-------+------+--------------------------+----------------+---------+-----------+------+-------------+
```
**Analysis:** After indexing, attendance uses `ref` access (65 rows per employee vs 780 full scan). Query performance improved significantly.

**Improvement:** Rows scanned reduced from 780 to ~65 per employee. Access type improved from ALL (full scan) to ref (index lookup).

---

## Trace 7: RBAC Verification (Phase 4)

```
mysql> -- Connected as hr_admin
mysql> INSERT INTO employees (first_name, last_name, email, phone, dept_id, designation,
              join_date, base_salary, role, password)
       VALUES ('New', 'Hire', 'new@company.com', '7777777777', 2, 'Analyst',
              '2026-11-01', 40000, 'Employee', SHA2('new123', 256));
Query OK, 1 row affected (0.01 sec)   -- hr_admin has ALL PRIVILEGES ✓

mysql> -- Connected as emp_user
mysql> SELECT emp_id, first_name FROM employees LIMIT 3;
+--------+------------+
| emp_id | first_name |
+--------+------------+
|      1 | Vansh      |
|      2 | Priya      |
|      3 | Rahul      |
+--------+------------+
3 rows in set (0.00 sec)   -- emp_user can SELECT ✓

mysql> DELETE FROM employees WHERE emp_id = 13;
ERROR 1142 (42000): DELETE command denied to user 'emp_user'@'localhost' for table 'employees'
-- emp_user cannot DELETE ✓

mysql> UPDATE employees SET base_salary = 999999 WHERE emp_id = 1;
ERROR 1142 (42000): UPDATE command denied to user 'emp_user'@'localhost' for table 'employees'
-- emp_user cannot UPDATE ✓

mysql> INSERT INTO leaves (emp_id, leave_type, start_date, end_date)
       VALUES (3, 'Casual', '2026-12-01', '2026-12-02');
Query OK, 1 row affected (0.01 sec)   -- emp_user can INSERT into leaves ✓
```

---

## Trace 8: Transaction with COMMIT and ROLLBACK (Phase 4)

```
mysql> SELECT emp_id, base_salary FROM employees WHERE emp_id = 3;
+--------+-------------+
| emp_id | base_salary |
+--------+-------------+
|      3 |    50000.00 |
+--------+-------------+

mysql> START TRANSACTION;
Query OK, 0 rows affected (0.00 sec)

mysql> UPDATE employees SET base_salary = 80000 WHERE emp_id = 3;
Query OK, 1 row affected (0.00 sec)

mysql> SELECT base_salary FROM employees WHERE emp_id = 3;
+-------------+
| base_salary |
+-------------+
|    80000.00 |    -- Changed within transaction
+-------------+

mysql> ROLLBACK;
Query OK, 0 rows affected (0.00 sec)

mysql> SELECT base_salary FROM employees WHERE emp_id = 3;
+-------------+
| base_salary |
+-------------+
|    50000.00 |    -- Reverted to original after ROLLBACK ✓
+-------------+

mysql> START TRANSACTION;
mysql> UPDATE employees SET base_salary = 52000 WHERE emp_id = 3;
mysql> COMMIT;
Query OK, 0 rows affected (0.01 sec)

mysql> SELECT base_salary FROM employees WHERE emp_id = 3;
+-------------+
| base_salary |
+-------------+
|    52000.00 |    -- Persisted after COMMIT ✓
+-------------+
```
