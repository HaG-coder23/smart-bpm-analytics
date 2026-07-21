from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
import mysql.connector

# ایجاد اپلیکیشن FastAPI با عنوان جدید
app = FastAPI(title="Smart BPM Analytics API (Enterprise Edition)")

# تنظیمات CORS برای ارتباط بدون مشکل فرانت‌اند با بک‌اند
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# تابع اتصال به دیتابیس جدید ۱۵ جدولی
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


# ۱. دریافت لیست تمام فرایندهای سازمان از جدول جدید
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


# ۲. تحلیل کلان یک فرایند (محاسبات زنده زمان‌ها روی جداول جدید)
@app.get("/api/analytics/process/{process_id}")
def get_process_analytics(process_id: str):
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        # کوئری پیشرفته ترکیب جدول تعاریف و لاگ‌ها
        query = """
            SELECT 
                td.task_id, 
                td.task_name, 
                td.target_sla_minutes,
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

        # تبدیل Decimalهای MySQL به Float برای جلوگیری از خطای فرمت JSON
        for row in result:
            row['avg_wait_time_min'] = round(float(row['avg_wait_time_min']), 1)
            row['avg_processing_time_min'] = round(float(row['avg_processing_time_min']), 1)
            row['avg_total_duration_min'] = round(float(row['avg_total_duration_min']), 1)

        return {"status": "success", "data": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


# ۳. تحلیل دقیق یک تسک خاص (موقع کلیک روی المان BPMN)
@app.get("/api/analytics/tasks/{task_id}")
def get_task_analytics(task_id: str):
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        query = """
            SELECT 
                td.task_id, 
                td.task_name, 
                td.target_sla_minutes,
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

        if not result:
            raise HTTPException(status_code=404, detail="تسک مورد نظر یافت نشد")

        # تبدیل نوع داده برای JSON
        result['avg_wait_time_min'] = round(float(result['avg_wait_time_min']), 1)
        result['avg_processing_time_min'] = round(float(result['avg_processing_time_min']), 1)
        result['avg_total_duration_min'] = round(float(result['avg_total_duration_min']), 1)

        return {"status": "success", "data": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))