from flask import Flask, render_template, request, redirect, url_for, session, flash
import mysql.connector
import hashlib
from functools import wraps
from datetime import datetime

app = Flask(__name__)
app.secret_key = 'payroll_secret_2026'

DB_CONFIG = {
    'host': 'localhost',
    'user': 'root',
    'password': '',
    'database': 'payroll_attendance'
}


def get_db():
    return mysql.connector.connect(**DB_CONFIG)


def login_required(f):
    @wraps(f)
    def wrapper(*args, **kwargs):
        if 'emp_id' not in session:
            return redirect(url_for('login'))
        return f(*args, **kwargs)
    return wrapper


def hr_required(f):
    @wraps(f)
    def wrapper(*args, **kwargs):
        if session.get('role') != 'HR':
            flash('Access Denied. HR only area.', 'danger')
            return redirect(url_for('dashboard'))
        return f(*args, **kwargs)
    return wrapper


@app.route('/')
def index():
    return redirect(url_for('login'))


@app.route('/login', methods=['GET', 'POST'])
def login():
    if 'emp_id' in session:
        return redirect(url_for('dashboard'))
    if request.method == 'POST':
        email = request.form['email']
        password = hashlib.sha256(request.form['password'].encode()).hexdigest()
        conn = get_db()
        cur = conn.cursor(dictionary=True)
        cur.execute("SELECT * FROM employees WHERE email=%s AND password=%s", (email, password))
        user = cur.fetchone()
        cur.close()
        conn.close()
        if user:
            session['emp_id'] = user['emp_id']
            session['name'] = user['first_name'] + ' ' + user['last_name']
            session['role'] = user['role']
            return redirect(url_for('dashboard'))
        flash('Invalid email or password', 'danger')
    return render_template('login.html')


@app.route('/logout')
def logout():
    session.clear()
    return redirect(url_for('login'))


@app.route('/dashboard')
@login_required
def dashboard():
    conn = get_db()
    cur = conn.cursor(dictionary=True)

    if session['role'] == 'HR':
        cur.execute("SELECT COUNT(*) as cnt FROM employees")
        emp_count = cur.fetchone()['cnt']
        cur.execute("SELECT COUNT(*) as cnt FROM attendance WHERE att_date = CURDATE()")
        today_att = cur.fetchone()['cnt']
        cur.execute("SELECT COUNT(*) as cnt FROM leaves WHERE status='Pending'")
        pending = cur.fetchone()['cnt']
        cur.close()
        conn.close()
        return render_template('hr_dashboard.html',
                               emp_count=emp_count, today_att=today_att, pending=pending)
    else:
        cur.execute("""SELECT e.*, d.dept_name FROM employees e
                       JOIN departments d ON e.dept_id=d.dept_id
                       WHERE e.emp_id=%s""", (session['emp_id'],))
        emp = cur.fetchone()
        cur.execute("""SELECT COUNT(*) as cnt FROM attendance
                       WHERE emp_id=%s AND MONTH(att_date)=MONTH(CURDATE())
                       AND YEAR(att_date)=YEAR(CURDATE()) AND status='Present'""",
                    (session['emp_id'],))
        present = cur.fetchone()['cnt']
        cur.execute("SELECT COUNT(*) as cnt FROM leaves WHERE emp_id=%s AND status='Pending'",
                    (session['emp_id'],))
        pending = cur.fetchone()['cnt']
        cur.close()
        conn.close()
        return render_template('emp_dashboard.html', emp=emp, present=present, pending=pending)


@app.route('/employees')
@login_required
@hr_required
def employees():
    conn = get_db()
    cur = conn.cursor(dictionary=True)
    cur.execute("""SELECT e.*, d.dept_name FROM employees e
                   JOIN departments d ON e.dept_id=d.dept_id ORDER BY e.emp_id""")
    emps = cur.fetchall()
    cur.close()
    conn.close()
    return render_template('employees.html', employees=emps)


