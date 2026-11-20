ALTER TABLE sr3_products
    ADD COLUMN category VARCHAR(30) NOT NULL DEFAULT 'services' AFTER description;

CREATE TABLE IF NOT EXISTS sr3_catalog_assets (
    item_type VARCHAR(20) NOT NULL,
    item_id INT NOT NULL,
    image VARCHAR(255) NOT NULL DEFAULT '',
    updated_at DATETIME NOT NULL,
    PRIMARY KEY (item_type,item_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS sr3_plate_templates (
    country_code VARCHAR(4) NOT NULL PRIMARY KEY,
    label VARCHAR(60) NOT NULL,
    plate_type INT NOT NULL DEFAULT 0,
    image VARCHAR(255) NOT NULL DEFAULT '',
    updated_at DATETIME NOT NULL,
    UNIQUE KEY uniq_plate_type (plate_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT IGNORE INTO sr3_plate_templates (country_code,label,plate_type,image,updated_at) VALUES
('ru','Россия',0,'assets/img/plates/ru-default.png',NOW()),
('ua','Украина',1,'',NOW()),
('by','Беларусь',2,'',NOW()),
('kz','Казахстан',3,'',NOW());

INSERT INTO sr3_settings (setting_key,setting_value) VALUES ('schema_version','4.3.0')
ON DUPLICATE KEY UPDATE setting_value=VALUES(setting_value);
