SELECT 
    d.dept_name AS 'دپارتمان',
    d.budget AS 'بودجه سالانه',
    COUNT(DISTINCT e.emp_id) AS 'تعداد پرسنل',
    COUNT(ta.log_id) AS 'حجم کارهای انجام شده'
FROM departments d
LEFT JOIN employees e ON d.dept_id = e.dept_id
LEFT JOIN task_assignments ta ON e.emp_id = ta.emp_id
GROUP BY d.dept_id, d.dept_name, d.budget
ORDER BY COUNT(ta.log_id) DESC;