@app.route('/add_employee', methods=['GET', 'POST'])
@login_required
@hr_required
def add_employee():
    conn = get_db()
    cur = conn.cursor(dictionary=True)
    if request.method == 'POST':
        pwd = hashlib.sha256(request.form['password'].encode()).hexdigest()
        try:
            cur.execute("""INSERT INTO employees
                           (first_name, last_name, email, phone, dept_id, designation,
                            join_date, base_salary, role, password)
                           VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s)""",
                        (request.form['first_name'], request.form['last_name'],
                         request.form['email'], request.form['phone'],
                         int(request.form['dept_id']), request.form['designation'],
                         request.form['join_date'], float(request.form['base_salary']),
                         request.form['role'], pwd))
            conn.commit()
            flash('Employee added successfully', 'success')
            cur.close()
            conn.close()
            return redirect(url_for('employees'))
        except mysql.connector.Error as e:
            conn.rollback()
            flash(str(e), 'danger')
    cur.execute("SELECT * FROM departments")
    depts = cur.fetchall()
    cur.close()
    conn.close()
    return render_template('add_employee.html', departments=depts)


@app.route('/delete_employee/<int:emp_id>', methods=['POST'])
@login_required
@hr_required
def delete_employee(emp_id):
    if emp_id == session['emp_id']:
        flash('You cannot delete your own account', 'danger')
        return redirect(url_for('employees'))
    conn = get_db()
    cur = conn.cursor()
    try:
        cur.execute("DELETE FROM salary WHERE emp_id=%s", (emp_id,))
        cur.execute("DELETE FROM attendance WHERE emp_id=%s", (emp_id,))
        cur.execute("UPDATE leaves SET approved_by=NULL WHERE approved_by=%s", (emp_id,))
        cur.execute("DELETE FROM leaves WHERE emp_id=%s", (emp_id,))
        cur.execute("DELETE FROM employees WHERE emp_id=%s", (emp_id,))
        conn.commit()
        flash('Employee deleted', 'success')
    except mysql.connector.Error as e:
        conn.rollback()
        flash(str(e), 'danger')
    cur.close()
    conn.close()
    return redirect(url_for('employees'))


@app.route('/attendance')
@login_required
@hr_required
def attendance():
    month = request.args.get('month', datetime.now().month, type=int)
    year = request.args.get('year', datetime.now().year, type=int)
    conn = get_db()
    cur = conn.cursor(dictionary=True)
    cur.execute("""SELECT a.*, CONCAT(e.first_name, ' ', e.last_name) as emp_name
                   FROM attendance a JOIN employees e ON a.emp_id=e.emp_id
                   WHERE MONTH(a.att_date)=%s AND YEAR(a.att_date)=%s
                   ORDER BY a.att_date DESC, e.first_name""", (month, year))
    records = cur.fetchall()
    cur.close()
    conn.close()
    return render_template('attendance.html', records=records, month=month, year=year)


@app.route('/mark_attendance', methods=['GET', 'POST'])
@login_required
@hr_required
def mark_attendance():
    conn = get_db()
    cur = conn.cursor(dictionary=True)
    if request.method == 'POST':
        check_in = request.form.get('check_in') or None
        check_out = request.form.get('check_out') or None
        try:
            cur.execute("""INSERT INTO attendance (emp_id, att_date, check_in, check_out, status)
                           VALUES (%s,%s,%s,%s,%s)""",
                        (int(request.form['emp_id']), request.form['att_date'],
                         check_in, check_out, request.form['status']))
            conn.commit()
            flash('Attendance marked successfully', 'success')
        except mysql.connector.Error as e:
            conn.rollback()
            flash(str(e), 'danger')
    cur.execute("SELECT emp_id, CONCAT(first_name,' ',last_name) as name FROM employees ORDER BY first_name")
    emps = cur.fetchall()
    cur.close()
    conn.close()
    return render_template('mark_attendance.html', employees=emps)


