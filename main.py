from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
import mysql.connector
from decimal import Decimal
import datetime

app = FastAPI(title="Smart BPM Analytics API (Enterprise Edition)")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


def get_db_connection():
    return mysql.connector.connect(
        host="127.0.0.1",
        user="root",
        password="1234",  # <-- حتماً رمز عبور MySQL خود را اینجا وارد کنید
        database="smart_bpm_analytics"
    )


@app.get("/", response_class=FileResponse)
def read_root():
    return FileResponse("index.html")


@app.get("/api/processes")
def get_processes():
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT process_id, process_name FROM process_definitions ORDER BY process_name ASC;")
        result = cursor.fetchall()
        cursor.close()
        conn.close()
        return {"status": "success", "data": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/api/analytics/process/{process_id}")
def get_process_analytics(process_id: str):
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        query = """
            SELECT td.task_id, td.task_name, td.target_sla_minutes,
                COALESCE(AVG(TIMESTAMPDIFF(MINUTE, tel.created_at, tel.started_at)), 0) AS avg_wait_time_min,
                COALESCE(AVG(TIMESTAMPDIFF(MINUTE, tel.started_at, tel.completed_at)), 0) AS avg_processing_time_min,
                COALESCE(AVG(TIMESTAMPDIFF(MINUTE, tel.created_at, tel.completed_at)), 0) AS avg_total_duration_min
            FROM task_definitions td
            LEFT JOIN task_execution_logs tel ON td.task_id = tel.task_id
            WHERE td.process_id = %s
            GROUP BY td.task_id, td.task_name, td.target_sla_minutes
            ORDER BY avg_total_duration_min DESC;
        """
        cursor.execute(query, (process_id,))
        result = cursor.fetchall()
        cursor.close()
        conn.close()

        for row in result:
            row['avg_wait_time_min'] = round(float(row['avg_wait_time_min']), 1)
            row['avg_processing_time_min'] = round(float(row['avg_processing_time_min']), 1)
            row['avg_total_duration_min'] = round(float(row['avg_total_duration_min']), 1)

        return {"status": "success", "data": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/api/analytics/tasks/{task_id}")
def get_task_analytics(task_id: str):
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        query = """
            SELECT td.task_id, td.task_name, td.target_sla_minutes,
                COALESCE(AVG(TIMESTAMPDIFF(MINUTE, tel.created_at, tel.started_at)), 0) AS avg_wait_time_min,
                COALESCE(AVG(TIMESTAMPDIFF(MINUTE, tel.started_at, tel.completed_at)), 0) AS avg_processing_time_min,
                COALESCE(AVG(TIMESTAMPDIFF(MINUTE, tel.created_at, tel.completed_at)), 0) AS avg_total_duration_min
            FROM task_definitions td
            LEFT JOIN task_execution_logs tel ON td.task_id = tel.task_id
            WHERE td.task_id = %s
            GROUP BY td.task_id, td.task_name, td.target_sla_minutes;
        """
        cursor.execute(query, (task_id,))
        result = cursor.fetchone()
        cursor.close()
        conn.close()

        if result:
            result['avg_wait_time_min'] = round(float(result['avg_wait_time_min']), 1)
            result['avg_processing_time_min'] = round(float(result['avg_processing_time_min']), 1)
            result['avg_total_duration_min'] = round(float(result['avg_total_duration_min']), 1)
            return {"status": "success", "data": result}
        raise HTTPException(status_code=404, detail="Not found")
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


# ==========================================
# 🔥 API جدید برای اجرای ۱۰ کوئری پیشرفته
# ==========================================
@app.get("/api/reports/{report_id}")
def get_advanced_report(report_id: int):
    queries = {
        1: "SELECT pd.process_name AS 'نام فرایند', COUNT(DISTINCT pi.instance_id) AS 'تعداد اجرا', SUM(ac.direct_labor_cost) AS 'هزینه دستمزد', SUM(ac.overhead_cost) AS 'هزینه سربار', SUM(ac.total_cost) AS 'هزینه کل' FROM process_definitions pd JOIN process_instances pi ON pd.process_id = pi.process_id JOIN task_execution_logs tel ON pi.instance_id = tel.instance_id JOIN activity_costs ac ON tel.log_id = ac.log_id GROUP BY pd.process_name ORDER BY SUM(ac.total_cost) DESC;",
        2: "SELECT r.resource_name AS 'نام منبع', r.resource_type AS 'نوع', SUM(tru.usage_hours) AS 'ساعات استفاده', r.hourly_rate AS 'نرخ ساعتی', (SUM(tru.usage_hours) * r.hourly_rate) AS 'ارزش ریالی مصرف' FROM resources r JOIN task_resource_usage tru ON r.resource_id = tru.resource_id GROUP BY r.resource_name, r.resource_type, r.hourly_rate HAVING SUM(tru.usage_hours) > 0 ORDER BY `ارزش ریالی مصرف` DESC;",
        3: "WITH EmployeeStats AS (SELECT CONCAT(e.first_name, ' ', e.last_name) AS full_name, d.dept_name, COUNT(ta.log_id) AS total_tasks, AVG(TIMESTAMPDIFF(MINUTE, tel.started_at, tel.completed_at)) AS avg_time FROM employees e JOIN departments d ON e.dept_id = d.dept_id JOIN task_assignments ta ON e.emp_id = ta.emp_id JOIN task_execution_logs tel ON ta.log_id = tel.log_id GROUP BY e.emp_id, full_name, d.dept_name) SELECT full_name AS 'نام پرسنل', dept_name AS 'دپارتمان', total_tasks AS 'تعداد کار', ROUND(avg_time, 1) AS 'میانگین زمان (دقیقه)', DENSE_RANK() OVER(PARTITION BY dept_name ORDER BY avg_time ASC) AS 'رتبه در دپارتمان' FROM EmployeeStats;",
        4: "SELECT pd.process_name AS 'فرایند', COUNT(sba.alert_id) AS 'کل هشدارها', SUM(CASE WHEN sba.severity = 'LOW' THEN 1 ELSE 0 END) AS 'سطح پایین', SUM(CASE WHEN sba.severity = 'MEDIUM' THEN 1 ELSE 0 END) AS 'سطح متوسط', SUM(CASE WHEN sba.severity = 'HIGH' THEN 1 ELSE 0 END) AS 'سطح بالا', SUM(CASE WHEN sba.severity = 'CRITICAL' THEN 1 ELSE 0 END) AS 'بحران SLA' FROM process_definitions pd JOIN process_instances pi ON pd.process_id = pi.process_id JOIN task_execution_logs tel ON pi.instance_id = tel.instance_id JOIN sla_breach_alerts sba ON tel.log_id = sba.log_id GROUP BY pd.process_name ORDER BY `بحران SLA` DESC;",
        5: "SELECT td.task_name AS 'نام تسک', pd.process_name AS 'فرایند', AVG(TIMESTAMPDIFF(MINUTE, tel.created_at, tel.started_at)) AS 'میانگین معطلی', AVG(TIMESTAMPDIFF(MINUTE, tel.started_at, tel.completed_at)) AS 'میانگین پردازش', td.target_sla_minutes AS 'زمان مجاز' FROM task_definitions td JOIN task_execution_logs tel ON td.task_id = tel.task_id JOIN process_definitions pd ON td.process_id = pd.process_id GROUP BY td.task_name, pd.process_name, td.target_sla_minutes HAVING AVG(TIMESTAMPDIFF(MINUTE, tel.created_at, tel.started_at)) > AVG(TIMESTAMPDIFF(MINUTE, tel.started_at, tel.completed_at));",
        6: "SELECT s.supplier_name AS 'تأمین‌کننده', s.rating AS 'امتیاز کیفی', COUNT(pi.instance_id) AS 'تعداد سفارشات', AVG(TIMESTAMPDIFF(HOUR, pi.started_at, pi.completed_at)) AS 'میانگین زمان تحویل (ساعت)' FROM suppliers s JOIN process_instances pi ON s.supplier_id = pi.supplier_id WHERE pi.process_id = 'proc_p2p' AND pi.status = 'COMPLETED' GROUP BY s.supplier_name, s.rating ORDER BY `میانگین زمان تحویل (ساعت)` DESC;",
        7: "SELECT d.dept_name AS 'دپارتمان', d.budget AS 'بودجه سالانه', COUNT(DISTINCT e.emp_id) AS 'تعداد پرسنل', COUNT(ta.log_id) AS 'حجم کارها' FROM departments d LEFT JOIN employees e ON d.dept_id = e.dept_id LEFT JOIN task_assignments ta ON e.emp_id = ta.emp_id GROUP BY d.dept_name, d.budget ORDER BY COUNT(ta.log_id) DESC;",
        8: "SELECT doc.document_title AS 'نام سند', doc.file_type AS 'فرمت', doc.uploaded_at AS 'تاریخ آپلود', pi.status AS 'وضعیت فرایند', c.company_name AS 'مشتری مرتبط' FROM documents doc JOIN process_instances pi ON doc.instance_id = pi.instance_id LEFT JOIN customers c ON pi.customer_id = c.customer_id WHERE pi.status IN ('CANCELLED', 'RUNNING') ORDER BY doc.uploaded_at DESC;",
        9: "SELECT c.company_name AS 'مشتری', c.customer_type AS 'نوع مشتری', MAX(TIMESTAMPDIFF(HOUR, pi.started_at, pi.completed_at)) AS 'طولانی‌ترین رسیدگی (ساعت)', COUNT(pi.instance_id) AS 'تعداد درخواست‌ها' FROM customers c JOIN process_instances pi ON c.customer_id = pi.customer_id GROUP BY c.company_name, c.customer_type ORDER BY `طولانی‌ترین رسیدگی (ساعت)` DESC;",
        10: "SELECT tel.log_id AS 'کد لاگ', td.task_name AS 'اقدام', CONCAT(e.first_name, ' ', e.last_name) AS 'کارمند', d.dept_name AS 'دپارتمان', ac.total_cost AS 'هزینه', COALESCE(c.company_name, s.supplier_name, 'داخلی') AS 'ذی‌نفع', CASE WHEN TIMESTAMPDIFF(MINUTE, tel.created_at, tel.completed_at) > td.target_sla_minutes THEN 'تأخیر دارد' ELSE 'به موقع' END AS 'وضعیت' FROM task_execution_logs tel JOIN task_definitions td ON tel.task_id = td.task_id JOIN task_assignments ta ON tel.log_id = ta.log_id JOIN employees e ON ta.emp_id = e.emp_id JOIN departments d ON e.dept_id = d.dept_id JOIN process_instances pi ON tel.instance_id = pi.instance_id LEFT JOIN activity_costs ac ON tel.log_id = ac.log_id LEFT JOIN customers c ON pi.customer_id = c.customer_id LEFT JOIN suppliers s ON pi.supplier_id = s.supplier_id ORDER BY tel.log_id DESC LIMIT 10;"
    }

    if report_id not in queries:
        raise HTTPException(status_code=404, detail="گزارش یافت نشد")

    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute(queries[report_id])
        result = cursor.fetchall()
        cursor.close()
        conn.close()

        # پاکسازی داده‌ها برای تبدیل به JSON
        for row in result:
            for key, val in row.items():
                if isinstance(val, Decimal):
                    row[key] = round(float(val), 2)
                elif isinstance(val, (datetime.datetime, datetime.date)):
                    row[key] = str(val)

        return {"status": "success", "data": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))