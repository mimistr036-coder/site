<?php
require_once __DIR__ . '/includes/bootstrap.php';
$context = current_account_context();
if (!$context) {
    flash_set('error', 'Перед подачей заявки войдите в игровой аккаунт.');
    redirect_to('login.php?return=application.php');
}
$server = $context['server'];
$account = $context['account'];
$accountId = (string) account_value($server, $account, 'account_id', '');
$nickname = (string) account_value($server, $account, 'account_name', '');
$gameLevel = (int) account_value($server, $account, 'account_level', 0);
$positions = application_positions(true);
$error = '';
$success = !empty($_GET['sent']) && !empty($_SESSION['application_sent']);
if ($success) {
    unset($_SESSION['application_sent']);
}
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    try {
        verify_csrf();
        if (!empty($_POST['website'])) {
            throw new Exception('Не удалось отправить форму.');
        }
        $lastSubmit = isset($_SESSION['application_last_submit']) ? (int) $_SESSION['application_last_submit'] : 0;
        if ($lastSubmit > 0 && time() - $lastSubmit < 20) {
            throw new Exception('Подождите несколько секунд перед повторной отправкой.');
        }
        submit_application($context, $_POST);
        $_SESSION['application_last_submit'] = time();
        $_SESSION['application_sent'] = 1;
        redirect_to('application.php?sent=1');
    } catch (Exception $e) {
        $error = $e->getMessage();
    }
}
$selectedPosition = isset($_POST['position_id']) ? (int) $_POST['position_id'] : 0;
$themePalette = theme_palette(setting('primary_color','#0030CE'));
?>
<!doctype html>
<html lang="ru">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<meta name="robots" content="noindex,nofollow">
<title>Заявка на должность — LONG MOBILE</title>
<link rel="stylesheet" href="<?= e(asset_url('assets/css/site.css')) ?>?v=4.3.1">
<style>:root{--accent:<?= e($themePalette['accent']) ?>;--page-bg:<?= e($themePalette['bg']) ?>;--panel:<?= e($themePalette['panel']) ?>;--panel-2:<?= e($themePalette['panel_2']) ?>;--muted:<?= e($themePalette['muted']) ?>}</style>
</head>
<body class="application-page">
<div class="application-glow one"></div><div class="application-glow two"></div>
<main class="application-wrap">
<section class="application-intro">
    <div class="application-brand"><span>LM</span><div><b>LONG MOBILE</b><small>Кадровый отдел проекта</small></div></div>
    <div class="eyebrow">ЗАЯВКА НА ДОЛЖНОСТЬ</div>
    <h1>Станьте частью команды проекта</h1>
    <p>Игровые данные берутся из личного кабинета. После рассмотрения решение и комментарий администрации появятся в уведомлениях.</p>
    <div class="application-account-chip"><div><span>Аккаунт</span><b><?= e($nickname) ?></b></div><div><span>Сервер</span><b><?= e($server['name']) ?></b></div><div><span>Уровень</span><b><?= (int) $gameLevel ?></b></div></div>
    <div class="application-rules"><div><b>01</b><span>Укажите актуальные данные</span></div><div><b>02</b><span>Откройте доступ к скриншоту /time</span></div><div><b>03</b><span>Следите за ответом в кабинете</span></div></div>
    <a class="application-back-link" href="<?= e(app_url('cabinet.php?tab=applications')) ?>">← Вернуться в личный кабинет</a>