@app.route('/leaves')
@login_required
@hr_required
def leaves():
    conn = get_db()
    cur = conn.cursor(dictionary=True)
    cur.execute("""SELECT l.*, CONCAT(e.first_name, ' ', e.last_name) as emp_name
                   FROM leaves l JOIN employees e ON l.emp_id=e.emp_id
                   ORDER BY FIELD(l.status, 'Pending', 'Approved', 'Rejected'), l.applied_on DESC""")
    leave_list = cur.fetchall()
    cur.close()
    conn.close()
    return render_template('leaves.html', leaves=leave_list)


@app.route('/approve_leave/<int:leave_id>', methods=['POST'])
@login_required
@hr_required
def approve_leave(leave_id):
    conn = get_db()
    cur = conn.cursor()
    try:
        cur.execute("UPDATE leaves SET status='Approved', approved_by=%s WHERE leave_id=%s AND status='Pending'",
                    (session['emp_id'], leave_id))
        conn.commit()
        if cur.rowcount > 0:
            flash('Leave approved', 'success')
        else:
            flash('Leave not found or already processed', 'warning')
    except mysql.connector.Error as e:
        conn.rollback()
        flash(str(e), 'danger')
    cur.close()
    conn.close()
    return redirect(url_for('leaves'))


@app.route('/reject_leave/<int:leave_id>', methods=['POST'])
@login_required
@hr_required
def reject_leave(leave_id):
    conn = get_db()
    cur = conn.cursor()
    cur.execute("UPDATE leaves SET status='Rejected' WHERE leave_id=%s AND status='Pending'", (leave_id,))
    conn.commit()
    flash('Leave rejected', 'info')
    cur.close()
    conn.close()
    return redirect(url_for('leaves'))


@app.route('/salary')
@login_required
@hr_required
def salary():
    conn = get_db()
    cur = conn.cursor(dictionary=True)
    cur.execute("""SELECT s.*, CONCAT(e.first_name, ' ', e.last_name) as emp_name
                   FROM salary s JOIN employees e ON s.emp_id=e.emp_id
                   ORDER BY s.pay_year DESC, s.pay_month DESC, e.first_name""")
    records = cur.fetchall()
    cur.close()
    conn.close()
    return render_template('salary.html', records=records)


@app.route('/generate_salary', methods=['POST'])
@login_required
@hr_required
def generate_salary():
    month = int(request.form['month'])
    year = int(request.form['year'])
    conn = get_db()
    cur = conn.cursor()
    cur.execute("SELECT emp_id FROM employees")
    emps = cur.fetchall()
    count = 0
    for emp in emps:
        try:
            cur.callproc('generate_salary', [emp[0], month, year])
            conn.commit()
            count += 1
        except Exception:
            conn.rollback()
    cur.close()
    conn.close()
    flash(f'Salary generated for {count} employees for {month}/{year}', 'success')
    return redirect(url_for('salary'))


@app.route('/salary_slip/<int:salary_id>')
@login_required
def salary_slip(salary_id):
    conn = get_db()
    cur = conn.cursor(dictionary=True)
    cur.execute("""SELECT s.*, CONCAT(e.first_name, ' ', e.last_name) as emp_name,
                   e.email, e.designation, e.emp_id as eid, d.dept_name
                   FROM salary s
                   JOIN employees e ON s.emp_id=e.emp_id
                   JOIN departments d ON e.dept_id=d.dept_id
                   WHERE s.salary_id=%s""", (salary_id,))
    slip = cur.fetchone()
    cur.close()
    conn.close()
    if not slip:
        flash('Salary slip not found', 'danger')
        return redirect(url_for('dashboard'))
    if session['role'] != 'HR' and slip['eid'] != session['emp_id']:
        flash('Access Denied', 'danger')
        return redirect(url_for('dashboard'))
    return render_template('salary_slip.html', slip=slip)


