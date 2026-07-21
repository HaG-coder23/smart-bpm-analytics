from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
import mysql.connector

app = FastAPI(title="Smart BPM Analytics API")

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
        password="1234", # <-- رمز عبور خود را وارد کنید
        database="smart_bpm_analytics"
    )

@app.get("/", response_class=FileResponse)
def read_root():
    return FileResponse("index.html")

# ۱. دریافت لیست تمام فرایندها (برای منو)
@app.get("/api/processes")
def get_processes():
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT process_id, process_name FROM process_definitions;")
        result = cursor.fetchall()
        cursor.close()
        conn.close()
        return {"status": "success", "data": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# ۲. دریافت تحلیل کلان تمام تسک‌های یک فرایند (برای نمودار)
@app.get("/api/analytics/process/{process_id}")
def get_process_analytics(process_id: str):
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        query = """
            SELECT v.* 
            FROM view_task_analytics v
            JOIN task_definitions t ON v.task_id = t.task_id
            WHERE t.process_id = %s
            ORDER BY v.avg_total_duration_min DESC;
        """
        cursor.execute(query, (process_id,))
        result = cursor.fetchall()
        cursor.close()
        conn.close()
        return {"status": "success", "data": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# ۳. دریافت تحلیل یک تسک خاص (موقع کلیک روی المان BPMN)
@app.get("/api/analytics/tasks/{task_id}")
def get_task_analytics(task_id: str):
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT * FROM view_task_analytics WHERE task_id = %s;", (task_id,))
        result = cursor.fetchone()
        cursor.close()
        conn.close()
        if not result:
            raise HTTPException(status_code=404, detail="Task not found")
        return {"status": "success", "data": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))