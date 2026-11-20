-- LONG MOBILE 8.0 — ребрендинг и новый интерфейс
INSERT INTO sr3_settings (setting_key, setting_value) VALUES
('site_name', 'LONG MOBILE'),
('site_tagline', 'Твой город. Твоя история.'),
('primary_color', '#0030CE'),
('background_color', '#060A10'),
('logo_image', 'assets/img/long-mobile-logo.svg'),
('favicon_image', 'assets/img/long-mobile-favicon.svg'),
('hero_title', 'LONG MOBILE'),
('hero_subtitle', 'LONG MOBILE — мобильная ролевая игра с живым миром. Работай, развивай бизнес, покупай автомобили и участвуй в событиях. Твоя история начинается здесь.'),
('hero_button_text', 'Начать играть'),
('footer_text', 'LONG MOBILE — мобильный RolePlay-проект. Все права защищены.'),
('feature_1_title', 'Вступай в семью'),
('feature_1_image', 'assets/img/feature-family.webp'),
('feature_2_title', 'Развивай бизнес'),
('feature_2_image', 'assets/img/feature-business.webp'),
('feature_3_title', 'Собирай автопарк'),
('feature_3_image', 'assets/img/feature-cars.webp'),
('feature_4_title', 'Участвуй в событиях'),
('feature_4_image', 'assets/img/feature-events.webp')
ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value);

UPDATE sr3_servers SET accent_color = '#0030CE';
