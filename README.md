# Payroll & Attendance Management System

**Student Name:** Vansh Singhal
**Roll No:** 2501010231
**Subject:** Database Management System (Capstone Project)

---

## About

A full-lifecycle DBMS application for managing payroll and attendance of a mid-sized IT firm. Built using MySQL for the backend database and Python Flask for the web interface. The system supports role-based access for HR/Admin and Employee users.

---

## ER Diagram

```
+----------------+       +------------------+       +----------------+
|  departments   |       |    employees     |       |   attendance   |
+----------------+       +------------------+       +----------------+
| dept_id (PK)   |<------| emp_id (PK)      |------>| att_id (PK)    |
| dept_name      |       | first_name       |       | emp_id (FK)    |
| location       |       | last_name        |       | att_date       |
+----------------+       | email            |       | check_in       |
                          | phone            |       | check_out      |
                          | dept_id (FK)     |       | status         |
                          | designation      |       | is_late        |
                          | join_date        |       +----------------+
                          | base_salary      |
                          | role             |       +----------------+
                          | password         |       |     leaves     |
                          +------------------+       +----------------+
                                |                    | leave_id (PK)  |
                                |                    | emp_id (FK)    |
                                +------------------->| leave_type     |
                                |                    | start_date     |
                                |                    | end_date       |
                                |                    | status         |
                                |                    | applied_on     |
                                |                    | approved_by(FK)|
                                |                    +----------------+
                                |
                                |                    +----------------+
                                |                    |     salary     |
                                +------------------->+----------------+
                                                     | salary_id (PK) |
                                                     | emp_id (FK)    |
                                                     | pay_month      |
                                                     | pay_year       |
                                                     | base_salary    |
                                                     | hra            |
                                                     | da             |
                                                     | tax            |
                                                     | pf             |
                                                     | net_salary     |
                                                     | generated_on   |
                                                     +----------------+
```

### Relationships

- departments (1) ----< (M) employees
- employees (1) ----< (M) attendance
- employees (1) ----< (M) leaves
- employees (1) ----< (M) salary
- employees (1) ----< (M) leaves.approved_by (self-referencing FK)

---

## Normalization

**1NF:** All columns contain atomic values. No repeating groups.

**2NF:** All non-key attributes depend on the entire primary key. No partial dependencies since all tables use single-column primary keys.

**3NF:** No transitive dependencies. Department info is in a separate table (not stored in employees). Salary calculations are stored after computation, not derived from other salary columns at query time.

---

## Features

### HR/Admin Features
- Dashboard with employee count, today's attendance, pending leaves
- Add / Delete employees
- Mark daily attendance (with auto late-marking trigger)
- View all attendance records with month filter
- Approve / Reject leave requests (with overlap detection trigger)
- Generate monthly salary for all employees (uses stored procedure)
- View salary records and detailed salary slips
- Monthly attendance summary report
- Late marks report

### Employee Features
- Dashboard with personal details and attendance summary
- View own attendance history
- Apply for leaves (Sick / Casual / Earned)
- View leave history and status
- View own salary records and download/print salary slips

---

## Tech Stack

- **Database:** MySQL 8.0
- **Backend:** Python 3, Flask
- **Frontend:** HTML, CSS, Bootstrap 5, Jinja2
- **Authentication:** SHA-256 hashing

---

## Setup Instructions

### 1. Install Dependencies

Make sure you have MySQL 8.0+ and Python 3.8+ installed.

```bash
pip install -r requirements.txt
```

### 2. Setup Database

Open MySQL client and run the SQL scripts in order:

```bash
mysql -u root -p < sql/phase1_schema.sql
mysql -u root -p < sql/phase2_procedures.sql
mysql -u root -p < sql/phase3_reports.sql
mysql -u root -p < sql/phase4_security.sql
```

Or open MySQL Workbench and run each file one by one.

### 3. Configure Database Connection

Open `app.py` and update the `DB_CONFIG` dictionary with your MySQL credentials:

```python
DB_CONFIG = {
    'host': 'localhost',
    'user': 'root',
    'password': 'your_mysql_password',
    'database': 'payroll_attendance'
}
```

### 4. Run the Application

```bash
python app.py
```

Open your browser and go to: `http://127.0.0.1:5000`

---

## Login Credentials

| Role     | Email              | Password  |
|----------|--------------------|-----------|
| HR Admin | vansh@company.com  | admin123  |
| HR Admin | priya@company.com  | admin123  |
| Employee | rahul@company.com  | emp123    |
| Employee | sneha@company.com  | emp123    |
| Employee | amit@company.com   | emp123    |

(All employees share password `emp123` for testing)

---

## Project Structure

