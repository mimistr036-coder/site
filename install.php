<?php
require_once __DIR__ . '/includes/bootstrap.php';

$done = false;
$error = '';
$locked = is_file(__DIR__ . '/install.lock');
if ($locked && $_SERVER['REQUEST_METHOD'] !== 'POST') {
    $error = 'Сайт уже установлен. Удалите install.php. Для новой установки сначала удалите install.lock и таблицы sr3_*.';
}

if ($_SERVER['REQUEST_METHOD'] === 'POST' && !$locked) {
    try {
        verify_csrf();
        $pdo = site_db();
        $queries = array(
            "CREATE TABLE IF NOT EXISTS sr3_settings (
                setting_key VARCHAR(120) NOT NULL PRIMARY KEY,
                setting_value LONGTEXT NULL
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS sr3_servers (
                id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
                name VARCHAR(100) NOT NULL,
                slug VARCHAR(100) NOT NULL UNIQUE,
                short_name VARCHAR(30) NOT NULL DEFAULT '',
                description VARCHAR(500) NOT NULL DEFAULT '',
                game_host VARCHAR(190) NOT NULL DEFAULT '',
                game_port INT NOT NULL DEFAULT 7777,
                max_players INT NOT NULL DEFAULT 1000,
                online_override INT NULL,
                cache_seconds INT NOT NULL DEFAULT 60,
                db_host VARCHAR(190) NOT NULL,
                db_port INT NOT NULL DEFAULT 0,
                db_name VARCHAR(190) NOT NULL,
                db_user VARCHAR(190) NOT NULL,
                db_pass_enc TEXT NULL,
                auth_algorithm VARCHAR(40) NOT NULL DEFAULT 'auto',
                card_image VARCHAR(255) NOT NULL DEFAULT 'assets/img/server-default.webp',
                hero_image VARCHAR(255) NOT NULL DEFAULT '',
                accent_color VARCHAR(20) NOT NULL DEFAULT '#0030CE',
                is_enabled TINYINT(1) NOT NULL DEFAULT 1,
                maintenance_mode TINYINT(1) NOT NULL DEFAULT 0,
                x2_enabled TINYINT(1) NOT NULL DEFAULT 0,
                sort_order INT NOT NULL DEFAULT 0,
                created_at DATETIME NOT NULL,
                updated_at DATETIME NULL
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS sr3_server_mappings (
                server_id INT UNSIGNED NOT NULL,
                mapping_key VARCHAR(100) NOT NULL,
                mapping_value VARCHAR(190) NOT NULL DEFAULT '',
                PRIMARY KEY (server_id,mapping_key),
                CONSTRAINT fk_sr3_mapping_server FOREIGN KEY (server_id) REFERENCES sr3_servers(id) ON DELETE CASCADE
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS sr3_news (
                id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
                title VARCHAR(190) NOT NULL,
                slug VARCHAR(190) NOT NULL DEFAULT '',
                excerpt TEXT NULL,
                content LONGTEXT NULL,
                image VARCHAR(255) NOT NULL DEFAULT 'assets/img/news-default.webp',
                is_published TINYINT(1) NOT NULL DEFAULT 1,
                published_at DATETIME NULL,
                created_at DATETIME NOT NULL,
                updated_at DATETIME NULL
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS sr3_admins (
                id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
                server_id INT UNSIGNED NULL,
                nickname VARCHAR(100) NOT NULL,
                full_access TINYINT(1) NOT NULL DEFAULT 0,
                permissions TEXT NULL,
                is_active TINYINT(1) NOT NULL DEFAULT 1,
                created_at DATETIME NOT NULL,
                UNIQUE KEY uniq_admin (server_id,nickname)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS sr3_admin_logs (
                id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
                server_id INT UNSIGNED NULL,
                admin_nickname VARCHAR(100) NOT NULL,
                action_name VARCHAR(100) NOT NULL,
                target_name VARCHAR(190) NOT NULL DEFAULT '',
                details TEXT NULL,
                ip_address VARCHAR(64) NOT NULL DEFAULT '',
                created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
                KEY idx_logs_created (created_at)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS sr3_login_attempts (
                id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
                server_id INT UNSIGNED NOT NULL,
                nickname VARCHAR(100) NOT NULL,
                ip_address VARCHAR(64) NOT NULL,
                attempted_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
                KEY idx_attempts (server_id,nickname,ip_address,attempted_at)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS sr3_login_logs (
                id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
                server_id INT UNSIGNED NOT NULL,
                account_id VARCHAR(100) NOT NULL,
                nickname VARCHAR(100) NOT NULL,
                ip_address VARCHAR(64) NOT NULL,
                user_agent VARCHAR(255) NOT NULL DEFAULT '',
                created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
                KEY idx_login_nick (server_id,nickname,created_at)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS sr3_products (
                id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
                server_id INT UNSIGNED NULL,
                name VARCHAR(190) NOT NULL,
                description TEXT NULL,
                category VARCHAR(30) NOT NULL DEFAULT 'services',
                image VARCHAR(255) NOT NULL DEFAULT 'assets/img/product-default.png',
                price_rub DECIMAL(12,2) NOT NULL DEFAULT 0,
                rewards_json LONGTEXT NOT NULL,
                is_enabled TINYINT(1) NOT NULL DEFAULT 1,
                sort_order INT NOT NULL DEFAULT 0,
                created_at DATETIME NOT NULL,
                updated_at DATETIME NULL
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS sr3_promocodes (
                id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
                server_id INT UNSIGNED NULL,
                code VARCHAR(80) NOT NULL UNIQUE,
                description VARCHAR(500) NOT NULL DEFAULT '',
                rewards_json LONGTEXT NOT NULL,
                max_uses INT NOT NULL DEFAULT 0,
                uses_count INT NOT NULL DEFAULT 0,
                once_per_account TINYINT(1) NOT NULL DEFAULT 1,
                min_level INT NOT NULL DEFAULT 0,
                starts_at DATETIME NULL,
                ends_at DATETIME NULL,
                is_enabled TINYINT(1) NOT NULL DEFAULT 1,
                created_at DATETIME NOT NULL,
                updated_at DATETIME NULL
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS sr3_promo_uses (
                id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
                promo_id INT UNSIGNED NOT NULL,
                server_id INT UNSIGNED NOT NULL,
                account_id VARCHAR(100) NOT NULL,
                nickname VARCHAR(100) NOT NULL,
                rewards_json LONGTEXT NOT NULL,
                ip_address VARCHAR(64) NOT NULL DEFAULT '',
                created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
                UNIQUE KEY uniq_promo_account (promo_id,server_id,account_id)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS sr3_orders (
                id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
                order_token VARCHAR(80) NOT NULL UNIQUE,
                server_id INT UNSIGNED NOT NULL,
                account_id VARCHAR(100) NOT NULL,
                nickname VARCHAR(100) NOT NULL,
                product_id INT UNSIGNED NULL,
                order_type VARCHAR(30) NOT NULL,
                amount_rub DECIMAL(12,2) NOT NULL DEFAULT 0,
                amount_stars INT NOT NULL DEFAULT 0,
                donate_amount INT NOT NULL DEFAULT 0,
                rewards_json LONGTEXT NOT NULL,
                email VARCHAR(190) NOT NULL DEFAULT '',
                provider VARCHAR(40) NOT NULL DEFAULT 'telegram_stars',
                external_id VARCHAR(190) NULL,
                status VARCHAR(40) NOT NULL DEFAULT 'created',
                provider_payload LONGTEXT NULL,
                error_message TEXT NULL,
                created_at DATETIME NOT NULL,
                updated_at DATETIME NULL,
                credited_at DATETIME NULL,
                UNIQUE KEY uniq_order_provider_external (provider,external_id),
                KEY idx_order_account (server_id,account_id,created_at)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS sr3_vehicle_models (
                model_id INT NOT NULL PRIMARY KEY,
                model_name VARCHAR(120) NOT NULL
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS sr3_vehicle_colors (
                color_id INT NOT NULL PRIMARY KEY,
                color_name VARCHAR(120) NOT NULL
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS sr3_skin_models (
                skin_id INT NOT NULL PRIMARY KEY,
                skin_name VARCHAR(150) NOT NULL
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4"
        );
        foreach ($queries as $sql) {
            $pdo->exec($sql);
        }
        foreach (unity_schema_queries() as $sql) {
            $pdo->exec($sql);
        }
        unity_schema_ensure_columns($pdo);
        unity_seed_positions($pdo);
        unity_seed_prize($pdo);
        unity_seed_catalog($pdo);

        foreach (default_settings() as $key => $value) {
            save_setting($key, $value);
        }
        unity_seed_settings($pdo);

        $name = trim((string) $_POST['server_name']);
        $slug = slugify($name);
        $stmt = $pdo->prepare('INSERT INTO sr3_servers (name,slug,short_name,game_host,game_port,max_players,cache_seconds,db_host,db_port,db_name,db_user,db_pass_enc,auth_algorithm,card_image,accent_color,is_enabled,created_at) VALUES (:name,:slug,:short,:gh,:gp,:maxp,60,:dh,:dp,:dn,:du,:pass,:auth,:img,:color,1,NOW())');
        $stmt->execute(array(
            'name' => $name !== '' ? $name : 'Grozny',
            'slug' => $slug,
            'short' => strtoupper(substr($slug, 0, 3)),
            'gh' => trim((string) $_POST['game_host']),
            'gp' => (int) $_POST['game_port'],
            'maxp' => max(1, (int) $_POST['max_players']),
            'dh' => trim((string) $_POST['game_db_host']),
            'dp' => (int) $_POST['game_db_port'],
            'dn' => trim((string) $_POST['game_db_name']),
            'du' => trim((string) $_POST['game_db_user']),
            'pass' => encrypt_secret((string) $_POST['game_db_pass']),
            'auth' => in_array($_POST['auth_algorithm'], array('auto','sha256_pass_salt','sha256_salt_pass','md5_pass_salt','md5_salt_pass','sha256_pass','md5_pass','plain'), true) ? $_POST['auth_algorithm'] : 'auto',
            'img' => 'assets/img/server-default.webp',
            'color' => '#0030CE'
        ));
        $serverId = (int) $pdo->lastInsertId();
        foreach (default_server_mappings() as $key => $value) {
            save_server_mapping($serverId, $key, $value);
        }
        $adminNick = trim((string) $_POST['admin_nickname']);
        if ($adminNick !== '') {
            $stmt = $pdo->prepare('INSERT INTO sr3_admins (server_id,nickname,full_access,permissions,is_active,created_at) VALUES (:s,:n,1,\'\',1,NOW())');
            $stmt->execute(array('s' => $serverId, 'n' => $adminNick));
        }
        $news = $pdo->prepare('INSERT INTO sr3_news (title,slug,excerpt,content,image,is_published,published_at,created_at) VALUES (:t,:s,:e,:c,:i,1,NOW(),NOW())');
        $news->execute(array(
            't' => 'Добро пожаловать в LONG MOBILE',
            's' => 'welcome',
            'e' => 'Сайт проекта установлен. Добавьте свои новости, серверы и изображения через административную панель.',
            'c' => '<p>Откройте административную панель и настройте проект под себя.</p>',
            'i' => 'assets/img/news-default.webp'
        ));
        @file_put_contents(__DIR__ . '/install.lock', date('c'));
        $done = true;
    } catch (Exception $e) {
        $error = $e->getMessage();
    }
}
?><!doctype html>
<html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Установка LONG MOBILE</title><link rel="stylesheet" href="<?= e(app_url('assets/css/site.css')) ?>"></head>
<body class="install-body"><main class="install-wrap"><section class="install-card">
<div class="eyebrow">LONG MOBILE v8.0</div><h1>Чистая установка сайта</h1>
<?php if ($done): ?>
<div class="notice success">Установка завершена. Удалите <b>install.php</b> и откройте сайт.</div>
<a class="button primary" href="<?= e(app_url('index.php')) ?>">Открыть сайт</a>
<?php else: ?>
<p class="muted">Установщик создаёт таблицы <b>sr3_*</b> только в базе сайта SITE_DB_*. Игровая база подключается отдельно и может использовать любой MySQL-порт.</p>
<?php if ($error): ?><div class="notice error"><?= e($error) ?></div><?php endif; ?>
<form method="post" class="form-grid">
<?= csrf_field() ?>
<label>Название первого сервера<input name="server_name" value="Grozny" required></label>
<label>IP игрового сервера<input name="game_host" placeholder="127.0.0.1" required></label>
<label>Игровой порт<input type="number" name="game_port" value="5773" required></label>
<label>Максимум игроков<input type="number" name="max_players" value="1000" required></label>
<div class="form-divider">Игровая база первого сервера — можно заполнить позже</div>
<label>Хост MySQL<input name="game_db_host" value="" placeholder="Пусто = GAME_DB_HOST из config.php"></label>
<label>Порт MySQL<input type="number" min="1" max="65535" name="game_db_port" value="" placeholder="Например 3307"></label>
<label>Имя игровой базы<input name="game_db_name" value="" placeholder="Пусто = GAME_DB_NAME"></label>
<label>Пользователь MySQL<input name="game_db_user" value="" placeholder="Пусто = GAME_DB_USER"></label>
<label class="span-2">Пароль MySQL<input type="password" name="game_db_pass" placeholder="Пусто = GAME_DB_PASS"></label>
<label class="span-2">Алгоритм игрового пароля<select name="auth_algorithm"><option value="auto">Автоопределение</option><option value="sha256_pass_salt">SHA-256: pass + salt</option><option value="sha256_salt_pass">SHA-256: salt + pass</option><option value="md5_pass_salt">MD5: pass + salt</option><option value="md5_salt_pass">MD5: salt + pass</option><option value="plain">Обычный текст</option></select></label>
<label class="span-2">Ник первого администратора<input name="admin_nickname" placeholder="Ваш игровой ник" required></label>
<button class="button primary span-2" type="submit">Установить LONG MOBILE</button>
</form>
<?php endif; ?>
</section></main></body></html>
