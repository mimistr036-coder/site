-- LONG MOBILE 9.3
-- Исправление старого публичного бренда UNITY RUSSIA -> LONG MOBILE.
-- Обычно вручную импортировать не требуется: сайт выполняет эту миграцию автоматически.

START TRANSACTION;

INSERT INTO sr3_settings (setting_key, setting_value)
VALUES ('site_name', 'LONG MOBILE')
ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value);

UPDATE sr3_settings
SET setting_value = REPLACE(REPLACE(REPLACE(setting_value, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE')
WHERE setting_value LIKE '%UNITY RUSSIA%'
   OR setting_value LIKE '%Unity Russia%'
   OR setting_value LIKE '%unity russia%';

UPDATE sr3_servers SET
    name = REPLACE(REPLACE(REPLACE(name, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE'),
    short_name = REPLACE(REPLACE(REPLACE(short_name, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE'),
    description = REPLACE(REPLACE(REPLACE(description, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE');

UPDATE sr3_news SET
    title = REPLACE(REPLACE(REPLACE(title, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE'),
    excerpt = REPLACE(REPLACE(REPLACE(excerpt, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE'),
    content = REPLACE(REPLACE(REPLACE(content, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE');

UPDATE sr3_products SET
    name = REPLACE(REPLACE(REPLACE(name, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE'),
    description = REPLACE(REPLACE(REPLACE(description, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE'),
    rewards_json = REPLACE(REPLACE(REPLACE(rewards_json, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE');

UPDATE sr3_notifications SET
    title = REPLACE(REPLACE(REPLACE(title, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE'),
    message = REPLACE(REPLACE(REPLACE(message, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE');

UPDATE sr3_promocodes SET
    description = REPLACE(REPLACE(REPLACE(description, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE'),
    rewards_json = REPLACE(REPLACE(REPLACE(rewards_json, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE');

UPDATE sr3_roulette_prizes SET
    name = REPLACE(REPLACE(REPLACE(name, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE'),
    description = REPLACE(REPLACE(REPLACE(description, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE'),
    reward_extra = REPLACE(REPLACE(REPLACE(reward_extra, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE');

UPDATE sr3_roulette_spin_log SET
    prize_name = REPLACE(REPLACE(REPLACE(prize_name, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE'),
    reward_json = REPLACE(REPLACE(REPLACE(reward_json, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE');

UPDATE sr3_orders SET
    rewards_json = REPLACE(REPLACE(REPLACE(rewards_json, 'UNITY RUSSIA', 'LONG MOBILE'), 'Unity Russia', 'LONG MOBILE'), 'unity russia', 'LONG MOBILE');

INSERT INTO sr3_settings (setting_key, setting_value)
VALUES ('schema_version', '9.3.0')
ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value);

COMMIT;
