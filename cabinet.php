<?php
require_once __DIR__ . '/includes/bootstrap.php';
$context = require_login();
$server = $context['server'];
$account = $context['account'];
$pageTitle = 'Личный кабинет';
$tab = isset($_GET['tab']) ? (string) $_GET['tab'] : 'profile';
$allowedTabs = array('profile','notifications','applications','property','donate','roulette','promo','security','history');
if (!in_array($tab, $allowedTabs, true)) { $tab = 'profile'; }
$error = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    try {
        verify_csrf();
        $action = isset($_POST['action']) ? (string) $_POST['action'] : '';
        if ($action === 'promo') {
            $summary = redeem_promocode($context, (string) $_POST['code']);
            flash_set('success', 'Промокод активирован: ' . $summary);
            redirect_to('cabinet.php?tab=promo');
        } elseif ($action === 'roulette_buy_donate') {
            $balance = buy_roulette_spin_with_donate($context);
            flash_set('success', 'Прокрутка куплена за донат-рубли. Баланс: ' . $balance . '.');
            redirect_to('cabinet.php?tab=roulette');
        } elseif ($action === 'roulette_buy_stars') {
            $order = create_roulette_order($context);
            header('Location: ' . $order['confirmation_url']);
            exit;
        } elseif ($action === 'buy_product') {
            $product = product_by_id((int) $_POST['product_id']);
            if (!$product || (int) $product['is_enabled'] !== 1) {
                throw new Exception('Товар не найден или временно скрыт.');
            }
            $result = purchase_product_auto($context, $product);
            if ($result['mode'] === 'stars') {
                header('Location: ' . $result['confirmation_url']);
                exit;
            }
            flash_set('success', 'Покупка завершена. Остаток: ' . format_number($result['balance']) . ' DR.');
            redirect_to('cabinet.php?tab=donate');
        } elseif ($action === 'password') {
            if ((string) $_POST['new_password'] !== (string) $_POST['new_password_repeat']) {
                throw new Exception('Новые пароли не совпадают.');
            }
            change_account_password($server, $account, (string) $_POST['old_password'], (string) $_POST['new_password']);
            flash_set('success', 'Игровой пароль изменён.');
            redirect_to('cabinet.php?tab=security');
        } elseif ($action === 'notification_read') {
            notification_mark_read($context, (int) $_POST['notification_id']);
            redirect_to('cabinet.php?tab=notifications');
        } elseif ($action === 'notifications_read_all') {
            notification_mark_all_read($context);
            flash_set('success', 'Все уведомления отмечены прочитанными.');
            redirect_to('cabinet.php?tab=notifications');
        }
    } catch (Exception $e) {
        $error = $e->getMessage();
    }
}

