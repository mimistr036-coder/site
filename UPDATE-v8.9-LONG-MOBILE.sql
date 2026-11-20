-- LONG MOBILE 8.9
-- Можно импортировать вручную. При первом открытии сайт также создаёт таблицу автоматически.

CREATE TABLE IF NOT EXISTS `sr3_analytics_daily` (
  `visit_date` DATE NOT NULL,
  `page_key` VARCHAR(80) NOT NULL,
  `device_type` VARCHAR(20) NOT NULL DEFAULT 'unknown',
  `referrer_host` VARCHAR(120) NOT NULL DEFAULT 'direct',
  `views` INT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (`visit_date`,`page_key`,`device_type`,`referrer_host`),
  KEY `idx_analytics_date` (`visit_date`),
  KEY `idx_analytics_page` (`page_key`,`visit_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `sr3_settings` (`setting_key`,`setting_value`) VALUES
('nav_show_servers','1'),
('nav_show_news','1'),
('nav_show_rating','1'),
('nav_show_shop','1'),
('announcement_enabled','0'),
('announcement_text',''),
('announcement_link',''),
('announcement_button','Подробнее'),
('site_maintenance_enabled','0'),
('site_maintenance_message','Мы устанавливаем обновление. Сайт скоро вернётся.'),
('analytics_enabled','1'),
('panel_session_version','1'),
('schema_version','8.9.0')
ON DUPLICATE KEY UPDATE `setting_value`=VALUES(`setting_value`);
