-- 青光眼数据可视化系统 - 数据库建表脚本
CREATE DATABASE IF NOT EXISTS glaucoma_viz DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE glaucoma_viz;

DROP TABLE IF EXISTS patient_complication;
DROP TABLE IF EXISTS patient_medication;
DROP TABLE IF EXISTS patient_symptom;
DROP TABLE IF EXISTS patient;

CREATE TABLE patient (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(50) NOT NULL COMMENT '患者姓名',
    age INT NOT NULL COMMENT '年龄',
    gender VARCHAR(10) NOT NULL COMMENT '性别',
    glaucoma_type VARCHAR(50) NOT NULL COMMENT '青光眼类型',
    iop DOUBLE COMMENT '眼压(mmHg)',
    cup_disc_ratio DOUBLE COMMENT '杯盘比',
    rnfl_thickness DOUBLE COMMENT 'RNFL厚度(µm)',
    corneal_thickness DOUBLE COMMENT '角膜厚度(µm)',
    family_history TINYINT DEFAULT 0 COMMENT '家族史 0-无 1-有',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_glaucoma_type (glaucoma_type),
    INDEX idx_age (age)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='患者基本信息表';

CREATE TABLE patient_symptom (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL COMMENT '患者ID',
    symptom_name VARCHAR(50) NOT NULL COMMENT '症状名称',
    INDEX idx_patient_id (patient_id),
    INDEX idx_symptom_name (symptom_name),
    FOREIGN KEY (patient_id) REFERENCES patient(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='患者症状关联表';

CREATE TABLE patient_medication (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL COMMENT '患者ID',
    medication_name VARCHAR(50) NOT NULL COMMENT '药物名称',
    INDEX idx_patient_id (patient_id),
    INDEX idx_medication_name (medication_name),
    FOREIGN KEY (patient_id) REFERENCES patient(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='患者用药关联表';

CREATE TABLE patient_complication (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL COMMENT '患者ID',
    complication_name VARCHAR(50) NOT NULL COMMENT '并发症名称',
    INDEX idx_patient_id (patient_id),
    INDEX idx_complication_name (complication_name),
    FOREIGN KEY (patient_id) REFERENCES patient(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='患者并发症关联表';
