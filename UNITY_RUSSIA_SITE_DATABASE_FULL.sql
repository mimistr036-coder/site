-- UNITY RUSSIA 7.1.x
-- Полная схема БАЗЫ САЙТА.
-- Импортировать в базу, указанную в SITE_DB_NAME.
-- Порт MySQL задаётся в config.php через SITE_DB_PORT и не указывается в SQL.

SET NAMES utf8mb4;
SET time_zone = '+03:00';
SET FOREIGN_KEY_CHECKS = 0;

CREATE TABLE IF NOT EXISTS `sr3_settings` (
  `setting_key` VARCHAR(120) NOT NULL,
  `setting_value` LONGTEXT NULL,
  PRIMARY KEY (`setting_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_servers` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(100) NOT NULL,
  `slug` VARCHAR(100) NOT NULL,
  `short_name` VARCHAR(30) NOT NULL DEFAULT '',
  `description` VARCHAR(500) NOT NULL DEFAULT '',
  `game_host` VARCHAR(190) NOT NULL DEFAULT '',
  `game_port` INT NOT NULL DEFAULT 7777,
  `max_players` INT NOT NULL DEFAULT 1000,
  `online_override` INT NULL,
  `cache_seconds` INT NOT NULL DEFAULT 60,
  `db_host` VARCHAR(190) NOT NULL DEFAULT '',
  `db_port` INT NOT NULL DEFAULT 0,
  `db_name` VARCHAR(190) NOT NULL DEFAULT '',
  `db_user` VARCHAR(190) NOT NULL DEFAULT '',
  `db_pass_enc` TEXT NULL,
  `auth_algorithm` VARCHAR(40) NOT NULL DEFAULT 'auto',
  `card_image` VARCHAR(255) NOT NULL DEFAULT 'assets/img/server-default.webp',
  `hero_image` VARCHAR(255) NOT NULL DEFAULT '',
  `accent_color` VARCHAR(20) NOT NULL DEFAULT '#FF7B2E',
  `is_enabled` TINYINT(1) NOT NULL DEFAULT 1,
  `maintenance_mode` TINYINT(1) NOT NULL DEFAULT 0,
  `x2_enabled` TINYINT(1) NOT NULL DEFAULT 0,
  `sort_order` INT NOT NULL DEFAULT 0,
  `created_at` DATETIME NOT NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_server_slug` (`slug`),
  KEY `idx_servers_enabled_sort` (`is_enabled`,`sort_order`,`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_server_mappings` (
  `server_id` INT UNSIGNED NOT NULL,
  `mapping_key` VARCHAR(100) NOT NULL,
  `mapping_value` VARCHAR(190) NOT NULL DEFAULT '',
  PRIMARY KEY (`server_id`,`mapping_key`),
  CONSTRAINT `fk_sr3_mapping_server`
    FOREIGN KEY (`server_id`) REFERENCES `sr3_servers` (`id`)
    ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_news` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `title` VARCHAR(190) NOT NULL,
  `slug` VARCHAR(190) NOT NULL DEFAULT '',
  `excerpt` TEXT NULL,
  `content` LONGTEXT NULL,
  `image` VARCHAR(255) NOT NULL DEFAULT 'assets/img/news-default.webp',
  `is_published` TINYINT(1) NOT NULL DEFAULT 1,
  `published_at` DATETIME NULL,
  `created_at` DATETIME NOT NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_news_published` (`is_published`,`published_at`,`id`),
  KEY `idx_news_slug` (`slug`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_admins` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `server_id` INT UNSIGNED NULL,
  `nickname` VARCHAR(100) NOT NULL,
  `full_access` TINYINT(1) NOT NULL DEFAULT 0,
  `permissions` TEXT NULL,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` DATETIME NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_admin` (`server_id`,`nickname`),
  KEY `idx_admins_nickname` (`nickname`,`is_active`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_admin_logs` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `server_id` INT UNSIGNED NULL,
  `admin_nickname` VARCHAR(100) NOT NULL,
  `action_name` VARCHAR(100) NOT NULL,
  `target_name` VARCHAR(190) NOT NULL DEFAULT '',
  `details` TEXT NULL,
  `ip_address` VARCHAR(64) NOT NULL DEFAULT '',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_logs_created` (`created_at`),
  KEY `idx_admin_logs_server` (`server_id`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_login_attempts` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `server_id` INT UNSIGNED NOT NULL,
  `nickname` VARCHAR(100) NOT NULL,
  `ip_address` VARCHAR(64) NOT NULL,
  `attempted_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_attempts` (`server_id`,`nickname`,`ip_address`,`attempted_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_login_logs` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `server_id` INT UNSIGNED NOT NULL,
  `account_id` VARCHAR(100) NOT NULL,
  `nickname` VARCHAR(100) NOT NULL,
  `ip_address` VARCHAR(64) NOT NULL,
  `user_agent` VARCHAR(255) NOT NULL DEFAULT '',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_login_nick` (`server_id`,`nickname`,`created_at`),
  KEY `idx_login_account` (`server_id`,`account_id`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_products` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `server_id` INT UNSIGNED NULL,
  `name` VARCHAR(190) NOT NULL,
  `description` TEXT NULL,
  `category` VARCHAR(30) NOT NULL DEFAULT 'services',
  `image` VARCHAR(255) NOT NULL DEFAULT 'assets/img/product-default.png',
  `price_rub` DECIMAL(12,2) NOT NULL DEFAULT 0,
  `rewards_json` LONGTEXT NOT NULL,
  `is_enabled` TINYINT(1) NOT NULL DEFAULT 1,
  `sort_order` INT NOT NULL DEFAULT 0,
  `created_at` DATETIME NOT NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_products_active` (`server_id`,`is_enabled`,`sort_order`,`id`),
  KEY `idx_products_category` (`category`,`is_enabled`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_promocodes` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `server_id` INT UNSIGNED NULL,
  `code` VARCHAR(80) NOT NULL,
  `description` VARCHAR(500) NOT NULL DEFAULT '',
  `rewards_json` LONGTEXT NOT NULL,
  `max_uses` INT NOT NULL DEFAULT 0,
  `uses_count` INT NOT NULL DEFAULT 0,
  `once_per_account` TINYINT(1) NOT NULL DEFAULT 1,
  `min_level` INT NOT NULL DEFAULT 0,
  `starts_at` DATETIME NULL,
  `ends_at` DATETIME NULL,
  `is_enabled` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` DATETIME NOT NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_promocode_code` (`code`),
  KEY `idx_promocodes_active` (`server_id`,`is_enabled`,`starts_at`,`ends_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_promo_uses` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `promo_id` INT UNSIGNED NOT NULL,
  `server_id` INT UNSIGNED NOT NULL,
  `account_id` VARCHAR(100) NOT NULL,
  `nickname` VARCHAR(100) NOT NULL,
  `rewards_json` LONGTEXT NOT NULL,
  `ip_address` VARCHAR(64) NOT NULL DEFAULT '',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_promo_account` (`promo_id`,`server_id`,`account_id`),
  KEY `idx_promo_uses_account` (`server_id`,`account_id`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_orders` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `order_token` VARCHAR(80) NOT NULL,
  `server_id` INT UNSIGNED NOT NULL,
  `account_id` VARCHAR(100) NOT NULL,
  `nickname` VARCHAR(100) NOT NULL,
  `product_id` INT UNSIGNED NULL,
  `order_type` VARCHAR(30) NOT NULL,
  `amount_rub` DECIMAL(12,2) NOT NULL DEFAULT 0,
  `amount_stars` INT NOT NULL DEFAULT 0,
  `donate_amount` INT NOT NULL DEFAULT 0,
  `rewards_json` LONGTEXT NOT NULL,
  `email` VARCHAR(190) NOT NULL DEFAULT '',
  `provider` VARCHAR(40) NOT NULL DEFAULT 'telegram_stars',
  `external_id` VARCHAR(190) NULL,
  `status` VARCHAR(40) NOT NULL DEFAULT 'created',
  `provider_payload` LONGTEXT NULL,
  `error_message` TEXT NULL,
  `created_at` DATETIME NOT NULL,
  `updated_at` DATETIME NULL,
  `credited_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_order_token` (`order_token`),
  UNIQUE KEY `uniq_order_provider_external` (`provider`,`external_id`),
  KEY `idx_order_account` (`server_id`,`account_id`,`created_at`),
  KEY `idx_orders_status` (`status`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_vehicle_models` (
  `model_id` INT NOT NULL,
  `model_name` VARCHAR(120) NOT NULL,
  PRIMARY KEY (`model_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_vehicle_colors` (
  `color_id` INT NOT NULL,
  `color_name` VARCHAR(120) NOT NULL,
  PRIMARY KEY (`color_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_skin_models` (
  `skin_id` INT NOT NULL,
  `skin_name` VARCHAR(150) NOT NULL,
  PRIMARY KEY (`skin_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_application_positions` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `position_type` VARCHAR(30) NOT NULL DEFAULT 'leader',
  `name` VARCHAR(120) NOT NULL,
  `is_enabled` TINYINT(1) NOT NULL DEFAULT 1,
  `sort_order` INT NOT NULL DEFAULT 0,
  `created_at` DATETIME NOT NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_application_position` (`position_type`,`name`),
  KEY `idx_application_positions` (`position_type`,`is_enabled`,`sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_applications` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `position_id` INT UNSIGNED NULL,
  `position_type` VARCHAR(30) NOT NULL,
  `position_name` VARCHAR(120) NOT NULL,
  `server_id` INT UNSIGNED NULL,
  `account_id` VARCHAR(100) NOT NULL DEFAULT '',
  `nickname` VARCHAR(100) NOT NULL,
  `screenshot_url` VARCHAR(700) NOT NULL,
  `game_level` INT NOT NULL DEFAULT 0,
  `admin_experience` TEXT NOT NULL,
  `motivation` TEXT NOT NULL,
  `real_name` VARCHAR(120) NOT NULL,
  `age` INT NOT NULL DEFAULT 0,
  `timezone` VARCHAR(100) NOT NULL,
  `location` VARCHAR(190) NOT NULL,
  `forum_account` VARCHAR(255) NOT NULL DEFAULT '',
  `vk_account` VARCHAR(255) NOT NULL DEFAULT '',
  `vk_missing` TINYINT(1) NOT NULL DEFAULT 0,
  `status` VARCHAR(30) NOT NULL DEFAULT 'new',
  `review_comment` TEXT NULL,
  `ip_address` VARCHAR(64) NOT NULL DEFAULT '',
  `user_agent` VARCHAR(255) NOT NULL DEFAULT '',
  `submitted_at` DATETIME NOT NULL,
  `reviewed_at` DATETIME NULL,
  `reviewed_by` VARCHAR(100) NOT NULL DEFAULT '',
  PRIMARY KEY (`id`),
  KEY `idx_applications_status` (`status`,`submitted_at`),
  KEY `idx_applications_server` (`server_id`,`submitted_at`),
  KEY `idx_applications_account` (`server_id`,`account_id`,`submitted_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_notifications` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `server_id` INT UNSIGNED NULL,
  `account_id` VARCHAR(100) NOT NULL DEFAULT '',
  `nickname` VARCHAR(100) NOT NULL DEFAULT '',
  `recipient_type` VARCHAR(20) NOT NULL DEFAULT 'player',
  `title` VARCHAR(190) NOT NULL,
  `message` TEXT NOT NULL,
  `type` VARCHAR(30) NOT NULL DEFAULT 'info',
  `link_url` VARCHAR(500) NOT NULL DEFAULT '',
  `created_by` VARCHAR(100) NOT NULL DEFAULT '',
  `application_id` BIGINT UNSIGNED NULL,
  `created_at` DATETIME NOT NULL,
  `read_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_notifications_player` (`server_id`,`account_id`,`created_at`),
  KEY `idx_notifications_broadcast` (`recipient_type`,`server_id`,`created_at`),
  KEY `idx_notifications_application` (`application_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_notification_reads` (
  `notification_id` BIGINT UNSIGNED NOT NULL,
  `server_id` INT UNSIGNED NOT NULL,
  `account_id` VARCHAR(100) NOT NULL,
  `read_at` DATETIME NOT NULL,
  PRIMARY KEY (`notification_id`,`server_id`,`account_id`),
  KEY `idx_notification_reads_player` (`server_id`,`account_id`,`read_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_roulette_prizes` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(190) NOT NULL,
  `description` TEXT NULL,
  `image` VARCHAR(255) NOT NULL DEFAULT 'assets/img/roulette-placeholder.png',
  `reward_type` VARCHAR(30) NOT NULL DEFAULT 'donate',
  `reward_value` INT NOT NULL DEFAULT 1,
  `reward_extra` TEXT NULL,
  `probability` DECIMAL(8,4) NOT NULL DEFAULT 0,
  `is_enabled` TINYINT(1) NOT NULL DEFAULT 0,
  `sort_order` INT NOT NULL DEFAULT 0,
  `created_at` DATETIME NOT NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_roulette_prizes_active` (`is_enabled`,`sort_order`,`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_roulette_balances` (
  `server_id` INT UNSIGNED NOT NULL,
  `account_id` VARCHAR(100) NOT NULL,
  `nickname` VARCHAR(100) NOT NULL,
  `spins` INT NOT NULL DEFAULT 0,
  `updated_at` DATETIME NOT NULL,
  PRIMARY KEY (`server_id`,`account_id`),
  KEY `idx_roulette_balance_nick` (`server_id`,`nickname`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_roulette_spin_log` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `server_id` INT UNSIGNED NOT NULL,
  `account_id` VARCHAR(100) NOT NULL,
  `nickname` VARCHAR(100) NOT NULL,
  `prize_id` INT UNSIGNED NULL,
  `prize_name` VARCHAR(190) NOT NULL,
  `reward_json` LONGTEXT NOT NULL,
  `status` VARCHAR(30) NOT NULL DEFAULT 'pending',
  `error_message` TEXT NULL,
  `created_at` DATETIME NOT NULL,
  `completed_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_roulette_spin_account` (`server_id`,`account_id`,`created_at`),
  KEY `idx_roulette_spin_status` (`status`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_catalog_assets` (
  `item_type` VARCHAR(20) NOT NULL,
  `item_id` INT NOT NULL,
  `image` VARCHAR(255) NOT NULL DEFAULT '',
  `updated_at` DATETIME NOT NULL,
  PRIMARY KEY (`item_type`,`item_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_plate_templates` (
  `country_code` VARCHAR(4) NOT NULL,
  `label` VARCHAR(60) NOT NULL,
  `plate_type` INT NOT NULL DEFAULT 0,
  `image` VARCHAR(255) NOT NULL DEFAULT '',
  `updated_at` DATETIME NOT NULL,
  PRIMARY KEY (`country_code`),
  UNIQUE KEY `uniq_plate_type` (`plate_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sr3_roulette_transactions` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `server_id` INT UNSIGNED NOT NULL,
  `account_id` VARCHAR(100) NOT NULL,
  `nickname` VARCHAR(100) NOT NULL,
  `amount` INT NOT NULL,
  `balance_after` INT NOT NULL,
  `reason` VARCHAR(500) NOT NULL DEFAULT '',
  `source` VARCHAR(40) NOT NULL DEFAULT 'admin',
  `admin_nickname` VARCHAR(100) NOT NULL DEFAULT '',
  `payment_order_id` BIGINT UNSIGNED NULL,
  `created_at` DATETIME NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_roulette_tx_account` (`server_id`,`account_id`,`created_at`),
  UNIQUE KEY `uniq_roulette_tx_payment` (`payment_order_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Стартовые настройки сайта.
INSERT INTO `sr3_settings` (`setting_key`,`setting_value`) VALUES
('site_name','UNITY RUSSIA'),
('site_tagline','Твоя история начинается здесь'),
('primary_color','#FF7B2E'),
('background_color','#0B0B0D'),
('logo_image',''),
('favicon_image','assets/img/favicon.png'),
('hero_background','assets/img/hero-default.webp'),
('hero_background_mobile','assets/img/hero-mobile-default.webp'),
('hero_character',''),
('hero_title','UNITY RUSSIA'),
('hero_subtitle','Современный российский RolePlay-проект для Android. Выбирай сервер, создавай персонажа и строй собственную историю.'),
('hero_button_text','Начать играть'),
('launcher_url',''),
('launcher_apk',''),
('forum_url','#'),
('vk_url',''),
('telegram_url',''),
('discord_url',''),
('youtube_url',''),
('admin_min_level','13'),
('telegram_payments_enabled','0'),
('telegram_bot_username',''),
('telegram_api_secret',''),
('telegram_stars_rate','2'),
('telegram_min_stars','1'),
('telegram_max_stars','100000'),
('telegram_support_text','По вопросам оплаты обратитесь к администрации проекта.'),
('donate_page_enabled','1'),
('donate_topup_enabled','1'),
('donate_products_enabled','1'),
('donate_unavailable_message','Донат и игровые услуги пока недоступны. Попробуйте позже.'),
('reward_relog_notice','Перед покупкой выйдите с игрового сервера. После начисления полностью перезайдите в аккаунт, чтобы игра получила обновлённые данные.'),
('roulette_enabled','0'),
('roulette_price_donate','100'),
('roulette_price_stars','100'),
('news_limit_home','3'),
('top_limit_home','5'),
('footer_text','UNITY RUSSIA — игровой проект. Все права защищены.'),
('feature_1_title','Машины и тюнинг'),
('feature_1_image','assets/img/feature-cars.webp'),
('feature_2_title','Бизнес и карьера'),
('feature_2_image','assets/img/feature-business.webp'),
('feature_3_title','Семьи и фракции'),
('feature_3_image','assets/img/feature-family.webp'),
('feature_4_title','Ивенты и обновления'),
('feature_4_image','assets/img/feature-events.webp'),
('schema_version','7.1.1')
ON DUPLICATE KEY UPDATE `setting_value`=VALUES(`setting_value`);

INSERT IGNORE INTO `sr3_application_positions`
(`position_type`,`name`,`is_enabled`,`sort_order`,`created_at`) VALUES
('admin','Администратор',1,0,NOW()),
('leader','ФСБ',1,10,NOW()),
('leader','ГИБДД',1,20,NOW()),
('leader','УМВД',1,30,NOW()),
('leader','АРМИЯ',1,40,NOW()),
('leader','СМИ',1,50,NOW()),
('leader','ЦБ',1,60,NOW()),
('leader','ОПГ',1,70,NOW()),
('leader','АРЗАМАССКОЕ',1,80,NOW()),
('leader','БАТЫРЕВСКОЕ',1,90,NOW()),
('leader','ЛЫТКАРИНСКОЕ',1,100,NOW());

INSERT IGNORE INTO `sr3_plate_templates`
(`country_code`,`label`,`plate_type`,`image`,`updated_at`) VALUES
('ru','Россия',0,'assets/img/plates/ru-default.png',NOW()),
('ua','Украина',1,'',NOW()),
('by','Беларусь',2,'',NOW()),
('kz','Казахстан',3,'',NOW());

INSERT INTO `sr3_roulette_prizes`
(`name`,`description`,`image`,`reward_type`,`reward_value`,`reward_extra`,`probability`,`is_enabled`,`sort_order`,`created_at`)
SELECT 'Настройте первый приз',
       'Замените название, описание, PNG и награду перед включением рулетки.',
       'assets/img/roulette-placeholder.png',
       'donate',1,'',100,0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM `sr3_roulette_prizes` LIMIT 1);

SET FOREIGN_KEY_CHECKS = 1;

-- После импорта:
-- 1) заполните SITE_DB_HOST / SITE_DB_PORT / SITE_DB_NAME / SITE_DB_USER / SITE_DB_PASS в config.php;
-- 2) откройте install.php для добавления первого сервера и администратора
--    либо внесите их через админ-панель после настройки игровой базы.