$accountId = (string) account_value($server, $account, 'account_id', 0);
$accountOnline = (int) account_value($server, $account, 'account_online', 0) === 1;
$unreadNotifications = notification_unread_count($context);
$cars = array(); $houses = array(); $businesses = array(); $family = null;
if ($tab === 'property') {
    try { $cars = account_cars($server, $accountId); } catch (Exception $e) { $error = $e->getMessage(); }
    try { $houses = account_houses($server, $accountId); } catch (Exception $e) {}
    try { $businesses = account_businesses($server, $accountId); } catch (Exception $e) {}
    try { $family = account_family($server, $account); } catch (Exception $e) {}
}
$orders = array();
if ($tab === 'history') {
    $stmt = site_db()->prepare('SELECT * FROM sr3_orders WHERE server_id=:s AND account_id=:a ORDER BY id DESC LIMIT 50');
    $stmt->execute(array('s' => (int) $server['id'], 'a' => $accountId));
    $orders = $stmt->fetchAll();
}
$notifications = $tab === 'notifications' ? notifications_for_context($context, 100) : array();
$shopProducts = $tab === 'donate' ? active_products((int) $server['id']) : array();
$shopGroups = array();
foreach (product_category_labels() as $shopKey => $shopLabel) { $shopGroups[$shopKey] = array(); }
foreach ($shopProducts as $shopProduct) { $shopCategory = isset($shopProduct['category']) && isset($shopGroups[$shopProduct['category']]) ? $shopProduct['category'] : 'services'; $shopGroups[$shopCategory][] = $shopProduct; }
$userApplications = $tab === 'applications' ? applications_for_context($context, 50) : array();
$applicationStatusLabels = application_status_labels();
$roulettePrizes = array(); $rouletteHistory = array(); $rouletteBalance = 0; $rouletteReady = false;
if ($tab === 'roulette') {
    $roulettePrizes = roulette_prizes(true);
    $rouletteReady = roulette_is_probability_ready($roulettePrizes);
    $rouletteBalance = roulette_balance((int) $server['id'], $accountId);
    $rouletteHistory = roulette_user_history((int) $server['id'], $accountId, 12);
}
require __DIR__ . '/includes/header.php';
?>
<section class="cabinet-hero" style="background-image:linear-gradient(90deg,rgba(8,10,14,.96),rgba(8,10,14,.55)),url('<?= e(asset_url($server['hero_image'] ?: $server['card_image'])) ?>')"><div class="shell cabinet-hero-inner"><div><div class="eyebrow">ЛИЧНЫЙ КАБИНЕТ</div><h1><?= e(account_value($server,$account,'account_name','Игрок')) ?></h1><p>Сервер <?= e($server['name']) ?> · ID <?= e($accountId) ?></p></div><a class="button ghost" href="<?= e(app_url('logout.php')) ?>">Выйти</a></div></section>
<section class="cabinet-section"><div class="shell cabinet-layout">
<aside class="cabinet-nav" aria-label="Разделы личного кабинета" data-cabinet-nav>
<a class="<?= $tab==='profile'?'active':'' ?>" href="?tab=profile">Профиль</a>
<a class="cabinet-nav-notifications <?= $tab==='notifications'?'active':'' ?>" href="?tab=notifications">Уведомления<?php if($unreadNotifications>0): ?><span class="notification-badge"><?= $unreadNotifications>99?'99+':$unreadNotifications ?></span><?php endif; ?></a>
<a class="<?= $tab==='applications'?'active':'' ?>" href="?tab=applications">Мои заявки</a>
<a class="<?= $tab==='property'?'active':'' ?>" href="?tab=property">Имущество</a>
<a class="<?= $tab==='donate'?'active':'' ?>" href="?tab=donate">Магазин</a>
<a class="<?= $tab==='roulette'?'active':'' ?>" href="?tab=roulette">Рулетка</a>
<a class="<?= $tab==='promo'?'active':'' ?>" href="?tab=promo">Промокод</a>
<a class="<?= $tab==='security'?'active':'' ?>" href="?tab=security">Смена пароля</a>
<a class="<?= $tab==='history'?'active':'' ?>" href="?tab=history">История оплат</a>
<?php if(is_site_admin_context($context)): ?><a href="<?= e(app_url('admin/index.php')) ?>">Админ-панель</a><?php endif; ?>
</aside>
<div class="cabinet-content">
<?php if($error): ?><div class="notice error"><?= e($error) ?></div><?php endif; ?>

<?php if($tab==='profile'): ?>
<div class="content-heading"><div><div class="eyebrow">ПЕРСОНАЖ</div><h2>Основная информация</h2></div><span class="status-pill">Сервер <?= e($server['name']) ?></span></div>
<div class="stat-grid">
<div class="stat-card"><span>Наличные</span><strong><?= format_money(account_value($server,$account,'account_money',0)) ?></strong></div>
<div class="stat-card"><span>В банке</span><strong><?= format_money(account_value($server,$account,'account_bank',0)) ?></strong></div>
<div class="stat-card accent"><span>Донат-рубли</span><strong><?= format_number(account_value($server,$account,'account_donate',0)) ?></strong></div>
<div class="stat-card"><span>Уровень</span><strong><?= format_number(account_value($server,$account,'account_level',0)) ?></strong></div>
<div class="stat-card"><span>Опыт</span><strong><?= format_number(account_value($server,$account,'account_exp',0)) ?></strong></div>
<div class="stat-card"><span>Скин</span><strong><?= e(skin_name((int)account_value($server,$account,'account_skin',0),$server)) ?></strong></div>
<div class="stat-card"><span>VIP</span><strong><?= format_number(account_value($server,$account,'account_vip',0)) ?></strong></div>
<div class="stat-card"><span>Админ-уровень</span><strong><?= format_number(account_value($server,$account,'account_admin',0)) ?></strong></div>
</div>
<div class="profile-panel"><div><span>Игровой аккаунт</span><h3><?= e(account_value($server,$account,'account_name','')) ?></h3><p>Данные считываются непосредственно из базы сервера. Заявки и уведомления привязаны к ID этого аккаунта.</p></div><div class="profile-panel-actions"><a class="button primary" href="<?= e(app_url('donate.php')) ?>">Пополнить баланс</a><a class="button ghost" href="<?= e(app_url('application.php')) ?>">Подать заявку</a></div></div>

