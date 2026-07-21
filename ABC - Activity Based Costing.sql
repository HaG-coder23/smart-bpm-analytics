SELECT 
    pd.process_name AS 'نام فرایند',
    COUNT(DISTINCT pi.instance_id) AS 'تعداد اجرا',
    SUM(ac.direct_labor_cost) AS 'مجموع هزینه دستمزد',
    SUM(ac.overhead_cost) AS 'مجموع هزینه سربار',
    SUM(ac.total_cost) AS 'هزینه کل فرایند'
FROM process_definitions pd
JOIN process_instances pi ON pd.process_id = pi.process_id
JOIN task_execution_logs tel ON pi.instance_id = tel.instance_id
JOIN activity_costs ac ON tel.log_id = ac.log_id
GROUP BY pd.process_id, pd.process_name
ORDER BY SUM(ac.total_cost) DESC;