SELECT 
    doc.document_title AS 'نام سند',
    doc.file_type AS 'فرمت',
    doc.uploaded_at AS 'تاریخ آپلود',
    pi.status AS 'وضعیت فرایند',
    c.company_name AS 'مشتری مرتبط'
FROM documents doc
JOIN process_instances pi ON doc.instance_id = pi.instance_id
LEFT JOIN customers c ON pi.customer_id = c.customer_id
WHERE pi.status IN ('CANCELLED', 'RUNNING')
ORDER BY doc.uploaded_at DESC;