<?php elseif($tab==='notifications'): ?>
<div class="content-heading notification-heading"><div><div class="eyebrow">ЦЕНТР УВЕДОМЛЕНИЙ</div><h2>Уведомления</h2></div><?php if($unreadNotifications>0): ?><form method="post"><?= csrf_field() ?><input type="hidden" name="action" value="notifications_read_all"><button class="button ghost compact" type="submit">Прочитать все</button></form><?php endif; ?></div>
<div class="notification-list">
<?php foreach($notifications as $notification): $isUnread=empty($notification['user_read_at']); $link=trim((string)$notification['link_url']); $href=$link===''?'':(preg_match('~^https?://~i',$link)?$link:app_url($link)); ?>
<article class="notification-card <?= e($notification['type']) ?> <?= $isUnread?'unread':'' ?>">
<div class="notification-icon" aria-hidden="true"><?= $notification['type']==='success'?'✓':($notification['type']==='danger'?'!':($notification['type']==='warning'?'!':'i')) ?></div>
<div class="notification-body"><div class="notification-meta"><span><?= e(date('d.m.Y H:i',strtotime($notification['created_at']))) ?></span><?php if($isUnread): ?><b>Новое</b><?php endif; ?></div><h3><?= e($notification['title']) ?></h3><p><?= nl2br(e($notification['message'])) ?></p><div class="notification-actions"><?php if($href!==''): ?><a class="button ghost compact" href="<?= e($href) ?>" <?= preg_match('~^https?://~i',$href)?'target="_blank" rel="noopener"':'' ?>>Открыть</a><?php endif; ?><?php if($isUnread): ?><form method="post"><?= csrf_field() ?><input type="hidden" name="action" value="notification_read"><input type="hidden" name="notification_id" value="<?= (int)$notification['id'] ?>"><button class="notification-read-button" type="submit">Отметить прочитанным</button></form><?php endif; ?></div></div>
</article>
<?php endforeach; ?>
<?php if(!$notifications): ?><div class="empty-state">Уведомлений пока нет.</div><?php endif; ?>
</div>

<?php elseif($tab==='applications'): ?>
<div class="content-heading"><div><div class="eyebrow">КАДРОВЫЙ ОТДЕЛ</div><h2>Мои заявки</h2></div><a class="button primary compact" href="<?= e(app_url('application.php')) ?>">Подать заявку</a></div>
<div class="user-application-list">
<?php foreach($userApplications as $item): ?>
<article class="user-application-card"><div class="user-application-head"><div><span class="status-text <?= e($item['status']) ?>"><?= e(isset($applicationStatusLabels[$item['status']])?$applicationStatusLabels[$item['status']]:$item['status']) ?></span><h3><?= e($item['position_type']==='admin'?'Администратор':'Лидер — '.$item['position_name']) ?></h3></div><time><?= e(date('d.m.Y H:i',strtotime($item['submitted_at']))) ?></time></div><div class="user-application-data"><div><span>Ник</span><b><?= e($item['nickname']) ?></b></div><div><span>Уровень</span><b><?= (int)$item['game_level'] ?></b></div><div><span>Сервер</span><b><?= e($server['name']) ?></b></div></div><?php if(trim((string)$item['review_comment'])!==''): ?><div class="application-review-comment"><span>Комментарий администрации</span><p><?= nl2br(e($item['review_comment'])) ?></p></div><?php elseif($item['status']==='new'): ?><p class="application-waiting-text">Заявка ожидает рассмотрения администрацией.</p><?php endif; ?></article>
<?php endforeach; ?>
<?php if(!$userApplications): ?><div class="empty-state"><p>Вы ещё не подавали заявки с этого аккаунта.</p><a class="button primary" href="<?= e(app_url('application.php')) ?>">Заполнить анкету</a></div><?php endif; ?>
</div>

