SELECT 
    r.resource_name AS 'نام منبع',
    r.resource_type AS 'نوع منبع',
    SUM(tru.usage_hours) AS 'مجموع ساعات استفاده',
    r.hourly_rate AS 'نرخ ساعتی',
    (SUM(tru.usage_hours) * r.hourly_rate) AS 'ارزش ریالی مصرف'
FROM resources r
JOIN task_resource_usage tru ON r.resource_id = tru.resource_id
GROUP BY r.resource_id, r.resource_name, r.resource_type, r.hourly_rate
HAVING SUM(tru.usage_hours) > 0
ORDER BY 'ارزش ریالی مصرف' DESC;