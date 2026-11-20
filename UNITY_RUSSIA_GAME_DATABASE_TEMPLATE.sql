-- UNITY RUSSIA — шаблон ИГРОВОЙ базы для стандартных mappings.
-- НЕ импортируйте этот файл поверх действующей игровой базы без проверки.
-- В реальном проекте сайт подключается к существующим игровым таблицам,
-- а их имена/колонки задаются в sr3_server_mappings базы сайта.
-- Здесь намеренно нет таблиц sr3_*.

SET NAMES utf8mb4;
SET time_zone = '+03:00';

CREATE TABLE IF NOT EXISTS `accounts` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(100) NOT NULL,
  `password` VARCHAR(255) NOT NULL,
  `salt` VARCHAR(190) NOT NULL DEFAULT '',
  `level` INT NOT NULL DEFAULT 1,
  `exp` INT NOT NULL DEFAULT 0,
  `skin` INT NOT NULL DEFAULT 0,
  `money` BIGINT NOT NULL DEFAULT 0,
  `bank` BIGINT NOT NULL DEFAULT 0,
  `rub` BIGINT NOT NULL DEFAULT 0,
  `admin` INT NOT NULL DEFAULT 0,
  `house` BIGINT NOT NULL DEFAULT 0,
  `family` BIGINT NOT NULL DEFAULT 0,
  `vip` INT NOT NULL DEFAULT 0,
  `vip_time` BIGINT NOT NULL DEFAULT 0,
  `game_for_day` INT NOT NULL DEFAULT 0,
  `online` TINYINT(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_accounts_name` (`name`),
  KEY `idx_accounts_top` (`level`,`exp`),
  KEY `idx_accounts_family` (`family`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `business` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `owner_id` BIGINT UNSIGNED NOT NULL DEFAULT 0,
  `name` VARCHAR(190) NOT NULL DEFAULT '',
  PRIMARY KEY (`id`),
  KEY `idx_business_owner` (`owner_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `family` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(190) NOT NULL,
  `reputation` BIGINT NOT NULL DEFAULT 0,
  `owner` BIGINT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  KEY `idx_family_reputation` (`reputation`),
  KEY `idx_family_owner` (`owner`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `houses` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `owner_id` BIGINT UNSIGNED NOT NULL DEFAULT 0,
  `address` VARCHAR(255) NOT NULL DEFAULT '',
  PRIMARY KEY (`id`),
  KEY `idx_houses_owner` (`owner_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `ownable_cars` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `owner_id` BIGINT UNSIGNED NOT NULL,
  `model_id` INT NOT NULL,
  `tuning_plate_number` VARCHAR(30) NOT NULL DEFAULT '',
  `tuning_plate_region` INT NOT NULL DEFAULT 95,
  `tuning_plate_type` INT NOT NULL DEFAULT 0,
  `color_1` INT NOT NULL DEFAULT 0,
  `color_2` INT NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  KEY `idx_cars_owner` (`owner_id`),
  KEY `idx_cars_model` (`model_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Стандартные mappings сайта ожидают:
-- accounts: id, name, password, salt, level, exp, skin, money, bank, rub,
--           admin, house, family, vip, vip_time, game_for_day, online
-- business: id, owner_id, name
-- family: id, name, reputation, owner
-- houses: id, owner_id, address
-- ownable_cars: id, owner_id, model_id, tuning_plate_number,
--               tuning_plate_region, tuning_plate_type, color_1, color_2
--
-- Порт этой базы задаётся в config.php через GAME_DB_PORT.