@app.route('/reports')
@login_required
@hr_required
def reports():
    month = request.args.get('month', datetime.now().month, type=int)
    year = request.args.get('year', datetime.now().year, type=int)
    conn = get_db()
    cur = conn.cursor(dictionary=True)

    cur.execute("""SELECT e.emp_id, CONCAT(e.first_name, ' ', e.last_name) as emp_name,
                   SUM(CASE WHEN a.status='Present' THEN 1 ELSE 0 END) as present_days,
                   SUM(CASE WHEN a.status='Absent' THEN 1 ELSE 0 END) as absent_days,
                   SUM(CASE WHEN a.status='Half-Day' THEN 1 ELSE 0 END) as halfday,
                   SUM(CASE WHEN a.is_late=1 THEN 1 ELSE 0 END) as late_days
                   FROM employees e
                   LEFT JOIN attendance a ON e.emp_id=a.emp_id
                       AND MONTH(a.att_date)=%s AND YEAR(a.att_date)=%s
                   GROUP BY e.emp_id, e.first_name, e.last_name
                   ORDER BY e.emp_id""", (month, year))
    summary = cur.fetchall()

    cur.execute("""SELECT a.att_date, a.check_in,
                   CONCAT(e.first_name, ' ', e.last_name) as emp_name,
                   TIMEDIFF(a.check_in, '09:30:00') as late_by
                   FROM attendance a JOIN employees e ON a.emp_id=e.emp_id
                   WHERE a.is_late=1 AND MONTH(a.att_date)=%s AND YEAR(a.att_date)=%s
                   ORDER BY a.att_date DESC""", (month, year))
    late_records = cur.fetchall()

    cur.close()
    conn.close()
    return render_template('reports.html', summary=summary, late_records=late_records,
                           month=month, year=year)


@app.route('/my_attendance')
@login_required
def my_attendance():
    month = request.args.get('month', datetime.now().month, type=int)
    year = request.args.get('year', datetime.now().year, type=int)
    conn = get_db()
    cur = conn.cursor(dictionary=True)
    cur.execute("""SELECT * FROM attendance
                   WHERE emp_id=%s AND MONTH(att_date)=%s AND YEAR(att_date)=%s
                   ORDER BY att_date DESC""",
                (session['emp_id'], month, year))
    records = cur.fetchall()
    cur.close()
    conn.close()
    return render_template('my_attendance.html', records=records, month=month, year=year)


@app.route('/my_salary')
@login_required
def my_salary():
    conn = get_db()
    cur = conn.cursor(dictionary=True)
    cur.execute("SELECT * FROM salary WHERE emp_id=%s ORDER BY pay_year DESC, pay_month DESC",
                (session['emp_id'],))
    records = cur.fetchall()
    cur.close()
    conn.close()
    return render_template('my_salary.html', records=records)


@app.route('/apply_leave', methods=['GET', 'POST'])
@login_required
def apply_leave():
    if request.method == 'POST':
        conn = get_db()
        cur = conn.cursor()
        try:
            cur.execute("""INSERT INTO leaves (emp_id, leave_type, start_date, end_date)
                           VALUES (%s,%s,%s,%s)""",
                        (session['emp_id'], request.form['leave_type'],
                         request.form['start_date'], request.form['end_date']))
            conn.commit()
            flash('Leave application submitted', 'success')
        except mysql.connector.Error as e:
            conn.rollback()
            flash(str(e), 'danger')
        cur.close()
        conn.close()
        return redirect(url_for('apply_leave'))
    return render_template('apply_leave.html')


@app.route('/my_leaves')
@login_required
def my_leaves():
    conn = get_db()
    cur = conn.cursor(dictionary=True)
    cur.execute("""SELECT l.*, CONCAT(e.first_name,' ',e.last_name) as approved_name
                   FROM leaves l
                   LEFT JOIN employees e ON l.approved_by=e.emp_id
                   WHERE l.emp_id=%s ORDER BY l.applied_on DESC""",
                (session['emp_id'],))
    leave_list = cur.fetchall()
    cur.close()
    conn.close()
    return render_template('my_leaves.html', leaves=leave_list)


if __name__ == '__main__':
    app.run(debug=True)
