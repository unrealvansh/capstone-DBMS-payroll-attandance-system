USE payroll_attendance;

DROP USER IF EXISTS 'hr_admin'@'localhost';
DROP USER IF EXISTS 'emp_user'@'localhost';

CREATE USER 'hr_admin'@'localhost' IDENTIFIED BY 'hrpass123';
CREATE USER 'emp_user'@'localhost' IDENTIFIED BY 'emppass123';

GRANT ALL PRIVILEGES ON payroll_attendance.* TO 'hr_admin'@'localhost';

GRANT SELECT ON payroll_attendance.employees TO 'emp_user'@'localhost';
GRANT SELECT ON payroll_attendance.attendance TO 'emp_user'@'localhost';
GRANT SELECT ON payroll_attendance.salary TO 'emp_user'@'localhost';
GRANT SELECT ON payroll_attendance.leaves TO 'emp_user'@'localhost';
GRANT INSERT ON payroll_attendance.leaves TO 'emp_user'@'localhost';

FLUSH PRIVILEGES;

START TRANSACTION;
UPDATE employees SET base_salary = 80000 WHERE emp_id = 3;
SELECT emp_id, first_name, base_salary FROM employees WHERE emp_id = 3;
COMMIT;

START TRANSACTION;
UPDATE employees SET base_salary = -5000 WHERE emp_id = 3;
ROLLBACK;
SELECT emp_id, first_name, base_salary FROM employees WHERE emp_id = 3;

START TRANSACTION;
UPDATE employees SET base_salary = 52000 WHERE emp_id = 3;
UPDATE employees SET base_salary = 46000 WHERE emp_id = 5;
COMMIT;

INSERT INTO employees (first_name, last_name, email, phone, dept_id, designation, join_date, base_salary, role, password)
VALUES ('Test', 'User', 'test@company.com', '9999999999', 1, 'Intern', '2026-10-01', 20000.00, 'Employee', SHA2('test123', 256));

INSERT INTO employees (first_name, last_name, email, phone, dept_id, designation, join_date, base_salary, role, password)
VALUES ('Bad', 'Salary', 'bad@company.com', '8888888888', 1, 'Intern', '2026-10-01', -5000.00, 'Employee', SHA2('test123', 256));

INSERT INTO attendance (emp_id, att_date, check_in, check_out, status)
VALUES (999, '2026-10-01', '09:00:00', '17:30:00', 'Present');

INSERT INTO attendance (emp_id, att_date, check_in, check_out, status)
VALUES (3, '2026-08-04', '09:15:00', '17:45:00', 'Present');

INSERT INTO leaves (emp_id, leave_type, start_date, end_date)
VALUES (3, 'Casual', '2026-12-25', '2026-12-20');

INSERT INTO attendance (emp_id, att_date, check_in, check_out, status)
VALUES (3, CURDATE(), '09:45:00', '18:00:00', 'Present');
SELECT * FROM attendance WHERE emp_id = 3 AND att_date = CURDATE();

INSERT INTO leaves (emp_id, leave_type, start_date, end_date, status)
VALUES (3, 'Casual', '2026-08-10', '2026-08-12', 'Approved');
