USE payroll_attendance;

DELIMITER //

CREATE FUNCTION calculate_monthly_tax(monthly_sal DECIMAL(10,2))
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
    DECLARE annual DECIMAL(12,2);
    DECLARE tax DECIMAL(12,2);
    SET annual = monthly_sal * 12;

    IF annual <= 250000 THEN
        SET tax = 0;
    ELSEIF annual <= 500000 THEN
        SET tax = (annual - 250000) * 0.05;
    ELSEIF annual <= 1000000 THEN
        SET tax = 12500 + (annual - 500000) * 0.20;
    ELSE
        SET tax = 112500 + (annual - 1000000) * 0.30;
    END IF;

    RETURN ROUND(tax / 12, 2);
END //

CREATE PROCEDURE generate_salary(IN p_emp_id INT, IN p_month INT, IN p_year INT)
BEGIN
    DECLARE v_base DECIMAL(10,2);
    DECLARE v_working INT;
    DECLARE v_present DECIMAL(6,1);
    DECLARE v_adjusted DECIMAL(10,2);
    DECLARE v_hra DECIMAL(10,2);
    DECLARE v_da DECIMAL(10,2);
    DECLARE v_pf DECIMAL(10,2);
    DECLARE v_tax DECIMAL(10,2);
    DECLARE v_net DECIMAL(10,2);

    SELECT base_salary INTO v_base FROM employees WHERE emp_id = p_emp_id;

    SELECT COUNT(*) INTO v_working FROM attendance
    WHERE emp_id = p_emp_id AND MONTH(att_date) = p_month AND YEAR(att_date) = p_year;

    SELECT IFNULL(SUM(
        CASE WHEN status = 'Present' THEN 1
             WHEN status = 'Half-Day' THEN 0.5
             ELSE 0 END
    ), 0) INTO v_present
    FROM attendance
    WHERE emp_id = p_emp_id AND MONTH(att_date) = p_month AND YEAR(att_date) = p_year;

    IF v_working = 0 THEN
        SET v_working = 22;
    END IF;

    SET v_adjusted = ROUND(v_base * v_present / v_working, 2);
    SET v_hra = ROUND(v_adjusted * 0.20, 2);
    SET v_da = ROUND(v_adjusted * 0.15, 2);
    SET v_pf = ROUND(v_adjusted * 0.12, 2);
    SET v_tax = calculate_monthly_tax(v_base);
    SET v_net = v_adjusted + v_hra + v_da - v_pf - v_tax;

    INSERT INTO salary (emp_id, pay_month, pay_year, base_salary, hra, da, tax, pf, net_salary)
    VALUES (p_emp_id, p_month, p_year, v_adjusted, v_hra, v_da, v_tax, v_pf, v_net)
    ON DUPLICATE KEY UPDATE
        base_salary = v_adjusted, hra = v_hra, da = v_da,
        tax = v_tax, pf = v_pf, net_salary = v_net, generated_on = NOW();
END //

CREATE TRIGGER trg_mark_late_insert
BEFORE INSERT ON attendance
FOR EACH ROW
BEGIN
    IF NEW.check_in IS NOT NULL AND NEW.check_in > '09:30:00' AND NEW.status != 'Absent' THEN
        SET NEW.is_late = 1;
    END IF;
END //

CREATE TRIGGER trg_mark_late_update
BEFORE UPDATE ON attendance
FOR EACH ROW
BEGIN
    IF NEW.check_in IS NOT NULL AND NEW.check_in > '09:30:00' AND NEW.status != 'Absent' THEN
        SET NEW.is_late = 1;
    ELSE
        SET NEW.is_late = 0;
    END IF;
END //

CREATE TRIGGER trg_leave_overlap_insert
BEFORE INSERT ON leaves
FOR EACH ROW
BEGIN
    DECLARE overlap_count INT;
    IF NEW.status = 'Approved' THEN
        SELECT COUNT(*) INTO overlap_count FROM leaves
        WHERE emp_id = NEW.emp_id AND status = 'Approved'
        AND start_date <= NEW.end_date AND end_date >= NEW.start_date;
        IF overlap_count > 0 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Leave dates overlap with an existing approved leave';
        END IF;
    END IF;
END //

CREATE TRIGGER trg_leave_overlap_update
BEFORE UPDATE ON leaves
FOR EACH ROW
BEGIN
    DECLARE overlap_count INT;
    IF NEW.status = 'Approved' AND OLD.status != 'Approved' THEN
        SELECT COUNT(*) INTO overlap_count FROM leaves
        WHERE emp_id = NEW.emp_id AND leave_id != NEW.leave_id AND status = 'Approved'
        AND start_date <= NEW.end_date AND end_date >= NEW.start_date;
        IF overlap_count > 0 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot approve: dates overlap with another approved leave';
        END IF;
    END IF;
END //

