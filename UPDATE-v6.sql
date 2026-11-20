-- UNITY RUSSIA 6.0.0 — CRMP visual update
-- Run this file only if automatic schema migration is disabled.

INSERT INTO sr3_settings (setting_key, setting_value) VALUES
('site_name', 'UNITY RUSSIA'),
('site_tagline', 'Твоя история начинается здесь'),
('favicon_image', 'assets/img/favicon.png'),
('hero_title', 'UNITY RUSSIA'),
('primary_color', '#FF7B2E'),
('background_color', '#0B0B0D'),
('schema_version', '6.0.0')
ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value);

UPDATE sr3_servers SET accent_color = '#FF7B2E';

-- Legacy public brand cleanup. These source strings are intentionally present only for migration.
UPDATE sr3_settings SET setting_value = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(setting_value,
CONCAT('SMART',' RUSSIA'),'UNITY RUSSIA'),CONCAT('Smart',' Russia'),'UNITY RUSSIA'),CONCAT('smart',' russia'),'UNITY RUSSIA'),
CONCAT('LONG',' MOBILE'),'UNITY RUSSIA'),CONCAT('Long',' Mobile'),'UNITY RUSSIA'),CONCAT('long',' mobile'),'UNITY RUSSIA');
