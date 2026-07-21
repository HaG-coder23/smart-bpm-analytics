USE smart_bpm_analytics;

-- ۱. ثبت تعریف فرایند خرید
INSERT INTO process_definitions (process_id, process_name, bpmn_xml) 
VALUES ('proc_procurement', 'فرایند تدارکات و خرید', '<xml>...BPMN Structure...</xml>');

-- ۲. ثبت تسک‌های روی نقشه به همراه زمان مجاز SLA (به دقیقه)
INSERT INTO task_definitions (task_id, process_id, task_name, target_sla_minutes) VALUES 
('task_submit_req', 'proc_procurement', 'ثبت درخواست خرید', 15),
('task_mgr_approve', 'proc_procurement', 'تأیید مدیر واحد', 120),
('task_finance_pay', 'proc_procurement', 'پرداخت و تسویه مالی', 60);

-- ۳. ایجاد ۲ درخواست خرید آزمایشی (Process Instances)
INSERT INTO process_instances (instance_id, process_id, status, started_at, ended_at) VALUES 
(101, 'proc_procurement', 'COMPLETED', '2026-07-20 08:00:00', '2026-07-20 18:00:00'),
(102, 'proc_procurement', 'COMPLETED', '2026-07-21 09:00:00', '2026-07-21 21:00:00');

-- ۴. ثبت لاگ‌های زمانی (ایجاد گلوگاه تعمدی روی task_mgr_approve)
INSERT INTO task_execution_logs (instance_id, task_id, created_at, started_at, completed_at, status) VALUES 
-- درخواست ۱۰۱
(101, 'task_submit_req', '2026-07-20 08:00:00', '2026-07-20 08:02:00', '2026-07-20 08:10:00', 'COMPLETED'),
(101, 'task_mgr_approve', '2026-07-20 08:10:00', '2026-07-20 14:00:00', '2026-07-20 16:30:00', 'COMPLETED'), -- ۵ ساعت و نیم معطلی!
(101, 'task_finance_pay', '2026-07-20 16:30:00', '2026-07-20 16:40:00', '2026-07-20 18:00:00', 'COMPLETED'),

-- درخواست ۱۰۲
(102, 'task_submit_req', '2026-07-21 09:00:00', '2026-07-21 09:05:00', '2026-07-21 09:12:00', 'COMPLETED'),
(102, 'task_mgr_approve', '2026-07-21 09:12:00', '2026-07-21 18:00:00', '2026-07-21 20:00:00', 'COMPLETED'), -- نزدیک به ۹ ساعت معطلی!
(102, 'task_finance_pay', '2026-07-21 20:00:00', '2026-07-21 20:15:00', '2026-07-21 21:00:00', 'COMPLETED');