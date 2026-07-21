USE smart_bpm_analytics;

-- ۱. افزودن تعریف فرایندهای O2C و CRM
INSERT INTO process_definitions (process_id, process_name, bpmn_xml) VALUES 
('proc_o2c', 'فرایند سفارش تا دریافت وجه (Order-to-Cash)', '<xml>O2C</xml>'),
('proc_crm', 'فرایند رسیدگی به شکایات مشتریان (CRM)', '<xml>CRM</xml>');

-- ۲. افزودن تسک‌های فرایند O2C
INSERT INTO task_definitions (task_id, process_id, task_name, target_sla_minutes) VALUES 
('o2c_create_order', 'proc_o2c', 'ثبت سفارش مشتری', 10),
('o2c_credit_check', 'proc_o2c', 'اعتبارسنجی مالی مشتری', 30),
('o2c_shipment', 'proc_o2c', 'ارسال و تحویل کالا', 120),
('o2c_invoicing', 'proc_o2c', 'صدور فاکتور و تسویه', 15);

-- ۳. افزودن تسک‌های فرایند CRM
INSERT INTO task_definitions (task_id, process_id, task_name, target_sla_minutes) VALUES 
('crm_log_ticket', 'proc_crm', 'ثبت تیکت شکایت', 5),
('crm_investigate', 'proc_crm', 'بررسی کارشناسی تیکت', 60),
('crm_response', 'proc_crm', 'ارائه پاسخ به مشتری', 20);

-- ۴. نمونه‌های اجرا (Instances) برای O2C و CRM
INSERT INTO process_instances (instance_id, process_id, status, started_at) VALUES 
(201, 'proc_o2c', 'COMPLETED', '2026-07-21 10:00:00'),
(301, 'proc_crm', 'COMPLETED', '2026-07-21 11:00:00');

-- ۵. لاگ‌های زمانی (ایجاد گلوگاه در O2C روی «ارسال کالا» و در CRM روی «بررسی کارشناسی»)
INSERT INTO task_execution_logs (instance_id, task_id, created_at, started_at, completed_at, status) VALUES 
-- O2C Logs
(201, 'o2c_create_order', '2026-07-21 10:00:00', '2026-07-21 10:02:00', '2026-07-21 10:08:00', 'COMPLETED'),
(201, 'o2c_credit_check', '2026-07-21 10:08:00', '2026-07-21 10:15:00', '2026-07-21 10:35:00', 'COMPLETED'),
(201, 'o2c_shipment',     '2026-07-21 10:35:00', '2026-07-21 14:00:00', '2026-07-21 18:00:00', 'COMPLETED'), -- گلوگاه O2C (۴۴۵ دقیقه!)
(201, 'o2c_invoicing',    '2026-07-21 18:00:00', '2026-07-21 18:05:00', '2026-07-21 18:18:00', 'COMPLETED'),

-- CRM Logs
(301, 'crm_log_ticket',  '2026-07-21 11:00:00', '2026-07-21 11:01:00', '2026-07-21 11:05:00', 'COMPLETED'),
(301, 'crm_investigate', '2026-07-21 11:05:00', '2026-07-21 13:30:00', '2026-07-21 15:30:00', 'COMPLETED'), -- گلوگاه CRM (۲۶۵ دقیقه!)
(301, 'crm_response',    '2026-07-21 15:30:00', '2026-07-21 15:35:00', '2026-07-21 15:50:00', 'COMPLETED');