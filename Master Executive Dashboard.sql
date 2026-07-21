SELECT 
    tel.log_id AS 'کد لاگ',
    td.task_name AS 'نام اقدام',
    CONCAT(e.first_name, ' ', e.last_name) AS 'اقدام‌کننده',
    d.dept_name AS 'دپارتمان',
    ac.total_cost AS 'هزینه اقدام',
    COALESCE(c.company_name, s.supplier_name, 'داخلی') AS 'ذی‌نفع',
    CASE 
        WHEN TIMESTAMPDIFF(MINUTE, tel.created_at, tel.completed_at) > td.target_sla_minutes THEN '⚠️ تأخیر دارد'
        ELSE '✅ به موقع'
    END AS 'وضعیت SLA'
FROM task_execution_logs tel
JOIN task_definitions td ON tel.task_id = td.task_id
JOIN task_assignments ta ON tel.log_id = ta.log_id
JOIN employees e ON ta.emp_id = e.emp_id
JOIN departments d ON e.dept_id = d.dept_id
JOIN process_instances pi ON tel.instance_id = pi.instance_id
LEFT JOIN activity_costs ac ON tel.log_id = ac.log_id
LEFT JOIN customers c ON pi.customer_id = c.customer_id
LEFT JOIN suppliers s ON pi.supplier_id = s.supplier_id
ORDER BY tel.log_id DESC
LIMIT 10;