<?php elseif($tab==='property'): ?>
<div class="content-heading"><div><div class="eyebrow">ИМУЩЕСТВО</div><h2>Ваши активы</h2></div></div>
<div class="property-section"><h3>Автомобили <span><?= count($cars) ?></span></h3><div class="property-grid vehicle-grid <?= count($cars)===1?'vehicle-grid-single':(count($cars)>1?'vehicle-grid-multiple':'vehicle-grid-empty') ?>"><?php foreach($cars as $car): $sid=(int)$server['id']; $modelCol=server_mapping($sid,'car_model_id','model_id'); $numberCol=server_mapping($sid,'car_number','tuning_plate_number'); $regionCol=server_mapping($sid,'car_region','tuning_plate_region'); $plateTypeCol=server_mapping($sid,'car_plate_type','tuning_plate_type'); $c1=server_mapping($sid,'car_color1',''); $c2=server_mapping($sid,'car_color2',''); $modelId=(int)(isset($car[$modelCol])?$car[$modelCol]:0); $vehicleImage=catalog_asset_image('vehicle',$modelId); $plateType=(int)($plateTypeCol&&isset($car[$plateTypeCol])?$car[$plateTypeCol]:0); $plateTemplate=plate_template_by_type($plateType); $plateNumber=$numberCol&&isset($car[$numberCol])?trim((string)$car[$numberCol]):''; $plateRegion=$regionCol&&isset($car[$regionCol])?trim((string)$car[$regionCol]):''; $plateCountry=isset($plateTemplate['country_code'])?strtolower((string)$plateTemplate['country_code']):'generic'; $plateCountry=preg_match('/^[a-z]{2}$/',$plateCountry)?$plateCountry:'generic'; $plateCompact=preg_replace('/[\s\-]+/u','',$plateNumber); $plateParts=array(); $plateIsRussian=$plateCountry==='ru'&&preg_match('/^([A-Za-zА-Яа-я])([0-9]{3})([A-Za-zА-Яа-я]{2})$/u',$plateCompact,$plateParts)===1; ?><article class="property-card vehicle-property-card"><?php if($vehicleImage!==''): ?><div class="property-vehicle-image"><img src="<?= e(asset_url($vehicleImage)) ?>" alt="<?= e(vehicle_name($modelId,$server)) ?>" loading="lazy" draggable="false"></div><?php endif; ?><h4><?= e(vehicle_name($modelId,$server)) ?></h4><?php if($plateNumber!==''): ?><div class="vehicle-plate vehicle-plate--<?= e($plateCountry) ?>"<?php if(!empty($plateTemplate['image'])): ?> style="background-image:url('<?= e(asset_url($plateTemplate['image'])) ?>')"<?php endif; ?>><div class="vehicle-plate-main"><?php if($plateIsRussian): ?><span class="plate-letter"><?= e($plateParts[1]) ?></span><span class="plate-digits"><?= e($plateParts[2]) ?></span><span class="plate-letter plate-letter-pair"><?= e($plateParts[3]) ?></span><?php else: ?><span class="plate-generic"><?= e($plateNumber) ?></span><?php endif; ?></div><?php if($plateRegion!==''): ?><em class="vehicle-plate-region"><?= e($plateRegion) ?></em><?php endif; ?></div><?php endif; ?><?php if($c1&&isset($car[$c1])): ?><small><?= e(vehicle_color_name($car[$c1],$server)) ?><?= $c2&&isset($car[$c2])?' / '.e(vehicle_color_name($car[$c2],$server)):'' ?></small><?php endif; ?></article><?php endforeach; ?><?php if(!$cars): ?><div class="empty-state compact">Автомобилей нет.</div><?php endif; ?></div></div>
<div class="two-column-assets"><div class="asset-list"><h3>Дома <span><?= count($houses) ?></span></h3><?php foreach($houses as $house): $addressCol=server_mapping((int)$server['id'],'house_address',''); ?><div class="asset-row"><b>Дом #<?= e($house[server_mapping((int)$server['id'],'house_id','id')]) ?></b><span><?= $addressCol&&isset($house[$addressCol])?e($house[$addressCol]):'Адрес не настроен' ?></span></div><?php endforeach; ?><?php if(!$houses): ?><div class="empty-state compact">Домов нет.</div><?php endif; ?></div>
<div class="asset-list"><h3>Бизнесы <span><?= count($businesses) ?></span></h3><?php foreach($businesses as $business): $nameCol=server_mapping((int)$server['id'],'business_name','name'); ?><div class="asset-row"><b><?= e(isset($business[$nameCol])?$business[$nameCol]:'Бизнес') ?></b><span>ID <?= e($business[server_mapping((int)$server['id'],'business_id','id')]) ?></span></div><?php endforeach; ?><?php if(!$businesses): ?><div class="empty-state compact">Бизнесов нет.</div><?php endif; ?></div></div>
<div class="asset-list family-card"><h3>Семья</h3><?php if($family): $fname=server_mapping((int)$server['id'],'family_name','name');$frep=server_mapping((int)$server['id'],'family_reputation',''); ?><div class="asset-row"><b><?= e(isset($family[$fname])?$family[$fname]:'Семья') ?></b><span><?= $frep&&isset($family[$frep])?'Репутация: '.e($family[$frep]):'Данные семьи подключены' ?></span></div><?php else: ?><div class="empty-state compact">Вы не состоите в семье.</div><?php endif; ?></div>

