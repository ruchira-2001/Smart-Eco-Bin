-- ============================================
-- Smart Eco-Bin Database Schema
-- ============================================

-- Create Database
CREATE DATABASE IF NOT EXISTS smart_eco_bin;
USE smart_eco_bin;

-- ============================================
-- Table: technicians
-- ============================================
CREATE TABLE IF NOT EXISTS technicians (
    id INT AUTO_INCREMENT PRIMARY KEY,
    technician_id VARCHAR(50) NOT NULL UNIQUE,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    specification_area VARCHAR(50),
    assigned_bin_id VARCHAR(20) UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_technician_id (technician_id),
    INDEX idx_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- Table: waste_bins
-- ============================================
CREATE TABLE IF NOT EXISTS waste_bins (
    bin_id VARCHAR(20) PRIMARY KEY,
    location_name VARCHAR(100) NOT NULL,
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    capacity DECIMAL(10, 2) DEFAULT 50.00 COMMENT 'Total bin capacity in kg',
    installation_date DATE,
    status ENUM('ACTIVE', 'INACTIVE', 'MAINTENANCE') DEFAULT 'ACTIVE',
    is_online BOOLEAN DEFAULT TRUE,
    last_ping TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_status (status),
    INDEX idx_online (is_online)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- Table: containers
-- ============================================
CREATE TABLE IF NOT EXISTS containers (
    id INT AUTO_INCREMENT PRIMARY KEY,
    bin_id VARCHAR(20) NOT NULL,
    container_type ENUM('GREEN', 'YELLOW', 'RED') NOT NULL,
    risk_level VARCHAR(50) NOT NULL,
    fill_level_pct DECIMAL(5, 2) DEFAULT 0.00,
    weight_kg DECIMAL(10, 2) DEFAULT 0.00,
    max_capacity_kg DECIMAL(10, 2) DEFAULT 15.00,
    particle_count INT DEFAULT 0 COMMENT 'Air quality sensor reading',
    status ENUM('NORMAL', 'NEARLY_FULL', 'FULL') DEFAULT 'NORMAL',
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (bin_id) REFERENCES waste_bins(bin_id) ON DELETE CASCADE,
    UNIQUE KEY unique_bin_container (bin_id, container_type),
    INDEX idx_bin_id (bin_id),
    INDEX idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- Table: alerts
-- ============================================
CREATE TABLE IF NOT EXISTS alerts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    bin_id VARCHAR(20) NOT NULL,
    container_id INT,
    alert_type ENUM('BIN_FULL', 'HAZARD_DETECTED', 'SENSOR_FAILURE', 'SORTING_JAM') NOT NULL,
    severity ENUM('LOW', 'MEDIUM', 'HIGH') NOT NULL,
    message TEXT NOT NULL,
    status ENUM('NEW', 'ACKNOWLEDGED', 'RESOLVED') DEFAULT 'NEW',
    acknowledged_by INT,
    acknowledged_at TIMESTAMP NULL,
    resolved_by INT,
    resolved_at TIMESTAMP NULL,
    resolution_note TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (bin_id) REFERENCES waste_bins(bin_id) ON DELETE CASCADE,
    FOREIGN KEY (container_id) REFERENCES containers(id) ON DELETE SET NULL,
    FOREIGN KEY (acknowledged_by) REFERENCES technicians(id) ON DELETE SET NULL,
    FOREIGN KEY (resolved_by) REFERENCES technicians(id) ON DELETE SET NULL,
    INDEX idx_bin_id (bin_id),
    INDEX idx_status (status),
    INDEX idx_severity (severity),
    INDEX idx_created_at (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- Table: waste_items
-- ============================================
CREATE TABLE IF NOT EXISTS waste_items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    container_id INT NOT NULL,
    item_name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL COMMENT 'E-Waste, Plastic, Metal, Organic, etc.',
    hazards_probability ENUM('LOW', 'MEDIUM', 'HIGH') NOT NULL COMMENT 'Toxicity/risk classification',
    classification_confidence DECIMAL(3, 2) COMMENT 'AI confidence score (0.00-1.00)',
    detected_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (container_id) REFERENCES containers(id) ON DELETE CASCADE,
    INDEX idx_container_id (container_id),
    INDEX idx_detected_at (detected_at DESC),
    INDEX idx_hazards (hazards_probability)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- Table: complaints
-- ============================================
CREATE TABLE IF NOT EXISTS complaints (
    id INT AUTO_INCREMENT PRIMARY KEY,
    bin_id VARCHAR(20) NOT NULL,
    category ENUM('BIN_DAMAGED', 'BIN_FULL', 'ODOR', 'OTHER') NOT NULL,
    description TEXT NOT NULL,
    status ENUM('NEW', 'IN_PROGRESS', 'RESOLVED') DEFAULT 'NEW',
    assigned_to INT,
    resolved_note TEXT,
    submitted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    resolved_at TIMESTAMP NULL,
    FOREIGN KEY (bin_id) REFERENCES waste_bins(bin_id) ON DELETE CASCADE,
    FOREIGN KEY (assigned_to) REFERENCES technicians(id) ON DELETE SET NULL,
    INDEX idx_bin_id (bin_id),
    INDEX idx_status (status),
    INDEX idx_submitted_at (submitted_at DESC)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
