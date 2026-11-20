-- LONG MOBILE 8.1
-- Запустить в БАЗЕ САЙТА (SITE_DB_*), не в игровой базе.

CREATE TABLE IF NOT EXISTS `sr3_panel_admins` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `username` VARCHAR(40) NOT NULL,
  `password_hash` VARCHAR(255) NOT NULL,
  `display_name` VARCHAR(100) NOT NULL DEFAULT 'Владелец проекта',
  `full_access` TINYINT(1) NOT NULL DEFAULT 1,
  `permissions` TEXT NULL,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `last_login_at` DATETIME NULL,
  `created_at` DATETIME NOT NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_panel_admin_username` (`username`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_panel_login_attempts` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `username` VARCHAR(40) NOT NULL,
  `ip_address` VARCHAR(64) NOT NULL DEFAULT '',
  `attempted_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_panel_attempt` (`username`,`ip_address`,`attempted_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `sr3_settings` (`setting_key`,`setting_value`)
VALUES ('schema_version','8.1.0')
ON DUPLICATE KEY UPDATE `setting_value`=VALUES(`setting_value`);
