SELECT 
    c.company_name AS 'مشتری',
    c.customer_type AS 'نوع مشتری',
    MAX(TIMESTAMPDIFF(HOUR, pi.started_at, pi.completed_at)) AS 'طولانی‌ترین زمان رسیدگی (ساعت)',
    COUNT(pi.instance_id) AS 'تعداد درخواست‌ها'
FROM customers c
JOIN process_instances pi ON c.customer_id = pi.customer_id
GROUP BY c.customer_id, c.company_name, c.customer_type
ORDER BY 'طولانی‌ترین زمان رسیدگی (ساعت)' DESC;