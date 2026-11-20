<?php
/*
 * LONG MOBILE 7.1.0
 * PHP 7.3+ / MySQL 5.7+
 *
 * SITE_DB_* — отдельная база сайта. Только здесь создаются и хранятся таблицы sr3_*.
 * GAME_DB_* — игровая база по умолчанию. Параметры можно указать позже.
 * У каждого сервера в админ-панели могут быть собственные реквизиты, которые имеют приоритет.
 */

define('SITE_DB_HOST', '92.255.104.90');
define('SITE_DB_PORT', 3311);
define('SITE_DB_NAME', 'site_long');
define('SITE_DB_USER', 'site_long');
define('SITE_DB_PASS', 'bM1dC5zB2f');

/*
 * Игровая база по умолчанию.
 * Порт не фиксирован: укажите реальное значение от провайдера, например 3307, 3310 или другое.
 * Пока реквизиты неизвестны, оставьте строки пустыми, а порт — 0.
 */
define('GAME_DB_HOST', '185.207.214.14');
define('GAME_DB_PORT', 3306);
define('GAME_DB_NAME', 'gs345210');
define('GAME_DB_USER', 'gs345210');
define('GAME_DB_PASS', 'o1Jxwzo9va2O');

/* Пусто, если сайт расположен в корне домена. Пример для подпапки: /unity */
define('BASE_URL', '');

/* Полный адрес без завершающего слеша, например https://longmobile.ru
 * Нужен для возврата из платёжной системы и URL webhook. Если оставить пустым,
 * адрес определяется по текущему домену. */
define('SITE_URL', 'https://longmobile.ru');

/* Обязательно замените длинной случайной строкой до добавления серверов. */
define('APP_KEY', 'o2o1fOIf-8wbVV_Q4_C3avZEf7DE6a1fTJJk1AkhWza-cYT0dh_cvDJOJZY_dkds');
/* Совместимость с секретами, зашифрованными до ребрендинга. */
define('APP_KEY_LEGACY_B64', 'ZGVhZHJ5emVzbWFydHJ1c3NpYTIyODY0MjIxMTMzMzMzMzM=');

define('APP_DEBUG', false);
define('APP_TIMEZONE', 'Europe/Moscow');

define('MAX_IMAGE_SIZE', 20 * 1024 * 1024);
define('MAX_APK_SIZE', 500 * 1024 * 1024);

ini_set('session.gc_maxlifetime', '2592000');
ini_set('session.cookie_lifetime', '2592000');
