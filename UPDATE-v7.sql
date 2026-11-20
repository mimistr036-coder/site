-- UNITY RUSSIA 7.0.0
-- Выполнять в отдельной БД сайта, указанной в SITE_DB_*.
-- Игровая база и её таблицы этим обновлением не изменяются.

ALTER TABLE sr3_servers
    MODIFY db_host VARCHAR(190) NOT NULL DEFAULT '',
    MODIFY db_port INT NOT NULL DEFAULT 0,
    MODIFY db_name VARCHAR(190) NOT NULL DEFAULT '',
    MODIFY db_user VARCHAR(190) NOT NULL DEFAULT '';

INSERT INTO sr3_settings (setting_key, setting_value) VALUES
('hero_background', 'assets/img/hero-default.webp'),
('hero_background_mobile', 'assets/img/hero-mobile-default.webp'),
('hero_character', ''),
('feature_1_title', 'Машины и тюнинг'),
('feature_1_image', 'assets/img/feature-cars.webp'),
('feature_2_title', 'Бизнес и карьера'),
('feature_2_image', 'assets/img/feature-business.webp'),
('feature_3_title', 'Семьи и фракции'),
('feature_3_image', 'assets/img/feature-family.webp'),
('feature_4_title', 'Ивенты и обновления'),
('feature_4_image', 'assets/img/feature-events.webp'),
('schema_version', '7.0.0')
ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value);
