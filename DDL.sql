-- ۱. ایجاد و انتخاب پایگاه داده
CREATE DATABASE IF NOT EXISTS smart_bpm_analytics 
CHARACTER SET utf8mb4 
COLLATE utf8mb4_unicode_ci;

USE smart_bpm_analytics;

-- پاک‌سازی جداول قدیمی در صورت وجود (به ترتیب عکس وابستگی‌ها)
DROP TABLE IF EXISTS sla_breach_alerts;
DROP TABLE IF EXISTS activity_costs;
DROP TABLE IF EXISTS task_resource_usage;
DROP TABLE IF EXISTS task_assignments;
DROP TABLE IF EXISTS task_execution_logs;
DROP TABLE IF EXISTS documents;
DROP TABLE IF EXISTS process_instances;
DROP TABLE IF EXISTS employees;
DROP TABLE IF EXISTS task_definitions;
DROP TABLE IF EXISTS resources;
DROP TABLE IF EXISTS suppliers;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS roles;
DROP TABLE IF EXISTS departments;
DROP TABLE IF EXISTS process_definitions;

-- ==========================================
-- فاز ۱: جداول مستقل (پایه و تعاریف)
-- ==========================================

-- ۱. تعریف فرایندها
CREATE TABLE process_definitions (
    process_id VARCHAR(50) PRIMARY KEY,
    process_name VARCHAR(150) NOT NULL,
    description TEXT,
    bpmn_xml LONGTEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ۲. دپارتمان‌های سازمانی
CREATE TABLE departments (
    dept_id INT AUTO_INCREMENT PRIMARY KEY,
    dept_name VARCHAR(100) NOT NULL,
    manager_name VARCHAR(100),
    budget DECIMAL(15, 2) DEFAULT 0.00
) ENGINE=InnoDB;

-- ۳. نقش‌های سیستمی
CREATE TABLE roles (
    role_id INT AUTO_INCREMENT PRIMARY KEY,
    role_name VARCHAR(100) NOT NULL,
    access_level VARCHAR(50) DEFAULT 'Standard'
) ENGINE=InnoDB;

-- ۴. مشتریان (ذی‌نفعان خارجی)
CREATE TABLE customers (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    company_name VARCHAR(150) NOT NULL,
    contact_email VARCHAR(100),
    phone VARCHAR(20),
    customer_type ENUM('B2B', 'B2C', 'GOV') DEFAULT 'B2B'
) ENGINE=InnoDB;

-- ۵. تأمین‌کنندگان (ذی‌نفعان خارجی)
CREATE TABLE suppliers (
    supplier_id INT AUTO_INCREMENT PRIMARY KEY,
    supplier_name VARCHAR(150) NOT NULL,
    rating DECIMAL(3, 2) DEFAULT 5.00,
    city VARCHAR(50)
) ENGINE=InnoDB;

-- ۶. منابع سازمانی (ماشین‌آلات/سیستم‌ها)
CREATE TABLE resources (
    resource_id INT AUTO_INCREMENT PRIMARY KEY,
    resource_name VARCHAR(100) NOT NULL,
    resource_type ENUM('Software', 'Hardware', 'Human', 'Machinery') NOT NULL,
    hourly_rate DECIMAL(10, 2) DEFAULT 0.00
) ENGINE=InnoDB;


-- ==========================================
-- فاز ۲: جداول وابسته سطح اول
-- ==========================================

-- ۷. تعریف تسک‌ها و SLA مربوطه
CREATE TABLE task_definitions (
    task_id VARCHAR(50) PRIMARY KEY,
    process_id VARCHAR(50) NOT NULL,
    task_name VARCHAR(150) NOT NULL,
    target_sla_minutes INT NOT NULL,
    FOREIGN KEY (process_id) REFERENCES process_definitions(process_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ۸. کارمندان
CREATE TABLE employees (
    emp_id INT AUTO_INCREMENT PRIMARY KEY,
    dept_id INT NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE,
    hire_date DATE,
    FOREIGN KEY (dept_id) REFERENCES departments(dept_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ۹. نمونه‌های اجرا شده فرایند (Process Instances)
CREATE TABLE process_instances (
    instance_id INT AUTO_INCREMENT PRIMARY KEY,
    process_id VARCHAR(50) NOT NULL,
    customer_id INT NULL,
    supplier_id INT NULL,
    status ENUM('RUNNING', 'COMPLETED', 'CANCELLED') DEFAULT 'RUNNING',
    started_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    completed_at DATETIME NULL,
    FOREIGN KEY (process_id) REFERENCES process_definitions(process_id) ON DELETE CASCADE,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id) ON DELETE SET NULL,
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ۱۰. اسناد پیوست شده به فرایند
CREATE TABLE documents (
    doc_id INT AUTO_INCREMENT PRIMARY KEY,
    instance_id INT NOT NULL,
    document_title VARCHAR(150) NOT NULL,
    file_type VARCHAR(20),
    uploaded_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (instance_id) REFERENCES process_instances(instance_id) ON DELETE CASCADE
) ENGINE=InnoDB;


-- ==========================================
-- فاز ۳: هسته لاگ‌گیری و جداول رابطه/عملیاتی
-- ==========================================

-- ۱۱. لاگ اجرا و زمان‌بندی تسک‌ها (مهم‌ترین جدول سیستم)
CREATE TABLE task_execution_logs (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    instance_id INT NOT NULL,
    task_id VARCHAR(50) NOT NULL,
    created_at DATETIME NOT NULL,  -- زمان ورود به کارتابل
    started_at DATETIME NOT NULL,  -- زمان شروع واقعی کار
    completed_at DATETIME NOT NULL,-- زمان پایان کار
    status ENUM('COMPLETED', 'FAILED', 'PENDING') DEFAULT 'COMPLETED',
    FOREIGN KEY (instance_id) REFERENCES process_instances(instance_id) ON DELETE CASCADE,
    FOREIGN KEY (task_id) REFERENCES task_definitions(task_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ۱۲. تخصیص تسک به کارمند و نقش (جدول واسط / Assignment)
CREATE TABLE task_assignments (
    assignment_id INT AUTO_INCREMENT PRIMARY KEY,
    log_id INT NOT NULL,
    emp_id INT NOT NULL,
    role_id INT NOT NULL,
    assigned_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (log_id) REFERENCES task_execution_logs(log_id) ON DELETE CASCADE,
    FOREIGN KEY (emp_id) REFERENCES employees(emp_id) ON DELETE CASCADE,
    FOREIGN KEY (role_id) REFERENCES roles(role_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ۱۳. میزان مصرف منابع در هر تسک
CREATE TABLE task_resource_usage (
    usage_id INT AUTO_INCREMENT PRIMARY KEY,
    log_id INT NOT NULL,
    resource_id INT NOT NULL,
    usage_hours DECIMAL(5, 2) NOT NULL,
    FOREIGN KEY (log_id) REFERENCES task_execution_logs(log_id) ON DELETE CASCADE,
    FOREIGN KEY (resource_id) REFERENCES resources(resource_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ۱۴. هزینه‌یابی فعالیت‌ها (Activity-Based Costing)
CREATE TABLE activity_costs (
    cost_id INT AUTO_INCREMENT PRIMARY KEY,
    log_id INT NOT NULL,
    direct_labor_cost DECIMAL(10, 2) DEFAULT 0.00,
    overhead_cost DECIMAL(10, 2) DEFAULT 0.00,
    total_cost DECIMAL(10, 2) GENERATED ALWAYS AS (direct_labor_cost + overhead_cost) STORED,
    FOREIGN KEY (log_id) REFERENCES task_execution_logs(log_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ۱۵. هشدارها و هشدارهای تخطی از SLA
CREATE TABLE sla_breach_alerts (
    alert_id INT AUTO_INCREMENT PRIMARY KEY,
    log_id INT NOT NULL,
    delay_minutes INT NOT NULL,
    severity ENUM('LOW', 'MEDIUM', 'HIGH', 'CRITICAL') NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (log_id) REFERENCES task_execution_logs(log_id) ON DELETE CASCADE
) ENGINE=InnoDB;