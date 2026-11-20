-- LONG MOBILE 9.0
-- Удаляет режим техработ сайта и обновляет версию схемы.
-- Можно импортировать через phpMyAdmin. Таблицы игры не изменяются.

SET NAMES utf8mb4;

DELETE FROM `sr3_settings`
WHERE `setting_key` IN ('site_maintenance_enabled','site_maintenance_message');

INSERT INTO `sr3_settings` (`setting_key`,`setting_value`) VALUES
('schema_version','9.0.0')
ON DUPLICATE KEY UPDATE `setting_value`=VALUES(`setting_value`);