CREATE PROCEDURE generate_sample_attendance()
BEGIN
    DECLARE v_emp_id INT;
    DECLARE v_date DATE;
    DECLARE v_rand INT;
    DECLARE v_status VARCHAR(10);
    DECLARE v_checkin TIME;
    DECLARE v_done INT DEFAULT 0;
    DECLARE emp_cur CURSOR FOR SELECT emp_id FROM employees;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    OPEN emp_cur;
    read_loop: LOOP
        FETCH emp_cur INTO v_emp_id;
        IF v_done THEN
            LEAVE read_loop;
        END IF;

        SET v_date = '2026-08-03';
        WHILE v_date <= '2026-10-30' DO
            IF DAYOFWEEK(v_date) NOT IN (1, 7) THEN
                SET v_rand = FLOOR(1 + RAND() * 10);
                IF v_rand <= 7 THEN
                    SET v_status = 'Present';
                    SET v_checkin = ADDTIME('09:00:00', SEC_TO_TIME(FLOOR(RAND() * 2400)));
                ELSEIF v_rand = 8 THEN
                    SET v_status = 'Half-Day';
                    SET v_checkin = ADDTIME('09:15:00', SEC_TO_TIME(FLOOR(RAND() * 3600)));
                ELSE
                    SET v_status = 'Absent';
                    SET v_checkin = NULL;
                END IF;

                INSERT IGNORE INTO attendance (emp_id, att_date, check_in, check_out, status)
                VALUES (
                    v_emp_id,
                    v_date,
                    v_checkin,
                    IF(v_checkin IS NOT NULL, ADDTIME(v_checkin, '08:30:00'), NULL),
                    v_status
                );
            END IF;
            SET v_date = DATE_ADD(v_date, INTERVAL 1 DAY);
        END WHILE;
    END LOOP;
    CLOSE emp_cur;
END //

DELIMITER ;

INSERT INTO departments (dept_name, location) VALUES
('Information Technology', 'Block A'),
('Finance', 'Block B'),
('Marketing', 'Block C');

INSERT INTO employees (first_name, last_name, email, phone, dept_id, designation, join_date, base_salary, role, password) VALUES
('Vansh', 'Singhal', 'vansh@company.com', '9876543210', 1, 'Senior Manager', '2023-01-15', 75000.00, 'HR', SHA2('admin123', 256)),
('Priya', 'Sharma', 'priya@company.com', '9876543211', 2, 'HR Manager', '2022-06-10', 65000.00, 'HR', SHA2('admin123', 256)),
('Rahul', 'Kumar', 'rahul@company.com', '9876543212', 1, 'Software Engineer', '2023-03-20', 50000.00, 'Employee', SHA2('emp123', 256)),
('Sneha', 'Patel', 'sneha@company.com', '9876543213', 1, 'Junior Developer', '2024-01-08', 35000.00, 'Employee', SHA2('emp123', 256)),
('Amit', 'Verma', 'amit@company.com', '9876543214', 2, 'Accountant', '2023-07-15', 45000.00, 'Employee', SHA2('emp123', 256)),
('Neha', 'Gupta', 'neha@company.com', '9876543215', 2, 'Financial Analyst', '2022-11-01', 48000.00, 'Employee', SHA2('emp123', 256)),
('Rohan', 'Singh', 'rohan@company.com', '9876543216', 3, 'Marketing Executive', '2023-09-12', 42000.00, 'Employee', SHA2('emp123', 256)),
('Anjali', 'Joshi', 'anjali@company.com', '9876543217', 3, 'Content Writer', '2024-02-20', 32000.00, 'Employee', SHA2('emp123', 256)),
('Vikram', 'Reddy', 'vikram@company.com', '9876543218', 1, 'DevOps Engineer', '2022-04-05', 55000.00, 'Employee', SHA2('emp123', 256)),
('Pooja', 'Mehta', 'pooja@company.com', '9876543219', 2, 'Junior Accountant', '2024-06-10', 28000.00, 'Employee', SHA2('emp123', 256)),
('Arjun', 'Nair', 'arjun@company.com', '9876543220', 3, 'SEO Specialist', '2023-05-18', 38000.00, 'Employee', SHA2('emp123', 256)),
('Kavita', 'Desai', 'kavita@company.com', '9876543221', 1, 'QA Tester', '2023-08-22', 40000.00, 'Employee', SHA2('emp123', 256));

CALL generate_sample_attendance();

INSERT INTO leaves (emp_id, leave_type, start_date, end_date, status, approved_by) VALUES
(3, 'Sick', '2026-08-10', '2026-08-12', 'Approved', 1),
(5, 'Casual', '2026-08-20', '2026-08-21', 'Approved', 2),
(7, 'Earned', '2026-09-05', '2026-09-10', 'Approved', 1),
(4, 'Sick', '2026-09-15', '2026-09-16', 'Approved', 1),
(8, 'Casual', '2026-10-01', '2026-10-02', 'Approved', 2),
(6, 'Earned', '2026-10-12', '2026-10-16', 'Pending', NULL),
(9, 'Sick', '2026-10-20', '2026-10-22', 'Pending', NULL),
(10, 'Casual', '2026-10-25', '2026-10-25', 'Rejected', 1);