<?php elseif($tab==='donate'): ?>
<?php $cabinetDonateBalance=(int)account_value($server,$account,'account_donate',0); $cabinetFlash=flash_get(); ?>
<div class="content-heading"><div><div class="eyebrow">МАГАЗИН</div><h2>Товары и услуги</h2></div><strong class="balance-badge"><?= format_number($cabinetDonateBalance) ?> DR</strong></div>
<?php if($cabinetFlash): ?><div class="notice <?= e($cabinetFlash['type']) ?> shop-separated-notice"><?= e($cabinetFlash['message']) ?></div><?php endif; ?>
<div class="notice warning shop-separated-notice"><b><?= $accountOnline?'Аккаунт сейчас онлайн. ':'' ?></b><?= e(setting('reward_relog_notice','Перед покупкой выйдите с сервера и после начисления полностью перезайдите в аккаунт.')) ?></div>
<div class="cabinet-shop-actions"><a class="button primary" href="<?= e(app_url('donate.php')) ?>">Пополнить баланс</a><span>При нехватке DR покупка целиком откроется в Telegram Stars.</span></div>
<?php if(setting('donate_page_enabled','1')!=='1'||setting('donate_products_enabled','1')!=='1'): ?><div class="notice info"><?= e(setting('donate_unavailable_message','Магазин временно недоступен.')) ?></div><?php else: ?>
<div class="cabinet-shop-catalog"><?php $cabinetHasProducts=false; foreach(product_category_labels() as $shopKey=>$shopLabel): if(empty($shopGroups[$shopKey])) continue; $cabinetHasProducts=true; ?><section class="cabinet-shop-category"><div class="shop-category-heading"><h3><?= e($shopLabel) ?></h3><span><?= count($shopGroups[$shopKey]) ?></span></div><div class="product-grid cabinet-product-grid"><?php foreach($shopGroups[$shopKey] as $product): $price=product_price_donate($product); $stars=product_price_stars($product); $canDonate=$cabinetDonateBalance>=$price; ?><article class="product-card product-card-improved"><div class="product-image-wrap"><img src="<?= e(asset_url(product_display_image($product,$server))) ?>" alt="<?= e($product['name']) ?>" loading="lazy" draggable="false"></div><div class="product-body"><span class="product-category-label"><?= e($shopLabel) ?></span><h3><?= e($product['name']) ?></h3><p><?= e($product['description']) ?></p><div class="reward-text"><?= e(reward_summary(json_decode_array($product['rewards_json']))) ?></div><div class="product-footer"><div class="product-price"><strong><?= format_number($price) ?> DR</strong><small>или <?= format_stars($stars) ?></small></div><form method="post"><?= csrf_field() ?><input type="hidden" name="action" value="buy_product"><input type="hidden" name="product_id" value="<?= (int)$product['id'] ?>"><button class="button <?= $canDonate?'primary':'ghost' ?> compact" type="submit" <?= !$canDonate&&!telegram_payments_enabled()?'disabled':'' ?>><?= $canDonate?'Купить за DR':'Купить за Stars' ?></button></form></div></div></article><?php endforeach; ?></div></section><?php endforeach; ?><?php if(!$cabinetHasProducts): ?><div class="empty-state">Товары ещё не добавлены.</div><?php endif; ?></div>
<?php endif; ?>

