WITH EmployeeStats AS (
    SELECT 
        e.emp_id,
        CONCAT(e.first_name, ' ', e.last_name) AS full_name,
        d.dept_name,
        COUNT(ta.log_id) AS total_tasks,
        AVG(TIMESTAMPDIFF(MINUTE, tel.started_at, tel.completed_at)) AS avg_processing_time
    FROM employees e
    JOIN departments d ON e.dept_id = d.dept_id
    JOIN task_assignments ta ON e.emp_id = ta.emp_id
    JOIN task_execution_logs tel ON ta.log_id = tel.log_id
    GROUP BY e.emp_id, full_name, d.dept_name
)
SELECT 
    full_name AS 'نام پرسنل',
    dept_name AS 'دپارتمان',
    total_tasks AS 'تعداد کار انجام شده',
    ROUND(avg_processing_time, 1) AS 'میانگین زمان انجام (دقیقه)',
    DENSE_RANK() OVER(PARTITION BY dept_name ORDER BY avg_processing_time ASC) AS 'رتبه در دپارتمان'
FROM EmployeeStats;