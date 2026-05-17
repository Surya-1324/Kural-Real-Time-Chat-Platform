-- ─────────────────────────────────────────────────────────────────────────────
-- Kural Chat Platform – Database Schema
-- MySQL 8.0+
-- ─────────────────────────────────────────────────────────────────────────────

CREATE DATABASE IF NOT EXISTS kural_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE kural_db;

-- ─── Users ───────────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS users (
    id            BIGINT AUTO_INCREMENT PRIMARY KEY,
    username      VARCHAR(50)  NOT NULL UNIQUE,
    email         VARCHAR(255) NOT NULL UNIQUE,
    password      VARCHAR(255) NOT NULL,
    display_name  VARCHAR(100),
    avatar_url    VARCHAR(500),
    fcm_token     VARCHAR(500),
    role          ENUM('USER', 'ADMIN') NOT NULL DEFAULT 'USER',
    online_status ENUM('ONLINE', 'OFFLINE', 'AWAY') NOT NULL DEFAULT 'OFFLINE',
    last_seen     DATETIME,
    created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ─── Chat Rooms ───────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS chat_rooms (
    id         BIGINT AUTO_INCREMENT PRIMARY KEY,
    room_name  VARCHAR(100),
    room_type  ENUM('DIRECT', 'GROUP') NOT NULL,
    created_by BIGINT,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ─── Room Members (Many-to-Many) ──────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS room_members (
    room_id BIGINT NOT NULL,
    user_id BIGINT NOT NULL,
    PRIMARY KEY (room_id, user_id),
    FOREIGN KEY (room_id) REFERENCES chat_rooms(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ─── Messages ─────────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS messages (
    id           BIGINT AUTO_INCREMENT PRIMARY KEY,
    sender_id    BIGINT NOT NULL,
    room_id      BIGINT NOT NULL,
    content      TEXT NOT NULL,
    message_type ENUM('TEXT', 'IMAGE', 'FILE', 'SYSTEM') NOT NULL DEFAULT 'TEXT',
    status       ENUM('SENT', 'DELIVERED', 'READ') NOT NULL DEFAULT 'SENT',
    created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (sender_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (room_id)   REFERENCES chat_rooms(id) ON DELETE CASCADE,
    INDEX idx_room_created (room_id, created_at),
    INDEX idx_sender       (sender_id)
) ENGINE=InnoDB;

-- ─── Sample Data (Development) ────────────────────────────────────────────────
-- Password for all test users is: password123 (BCrypt hashed)
INSERT INTO users (username, email, password, display_name, role) VALUES
('surya',   'surya@kural.dev',   '$2a$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2uheWG/igi.', 'Surya M', 'ADMIN'),
('testuser','test@kural.dev',    '$2a$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2uheWG/igi.', 'Test User', 'USER');