<?php elseif($tab==='roulette'): ?>
<div class="content-heading"><div><div class="eyebrow">РУЛЕТКА</div><h2>Испытайте удачу</h2></div><strong class="balance-badge"><span data-roulette-balance><?= (int)$rouletteBalance ?></span> прокр.</strong></div>
<?php if(setting('roulette_enabled','0')!=='1'): ?><div class="notice info">Рулетка пока недоступна. Администрация ещё настраивает призы.</div>
<?php elseif(!$rouletteReady): ?><div class="notice error">Рулетка временно остановлена: сумма вероятностей активных призов не равна 100%.</div>
<?php else: ?>
<div class="roulette-machine" data-roulette data-endpoint="<?= e(app_url('roulette_spin.php')) ?>" data-csrf="<?= e(csrf_token()) ?>" data-sound-spin="<?= e(asset_url('assets/audio/roulette-spin.wav')) ?>" data-sound-win="<?= e(asset_url('assets/audio/roulette-win.wav')) ?>" data-prizes='<?= e(json_encode_safe(array_map(function($p){return array('id'=>(int)$p['id'],'name'=>$p['name'],'image'=>asset_url($p['image']));},$roulettePrizes))) ?>'>
<div class="roulette-machine-glow" aria-hidden="true"></div><div class="roulette-pointer" aria-hidden="true"><span></span></div><div class="roulette-window"><div class="roulette-track" data-roulette-track></div></div><div class="roulette-controls"><div><span>Доступно прокруток</span><b><span data-roulette-balance><?= (int)$rouletteBalance ?></span></b></div><button class="button primary large roulette-spin-button" type="button" data-roulette-spin <?= $rouletteBalance<1?'disabled':'' ?>><span>Крутить рулетку</span></button></div><div class="roulette-message" data-roulette-message role="status" aria-live="polite"></div></div>
<div class="roulette-result" data-roulette-result hidden role="dialog" aria-modal="true" aria-labelledby="roulette-result-title"><div class="roulette-result-card"><div class="roulette-confetti" data-confetti aria-hidden="true"></div><div class="roulette-result-shine" aria-hidden="true"></div><img data-result-image alt=""><span>ВАШ ВЫИГРЫШ</span><h3 id="roulette-result-title" data-result-name></h3><p data-result-reward></p><button class="button primary large" type="button" data-result-close>Забрать</button></div></div>
<?php endif; ?>
<div class="notice warning roulette-relog-notice"><b><?= $accountOnline?'Аккаунт сейчас онлайн. ':'' ?></b><?= e(setting('reward_relog_notice','Перед покупкой выйдите с сервера и после операций полностью перезайдите в аккаунт.')) ?></div>
<div class="roulette-purchase-grid">
<section class="roulette-buy-card"><span>За донат-баланс</span><h3><?= format_number(setting('roulette_price_donate','100')) ?> DR</h3><p>Списывается из игровой колонки rub. При нехватке используйте Telegram Stars.</p><form method="post"><?= csrf_field() ?><input type="hidden" name="action" value="roulette_buy_donate"><button class="button primary wide" type="submit" <?= setting('roulette_enabled','0')!=='1'||!$rouletteReady?'disabled':'' ?>>Купить 1 прокрутку</button></form></section>
<section class="roulette-buy-card"><span>Через Telegram-бота</span><h3><?= format_stars(setting('roulette_price_stars','100')) ?></h3><p>После оплаты Stars бот сообщит сайту, и прокрутка автоматически появится в кабинете.</p><form method="post"><input type="hidden" name="action" value="roulette_buy_stars"><?= csrf_field() ?><button class="button ghost wide" type="submit" <?= setting('roulette_enabled','0')!=='1'||!$rouletteReady||!telegram_payments_enabled()?'disabled':'' ?>>Оплатить в Telegram</button></form></section>
</div>
<div class="content-heading roulette-prizes-heading"><div><div class="eyebrow">ВОЗМОЖНЫЕ НАГРАДЫ</div><h2>Все призы</h2></div><?php if(is_site_admin_context($context)): ?><span class="admin-only-note">Вероятности видны только администраторам</span><?php endif; ?></div>
<div class="roulette-prize-grid"><?php foreach($roulettePrizes as $prize): ?><article class="roulette-prize-card"><div class="roulette-prize-visual"><img src="<?= e(asset_url($prize['image'])) ?>" alt="<?= e($prize['name']) ?>"></div><div><h3><?= e($prize['name']) ?></h3><p><?= e($prize['description']) ?></p><?php if(is_site_admin_context($context)): ?><b class="roulette-admin-probability"><?= e(number_format((float)$prize['probability'],2,'.','')) ?>%</b><?php endif; ?></div></article><?php endforeach; ?><?php if(!$roulettePrizes): ?><div class="empty-state">Призы ещё не добавлены.</div><?php endif; ?></div>
<?php if($rouletteHistory): ?><div class="content-heading roulette-history-heading"><div><div class="eyebrow">ИСТОРИЯ</div><h2>Последние выигрыши</h2></div></div><div class="roulette-history"><?php foreach($rouletteHistory as $spin): $spinStatus=(string)$spin['status']; $spinLabel=$spinStatus==='succeeded'?'Начислено':($spinStatus==='failed'?'Ошибка':'Обработка'); ?><div><span><?= e(date('d.m.Y H:i',strtotime($spin['created_at']))) ?></span><b><?= e($spin['prize_name']) ?></b><em class="order-status <?= e($spinStatus) ?>"><?= e($spinLabel) ?></em></div><?php endforeach; ?></div><?php endif; ?>

