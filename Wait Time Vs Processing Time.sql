SELECT 
    td.task_name AS 'نام تسک',
    pd.process_name AS 'فرایند',
    AVG(TIMESTAMPDIFF(MINUTE, tel.created_at, tel.started_at)) AS 'میانگین زمان معطلی (Wait)',
    AVG(TIMESTAMPDIFF(MINUTE, tel.started_at, tel.completed_at)) AS 'میانگین زمان پردازش (Process)',
    td.target_sla_minutes AS 'زمان مجاز (SLA)'
FROM task_definitions td
JOIN task_execution_logs tel ON td.task_id = tel.task_id
JOIN process_definitions pd ON td.process_id = pd.process_id
GROUP BY td.task_id, td.task_name, pd.process_name, td.target_sla_minutes
HAVING AVG(TIMESTAMPDIFF(MINUTE, tel.created_at, tel.started_at)) > AVG(TIMESTAMPDIFF(MINUTE, tel.started_at, tel.completed_at));