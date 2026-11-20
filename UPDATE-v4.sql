-- UNITY RUSSIA v4.2.0
-- Безопасное обновление существующей базы сайта.
-- Перед запуском сделайте резервную копию. Скрипт не изменяет игровые таблицы.

SET NAMES utf8mb4;
SET @sr_db := DATABASE();

CREATE TABLE IF NOT EXISTS sr3_application_positions (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    position_type VARCHAR(30) NOT NULL DEFAULT 'leader',
    name VARCHAR(120) NOT NULL,
    is_enabled TINYINT(1) NOT NULL DEFAULT 1,
    sort_order INT NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL,
    updated_at DATETIME NULL,
    UNIQUE KEY uniq_application_position (position_type,name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS sr3_applications (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    position_id INT UNSIGNED NULL,
    position_type VARCHAR(30) NOT NULL,
    position_name VARCHAR(120) NOT NULL,
    server_id INT UNSIGNED NULL,
    account_id VARCHAR(100) NOT NULL DEFAULT '',
    nickname VARCHAR(100) NOT NULL,
    screenshot_url VARCHAR(700) NOT NULL,
    game_level INT NOT NULL DEFAULT 0,
    admin_experience TEXT NOT NULL,
    motivation TEXT NOT NULL,
    real_name VARCHAR(120) NOT NULL,
    age INT NOT NULL DEFAULT 0,
    timezone VARCHAR(100) NOT NULL,
    location VARCHAR(190) NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'new',
    review_comment TEXT NULL,
    ip_address VARCHAR(64) NOT NULL DEFAULT '',
    user_agent VARCHAR(255) NOT NULL DEFAULT '',
    submitted_at DATETIME NOT NULL,
    reviewed_at DATETIME NULL,
    reviewed_by VARCHAR(100) NOT NULL DEFAULT '',
    KEY idx_applications_status (status,submitted_at),
    KEY idx_applications_server (server_id,submitted_at),
    KEY idx_applications_account (server_id,account_id,submitted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS sr3_notifications (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    server_id INT UNSIGNED NULL,
    account_id VARCHAR(100) NOT NULL DEFAULT '',
    nickname VARCHAR(100) NOT NULL DEFAULT '',
    recipient_type VARCHAR(20) NOT NULL DEFAULT 'player',
    title VARCHAR(190) NOT NULL,
    message TEXT NOT NULL,
    type VARCHAR(30) NOT NULL DEFAULT 'info',
    link_url VARCHAR(500) NOT NULL DEFAULT '',
    created_by VARCHAR(100) NOT NULL DEFAULT '',
    application_id BIGINT UNSIGNED NULL,
    created_at DATETIME NOT NULL,
    read_at DATETIME NULL,
    KEY idx_notifications_player (server_id,account_id,created_at),
    KEY idx_notifications_broadcast (recipient_type,server_id,created_at),
    KEY idx_notifications_application (application_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS sr3_notification_reads (
    notification_id BIGINT UNSIGNED NOT NULL,
    server_id INT UNSIGNED NOT NULL,
    account_id VARCHAR(100) NOT NULL,
    read_at DATETIME NOT NULL,
    PRIMARY KEY (notification_id,server_id,account_id),
    KEY idx_notification_reads_player (server_id,account_id,read_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS sr3_roulette_prizes (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(190) NOT NULL,
    description TEXT NULL,
    image VARCHAR(255) NOT NULL DEFAULT 'assets/img/roulette-placeholder.png',
    reward_type VARCHAR(30) NOT NULL DEFAULT 'donate',
    reward_value INT NOT NULL DEFAULT 1,
    reward_extra TEXT NULL,
    probability DECIMAL(8,4) NOT NULL DEFAULT 0,
    is_enabled TINYINT(1) NOT NULL DEFAULT 0,
    sort_order INT NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL,
    updated_at DATETIME NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS sr3_roulette_balances (
    server_id INT UNSIGNED NOT NULL,
    account_id VARCHAR(100) NOT NULL,
    nickname VARCHAR(100) NOT NULL,
    spins INT NOT NULL DEFAULT 0,
    updated_at DATETIME NOT NULL,
    PRIMARY KEY (server_id,account_id),
    KEY idx_roulette_balance_nick (server_id,nickname)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS sr3_roulette_spin_log (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    server_id INT UNSIGNED NOT NULL,
    account_id VARCHAR(100) NOT NULL,
    nickname VARCHAR(100) NOT NULL,
    prize_id INT UNSIGNED NULL,
    prize_name VARCHAR(190) NOT NULL,
    reward_json LONGTEXT NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'pending',
    error_message TEXT NULL,
    created_at DATETIME NOT NULL,
    completed_at DATETIME NULL,
    KEY idx_roulette_spin_account (server_id,account_id,created_at),
    KEY idx_roulette_spin_status (status,created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS sr3_roulette_transactions (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    server_id INT UNSIGNED NOT NULL,
    account_id VARCHAR(100) NOT NULL,
    nickname VARCHAR(100) NOT NULL,
    amount INT NOT NULL,
    balance_after INT NOT NULL,
    reason VARCHAR(500) NOT NULL DEFAULT '',
    source VARCHAR(40) NOT NULL DEFAULT 'admin',
    admin_nickname VARCHAR(100) NOT NULL DEFAULT '',
    payment_order_id BIGINT UNSIGNED NULL,
    created_at DATETIME NOT NULL,
    KEY idx_roulette_tx_account (server_id,account_id,created_at),
    UNIQUE KEY uniq_roulette_tx_payment (payment_order_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Колонки для баз, обновляемых с ранних версий сайта.
SET @sql := IF(
    EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=@sr_db AND TABLE_NAME='sr3_applications' AND COLUMN_NAME='account_id'),
    'SELECT 1',
    "ALTER TABLE sr3_applications ADD COLUMN account_id VARCHAR(100) NOT NULL DEFAULT '' AFTER server_id"
); PREPARE sr_stmt FROM @sql; EXECUTE sr_stmt; DEALLOCATE PREPARE sr_stmt;

SET @sql := IF(
    EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=@sr_db AND TABLE_NAME='sr3_applications' AND COLUMN_NAME='review_comment'),
    'SELECT 1',
    'ALTER TABLE sr3_applications ADD COLUMN review_comment TEXT NULL AFTER status'
); PREPARE sr_stmt FROM @sql; EXECUTE sr_stmt; DEALLOCATE PREPARE sr_stmt;

SET @sql := IF(
    EXISTS(SELECT 1 FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=@sr_db AND TABLE_NAME='sr3_applications' AND INDEX_NAME='idx_applications_account'),
    'SELECT 1',
    'ALTER TABLE sr3_applications ADD KEY idx_applications_account (server_id,account_id,submitted_at)'
); PREPARE sr_stmt FROM @sql; EXECUTE sr_stmt; DEALLOCATE PREPARE sr_stmt;

SET @sql := IF(
    EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=@sr_db AND TABLE_NAME='sr3_orders' AND COLUMN_NAME='amount_stars'),
    'SELECT 1',
    'ALTER TABLE sr3_orders ADD COLUMN amount_stars INT NOT NULL DEFAULT 0 AFTER amount_rub'
); PREPARE sr_stmt FROM @sql; EXECUTE sr_stmt; DEALLOCATE PREPARE sr_stmt;

ALTER TABLE sr3_orders MODIFY provider VARCHAR(40) NOT NULL DEFAULT 'telegram_stars';

-- Удаляем устаревшие настройки прежнего платёжного провайдера.
DELETE FROM sr3_settings WHERE setting_key LIKE CONCAT('yoo','kassa=_%') ESCAPE '=';

SET @sql := IF(
    EXISTS(SELECT 1 FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=@sr_db AND TABLE_NAME='sr3_orders' AND INDEX_NAME='idx_order_external'),
    'ALTER TABLE sr3_orders DROP INDEX idx_order_external',
    'SELECT 1'
); PREPARE sr_stmt FROM @sql; EXECUTE sr_stmt; DEALLOCATE PREPARE sr_stmt;

SET @sql := IF(
    EXISTS(SELECT 1 FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=@sr_db AND TABLE_NAME='sr3_orders' AND INDEX_NAME='uniq_order_provider_external'),
    'SELECT 1',
    'ALTER TABLE sr3_orders ADD UNIQUE KEY uniq_order_provider_external (provider,external_id)'
); PREPARE sr_stmt FROM @sql; EXECUTE sr_stmt; DEALLOCATE PREPARE sr_stmt;

SET @sql := IF(
    EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=@sr_db AND TABLE_NAME='sr3_roulette_transactions' AND COLUMN_NAME='payment_order_id'),
    'SELECT 1',
    'ALTER TABLE sr3_roulette_transactions ADD COLUMN payment_order_id BIGINT UNSIGNED NULL AFTER admin_nickname'
); PREPARE sr_stmt FROM @sql; EXECUTE sr_stmt; DEALLOCATE PREPARE sr_stmt;

SET @sql := IF(
    EXISTS(SELECT 1 FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=@sr_db AND TABLE_NAME='sr3_roulette_transactions' AND INDEX_NAME='uniq_roulette_tx_payment'),
    'SELECT 1',
    'ALTER TABLE sr3_roulette_transactions ADD UNIQUE KEY uniq_roulette_tx_payment (payment_order_id)'
); PREPARE sr_stmt FROM @sql; EXECUTE sr_stmt; DEALLOCATE PREPARE sr_stmt;

INSERT IGNORE INTO sr3_application_positions (position_type,name,is_enabled,sort_order,created_at) VALUES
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

INSERT INTO sr3_roulette_prizes (name,description,image,reward_type,reward_value,reward_extra,probability,is_enabled,sort_order,created_at)
SELECT 'Настройте первый приз','Замените название, описание, PNG и награду перед включением рулетки.','assets/img/roulette-placeholder.png','donate',1,'',100,0,0,NOW()
WHERE NOT EXISTS (SELECT 1 FROM sr3_roulette_prizes LIMIT 1);

INSERT INTO sr3_settings (setting_key,setting_value) VALUES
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
('roulette_price_stars','100')
ON DUPLICATE KEY UPDATE setting_value=setting_value;

INSERT INTO sr3_settings (setting_key,setting_value) VALUES ('schema_version','4.2.0')
ON DUPLICATE KEY UPDATE setting_value=VALUES(setting_value);
