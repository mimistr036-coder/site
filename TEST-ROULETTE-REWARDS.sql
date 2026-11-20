-- LONG MOBILE 9.0 — тест рулетки и выдачи наград
-- ВАЖНО: перед запуском укажите реальный server_id, account_id и nickname игрока.
-- Скрипт отключит текущие активные призы, добавит тестовый набор на 100%
-- и начислит выбранному аккаунту 25 бесплатных прокруток.

SET NAMES utf8mb4;

SET @server_id = 1;
SET @account_id = '1';
SET @nickname = 'Test_Player';
SET @spins_to_add = 25;

-- Включаем рулетку. Цена оставлена минимальной для дополнительной проверки покупки.
INSERT INTO `sr3_settings` (`setting_key`,`setting_value`) VALUES
('roulette_enabled','1'),
('roulette_price_donate','1')
ON DUPLICATE KEY UPDATE `setting_value`=VALUES(`setting_value`);

-- Сохраняем старые призы в базе, но временно отключаем их.
UPDATE `sr3_roulette_prizes` SET `is_enabled`=0;
DELETE FROM `sr3_roulette_prizes` WHERE `name` LIKE '[TEST] %';

-- Все тестовые награды используют donate-баланс: это самый простой способ
-- проверить фактическое начисление. Сумма вероятностей строго равна 100%.
INSERT INTO `sr3_roulette_prizes`
(`name`,`description`,`image`,`reward_type`,`reward_value`,`reward_extra`,`probability`,`is_enabled`,`sort_order`,`created_at`)
VALUES
('[TEST] 10 DR','Тестовая награда: 10 донат-рублей.','assets/img/roulette-placeholder.png','donate',10,'',30.0000,1,10,NOW()),
('[TEST] 25 DR','Тестовая награда: 25 донат-рублей.','assets/img/feature-business.webp','donate',25,'',22.0000,1,20,NOW()),
('[TEST] 50 DR','Тестовая награда: 50 донат-рублей.','assets/img/feature-family.webp','donate',50,'',16.0000,1,30,NOW()),
('[TEST] 75 DR','Тестовая награда: 75 донат-рублей.','assets/img/feature-events.webp','donate',75,'',12.0000,1,40,NOW()),
('[TEST] 100 DR','Тестовая награда: 100 донат-рублей.','assets/img/feature-cars.webp','donate',100,'',8.0000,1,50,NOW()),
('[TEST] 150 DR','Тестовая награда: 150 донат-рублей.','assets/img/news-default.webp','donate',150,'',6.0000,1,60,NOW()),
('[TEST] 250 DR','Редкая тестовая награда: 250 донат-рублей.','assets/img/server-default.webp','donate',250,'',4.0000,1,70,NOW()),
('[TEST] 500 DR','Очень редкая тестовая награда: 500 донат-рублей.','assets/img/long-mobile-hero-mobile.webp','donate',500,'',2.0000,1,80,NOW());

-- Выдаём бесплатные прокрутки выбранному игровому аккаунту.
INSERT INTO `sr3_roulette_balances`
(`server_id`,`account_id`,`nickname`,`spins`,`updated_at`)
VALUES (@server_id,@account_id,@nickname,@spins_to_add,NOW())
ON DUPLICATE KEY UPDATE
`nickname`=VALUES(`nickname`),
`spins`=`spins`+@spins_to_add,
`updated_at`=NOW();

-- Проверка результата.
SELECT `id`,`name`,`reward_type`,`reward_value`,`probability`,`is_enabled`
FROM `sr3_roulette_prizes`
WHERE `is_enabled`=1
ORDER BY `sort_order`,`id`;

SELECT `server_id`,`account_id`,`nickname`,`spins`,`updated_at`
FROM `sr3_roulette_balances`
WHERE `server_id`=@server_id AND `account_id`=@account_id;

SELECT `mapping_key`,`mapping_value`
FROM `sr3_server_mappings`
WHERE `server_id`=@server_id AND `mapping_key`='account_donate';

-- Откат тестовых призов при необходимости:
-- UPDATE `sr3_roulette_prizes` SET `is_enabled`=0 WHERE `name` LIKE '[TEST] %';
-- UPDATE `sr3_roulette_prizes` SET `is_enabled`=1 WHERE `name` NOT LIKE '[TEST] %';
-- UPDATE `sr3_settings` SET `setting_value`='0' WHERE `setting_key`='roulette_enabled';
