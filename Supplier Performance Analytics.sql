SELECT 
    s.supplier_name AS 'نام تأمین‌کننده',
    s.rating AS 'امتیاز کیفی',
    COUNT(pi.instance_id) AS 'تعداد سفارشات',
    AVG(TIMESTAMPDIFF(HOUR, pi.started_at, pi.completed_at)) AS 'میانگین زمان تحویل سفارش (ساعت)'
FROM suppliers s
JOIN process_instances pi ON s.supplier_id = pi.supplier_id
WHERE pi.process_id = 'proc_p2p' AND pi.status = 'COMPLETED'
GROUP BY s.supplier_id, s.supplier_name, s.rating
ORDER BY 'میانگین زمان تحویل سفارش (ساعت)' DESC;