<?php elseif($tab==='promo'): ?>
<div class="content-heading"><div><div class="eyebrow">БОНУСЫ</div><h2>Активация промокода</h2></div></div><div class="form-card"><p>Промокод вводится только на сайте. Награду полностью настраивает администрация проекта.</p><form method="post" class="inline-form"><?= csrf_field() ?><input type="hidden" name="action" value="promo"><input name="code" placeholder="LONG2026" autocomplete="off" required><button class="button primary" type="submit">Активировать</button></form></div>

<?php elseif($tab==='security'): ?>
<div class="content-heading"><div><div class="eyebrow">БЕЗОПАСНОСТЬ</div><h2>Смена игрового пароля</h2></div></div><div class="form-card"><p>Алгоритм хеширования задаётся отдельно для каждого сервера в админ-панели. Сейчас: <b><?= e($server['auth_algorithm']) ?></b>.</p><form method="post" class="stack-form narrow"><?= csrf_field() ?><input type="hidden" name="action" value="password"><label>Текущий пароль<input type="password" name="old_password" required></label><label>Новый пароль<input type="password" name="new_password" minlength="6" required></label><label>Повторите новый пароль<input type="password" name="new_password_repeat" minlength="6" required></label><button class="button primary" type="submit">Изменить пароль</button></form></div>

<?php elseif($tab==='history'): ?>
<div class="content-heading"><div><div class="eyebrow">ПЛАТЕЖИ</div><h2>История заказов</h2></div></div>
<div class="orders-table"><div class="orders-head"><span>Дата</span><span>Сумма</span><span>Награда</span><span>Статус</span></div><?php foreach($orders as $order): ?><div class="orders-row"><span><?= e(date('d.m.Y H:i',strtotime($order['created_at']))) ?></span><b><?= (int)$order['amount_stars']>0?format_stars($order['amount_stars']):((float)$order['amount_rub']>0?format_number($order['amount_rub']).' DR':'—') ?></b><span><?= e(reward_summary(json_decode_array($order['rewards_json']))) ?></span><strong class="order-status <?= e($order['status']) ?>"><?= e($order['status']) ?></strong></div><?php endforeach; ?><?php if(!$orders): ?><div class="empty-state compact">Оплат пока нет.</div><?php endif; ?></div>
<?php endif; ?>
</div></div></section>
<?php require __DIR__ . '/includes/footer.php'; ?>
