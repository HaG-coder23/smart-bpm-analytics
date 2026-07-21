SELECT 
    pd.process_name AS 'فرایند',
    COUNT(sba.alert_id) AS 'کل هشدارها',
    SUM(CASE WHEN sba.severity = 'LOW' THEN 1 ELSE 0 END) AS 'اخطار سطح پایین',
    SUM(CASE WHEN sba.severity = 'MEDIUM' THEN 1 ELSE 0 END) AS 'اخطار متوسط',
    SUM(CASE WHEN sba.severity = 'HIGH' THEN 1 ELSE 0 END) AS 'اخطار بالا',
    SUM(CASE WHEN sba.severity = 'CRITICAL' THEN 1 ELSE 0 END) AS 'بحران SLA'
FROM process_definitions pd
JOIN process_instances pi ON pd.process_id = pi.process_id
JOIN task_execution_logs tel ON pi.instance_id = tel.instance_id
JOIN sla_breach_alerts sba ON tel.log_id = sba.log_id
GROUP BY pd.process_name
ORDER BY 'بحران SLA' DESC;