```
payroll_attendance_system/
├── app.py                      # Flask application
├── requirements.txt            # Python dependencies
├── sql/
│   ├── phase1_schema.sql       # Database schema (DDL)
│   ├── phase2_procedures.sql   # Functions, procedures, triggers, sample data
│   ├── phase3_reports.sql      # Report queries and indexes
│   └── phase4_security.sql     # RBAC, transactions, test cases
├── static/
│   └── style.css               # Custom styles
├── templates/
│   ├── base.html               # Base layout
│   ├── login.html              # Login page
│   ├── hr_dashboard.html       # HR dashboard
│   ├── emp_dashboard.html      # Employee dashboard
│   ├── employees.html          # Employee list (HR)
│   ├── add_employee.html       # Add employee form (HR)
│   ├── attendance.html         # Attendance records (HR)
│   ├── mark_attendance.html    # Mark attendance form (HR)
│   ├── leaves.html             # Leave management (HR)
│   ├── apply_leave.html        # Leave application (Employee)
│   ├── my_leaves.html          # Leave history (Employee)
│   ├── salary.html             # Salary management (HR)
│   ├── salary_slip.html        # Salary slip view
│   ├── reports.html            # Reports (HR)
│   ├── my_attendance.html      # Own attendance (Employee)
│   └── my_salary.html          # Own salary (Employee)
└── README.md
```

---

## Phase-wise Summary

### Phase 1 - Data Modeling & Schema Design
- Designed ER diagram with 5 entities and their relationships
- Normalized to 3NF
- Created relational schema with PK, FK, CHECK, UNIQUE constraints
- File: `sql/phase1_schema.sql`

### Phase 2 - Procedural Implementation
- `calculate_monthly_tax()` - Function for income tax calculation based on slabs
- `generate_salary()` - Procedure to compute and insert salary based on attendance
- `trg_mark_late_insert/update` - Triggers to auto-flag late arrivals (after 9:30 AM)
- `trg_leave_overlap_insert/update` - Triggers to prevent overlapping approved leaves
- `generate_sample_attendance()` - Procedure to populate 3 months of test data
- Sample data: 3 departments, 12 employees, attendance for Aug-Oct 2026, 8 leave records
- File: `sql/phase2_procedures.sql`

### Phase 3 - Query & Report Development
- Monthly attendance summary with present/absent/half-day/late counts
- Salary slip query with gross and net calculations
- Late marks report with time difference
- Indexes on attendance(emp_id, att_date), attendance(status), attendance(is_late), salary(emp_id, pay_month, pay_year), leaves(emp_id, status)
- EXPLAIN output shown before and after index creation
- File: `sql/phase3_reports.sql`

### Phase 4 - Security, Access Control & Testing
- Created `hr_admin` user with ALL PRIVILEGES
- Created `emp_user` user with SELECT only + INSERT on leaves
- Transaction examples with COMMIT and ROLLBACK
- Test cases:
  - Valid: Insert employee, mark attendance
  - Invalid: Negative salary (CHECK violation), non-existent FK, duplicate attendance (UNIQUE violation)
  - Boundary: end_date < start_date (CHECK), late marking trigger verification, overlapping leave trigger
- File: `sql/phase4_security.sql`

### Phase 5 - Integration, UI & Final Presentation
- Flask web application with role-based login
- HR interface: manage employees, attendance, leaves, salary, reports
- Employee interface: view own records, apply leaves
- Decorators for access control (`@login_required`, `@hr_required`)
- Files: `app.py`, `templates/`, `static/`

---

## Salary Calculation Formula

| Component | Formula |
|-----------|---------|
| Adjusted Base | Base Salary × (Present Days / Working Days) |
| HRA | 20% of Adjusted Base |
| DA | 15% of Adjusted Base |
| Gross | Adjusted Base + HRA + DA |
| PF | 12% of Adjusted Base |
| Tax | Based on annual income tax slabs |
| Net Salary | Gross - PF - Tax |

### Tax Slabs Used

| Annual Income | Tax Rate |
|---------------|----------|
| Up to ₹2,50,000 | Nil |
| ₹2,50,001 - ₹5,00,000 | 5% |
| ₹5,00,001 - ₹10,00,000 | 20% |
| Above ₹10,00,000 | 30% |

---

## Test Cases Summary

| Test | Type | Expected | Result |
|------|------|----------|--------|
| Add valid employee | Valid | Success | Pass |
| Negative salary | Invalid | CHECK constraint error | Pass |
| FK violation (non-existent emp) | Invalid | Foreign key error | Pass |
| Duplicate attendance entry | Invalid | UNIQUE constraint error | Pass |
| end_date before start_date | Boundary | CHECK constraint error | Pass |
| Late arrival auto-flag | Trigger | is_late = 1 when check_in > 09:30 | Pass |
| Overlapping approved leave | Trigger | SIGNAL error raised | Pass |
| Employee accessing HR page | Security | Access Denied | Pass |
| Salary rollback on error | Transaction | Data unchanged | Pass |
