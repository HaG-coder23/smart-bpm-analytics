-- ۱. ایجاد دیتابیس
CREATE DATABASE IF NOT EXISTS smart_bpm_analytics
  CHARACTER SET utf8mb4 
  COLLATE utf8mb4_unicode_ci;

USE smart_bpm_analytics;

-- ۲. جدول تعاریف فرایند
CREATE TABLE process_definitions (
    process_id VARCHAR(50) PRIMARY KEY,
    process_name VARCHAR(100) NOT NULL,
    bpmn_xml TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ۳. جدول تعاریف تسک‌ها
CREATE TABLE task_definitions (
    task_id VARCHAR(50) PRIMARY KEY,
    process_id VARCHAR(50) NOT NULL,
    task_name VARCHAR(100) NOT NULL,
    target_sla_minutes INT NOT NULL,
    FOREIGN KEY (process_id) REFERENCES process_definitions(process_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ۴. جدول نمونه‌های اجرایی فرایند
CREATE TABLE process_instances (
    instance_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    process_id VARCHAR(50) NOT NULL,
    status VARCHAR(20) DEFAULT 'RUNNING',
    started_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ended_at TIMESTAMP NULL,
    FOREIGN KEY (process_id) REFERENCES process_definitions(process_id)
) ENGINE=InnoDB;

-- ۵. جدول لاگ‌های زمانی اجرای تسک‌ها
CREATE TABLE task_execution_logs (
    log_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    instance_id BIGINT NOT NULL,
    task_id VARCHAR(50) NOT NULL,
    created_at TIMESTAMP NOT NULL,
    started_at TIMESTAMP NULL,
    completed_at TIMESTAMP NULL,
    status VARCHAR(20) DEFAULT 'PENDING',
    FOREIGN KEY (instance_id) REFERENCES process_instances(instance_id) ON DELETE CASCADE,
    FOREIGN KEY (task_id) REFERENCES task_definitions(task_id)
) ENGINE=InnoDB;