</section>
<section class="application-card">
<?php if($success): ?>
<div class="application-success"><span>✓</span><h2>Заявка отправлена</h2><p>Она привязана к аккаунту <b><?= e($nickname) ?></b>. Решение администрации и комментарий появятся в уведомлениях личного кабинета.</p><div class="application-success-actions"><a class="application-button" href="<?= e(app_url('cabinet.php?tab=applications')) ?>">Мои заявки</a><a class="button ghost wide" href="<?= e(app_url('cabinet.php?tab=notifications')) ?>">Уведомления</a></div></div>
<?php elseif(!$positions): ?>
<div class="application-success closed"><span>—</span><h2>Набор временно закрыт</h2><p>Сейчас нет доступных должностей. Проверьте страницу позднее.</p><a class="button ghost" href="<?= e(app_url('cabinet.php')) ?>">Вернуться в кабинет</a></div>
<?php else: ?>
<div class="application-card-head"><span>Анкета кандидата</span><strong><?= e(date('d.m.Y')) ?></strong></div>
<?php if($error): ?><div class="application-alert"><?= e($error) ?></div><?php endif; ?>
<form method="post" class="application-form"><?= csrf_field() ?><input class="application-honeypot" type="text" name="website" tabindex="-1" autocomplete="off">
<div class="application-section-title"><span>1</span><div><b>Игровые данные</b><small>Автоматически получены из личного кабинета</small></div></div>
<label>Должность<select name="position_id" required><option value="">Выберите должность</option><?php foreach($positions as $position): ?><option value="<?= (int)$position['id'] ?>" <?= $selectedPosition===(int)$position['id']?'selected':'' ?>><?= e($position['position_type']==='admin'?'Администратор':'Лидер организации — '.$position['name']) ?></option><?php endforeach; ?></select></label>
<div class="application-grid application-autofill-grid"><label>Сервер<input value="<?= e($server['name']) ?>" readonly></label><label>Ваш ник<input value="<?= e($nickname) ?>" readonly></label></div>
<div class="application-grid application-autofill-grid"><label>ID аккаунта<input value="<?= e($accountId) ?>" readonly></label><label>Игровой уровень<input value="<?= (int)$gameLevel ?>" readonly></label></div>
<label>Ссылка на скриншот игровой статистики с /time<input type="url" name="screenshot_url" maxlength="700" value="<?= e(isset($_POST['screenshot_url'])?$_POST['screenshot_url']:'') ?>" placeholder="https://imgur.com/..." required><small>Ссылка должна открываться без авторизации.</small></label>
<label>Есть ли у вас опыт на должности администратора или лидера?<textarea name="admin_experience" rows="4" maxlength="5000" required><?= e(isset($_POST['admin_experience'])?$_POST['admin_experience']:'') ?></textarea></label>
<label>Для чего вы идёте на пост?<textarea name="motivation" rows="5" maxlength="5000" required><?= e(isset($_POST['motivation'])?$_POST['motivation']:'') ?></textarea></label>
<div class="application-section-title"><span>2</span><div><b>О вас</b><small>Контактная и общая информация</small></div></div>
<div class="application-grid"><label>Ваше имя<input name="real_name" maxlength="120" value="<?= e(isset($_POST['real_name'])?$_POST['real_name']:'') ?>" autocomplete="name" required></label><label>Ваш возраст<input type="number" name="age" min="10" max="100" value="<?= e(isset($_POST['age'])?$_POST['age']:'') ?>" required></label></div>
<div class="application-grid"><label>Ваш часовой пояс<input name="timezone" maxlength="100" value="<?= e(isset($_POST['timezone'])?$_POST['timezone']:'') ?>" placeholder="Europe/Moscow / UTC+3" data-timezone-input required></label><label>Страна и город проживания<input name="location" maxlength="190" value="<?= e(isset($_POST['location'])?$_POST['location']:'') ?>" autocomplete="address-level2" required></label></div>
<div class="application-section-title"><span>3</span><div><b>Аккаунты для связи</b><small>Укажите актуальные данные форума и VK</small></div></div>
<div class="application-grid application-contact-grid">
<label>Форумный аккаунт<input name="forum_account" maxlength="255" value="<?= e(isset($_POST['forum_account'])?$_POST['forum_account']:'') ?>" placeholder="Ссылка на профиль или ник на форуме" required><small>Можно указать полный адрес профиля или точный ник.</small></label>
<label data-vk-field>Аккаунт VK<input name="vk_account" maxlength="255" value="<?= e(isset($_POST['vk_account'])?$_POST['vk_account']:'') ?>" placeholder="https://vk.com/username" data-vk-input <?= !empty($_POST['vk_missing'])?'disabled':'required' ?>><small>Ссылка на страницу или короткое имя.</small></label>
</div>
<label class="application-no-vk"><input type="checkbox" name="vk_missing" value="1" data-vk-missing <?= !empty($_POST['vk_missing'])?'checked':'' ?>><span><b>У меня нет аккаунта VK</b><small>Отметьте этот пункт, если страницу VK указать невозможно.</small></span></label>
<div class="application-date"><span>Дата отправки</span><b><?= e(date('d.m.Y H:i')) ?></b><small>Заполняется автоматически</small></div>
<button class="application-button" type="submit">Отправить заявку</button>
<p class="application-consent">Отправляя форму, вы подтверждаете достоверность указанных данных.</p>
</form>
<?php endif; ?>
</section>
</main>
<script>(function(){
var timezone=document.querySelector('[data-timezone-input]');
if(timezone&&!timezone.value&&window.Intl){try{timezone.value=Intl.DateTimeFormat().resolvedOptions().timeZone||'';}catch(e){}}
var missing=document.querySelector('[data-vk-missing]');
var vk=document.querySelector('[data-vk-input]');
var field=document.querySelector('[data-vk-field]');
function updateVk(){if(!missing||!vk)return;var off=missing.checked;vk.disabled=off;vk.required=!off;if(field){field.classList.toggle('is-disabled',off);}if(off){vk.value='';}}
if(missing){missing.addEventListener('change',updateVk);updateVk();}
})();</script>
</body>
</html>
