CREATE OR REPLACE VIEW view_task_analytics AS
SELECT 
    td.task_id,
    td.task_name,
    td.target_sla_minutes,
    COUNT(tel.log_id) AS total_executions,
    
    -- متوسط زمان معطلی (Wait Time) - به دقیقه
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, tel.created_at, tel.started_at)), 1) AS avg_wait_time_min,
    
    -- متوسط زمان انجام (Processing Time) - به دقیقه
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, tel.started_at, tel.completed_at)), 1) AS avg_processing_time_min,
    
    -- متوسط زمان کل چرخه تسک (Cycle Time)
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, tel.created_at, tel.completed_at)), 1) AS avg_total_duration_min

FROM task_definitions td
JOIN task_execution_logs tel ON td.task_id = tel.task_id
WHERE tel.status = 'COMPLETED'
GROUP BY td.task_id, td.task_name, td.target_sla_minutes;