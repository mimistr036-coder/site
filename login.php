<?php
require_once __DIR__ . '/includes/bootstrap.php';
$pageTitle = 'Вход в аккаунт';
$metaDescription = 'Вход в личный кабинет LONG MOBILE.';
$servers = servers_all(false);
$error = '';
$server = null;
$returnPath = isset($_GET['return']) ? trim((string) $_GET['return']) : (isset($_POST['return']) ? trim((string) $_POST['return']) : '');
$allowedReturns = array('application.php','cabinet.php?tab=notifications','cabinet.php?tab=applications','donate.php');
if (!in_array($returnPath, $allowedReturns, true)) { $returnPath = ''; }
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    try {
        verify_csrf();
        $server = server_by_id((int) $_POST['server_id']);
        if (!$server || (int) $server['is_enabled'] !== 1) {
            throw new Exception('Выбранный сервер недоступен.');
        }
        if ((int) $server['maintenance_mode'] === 1) {
            throw new Exception('На сервере проводятся технические работы.');
        }
        login_account($server, trim((string) $_POST['nickname']), (string) $_POST['password']);
        flash_set('success', 'Вы вошли в аккаунт сервера ' . $server['name'] . '.');
        redirect_to($returnPath !== '' ? $returnPath : 'cabinet.php');
    } catch (PDOException $e) {
        log_runtime_error('login game database: ' . $e->getMessage());
        $sqlCode = (string) $e->getCode();
        $sqlMessage = (string) $e->getMessage();
        if ($sqlCode === '42S02' || strpos($sqlMessage, '1146') !== false) {
            $table = $server ? account_table($server) : 'accounts';
            $error = 'Игровая база подключена, но таблица аккаунтов «' . $table . '» не найдена. Укажите настоящее имя таблицы в mapping accounts_table или подключите правильную игровую базу.';
        } elseif ($sqlCode === '42S22' || strpos($sqlMessage, '1054') !== false) {
            $error = 'Таблица аккаунтов найдена, но одна из настроенных колонок отсутствует. Проверьте mappings колонок аккаунта.';
        } else {
            $error = 'Не удалось прочитать игровую базу. Проверьте реквизиты подключения, порт и mappings сервера.';
        }
    } catch (Exception $e) {
        $error = $e->getMessage();
    }
}
$selected = current_server();
require __DIR__ . '/includes/header.php';
?>
<section class="page-hero compact-page"><div class="shell"><div class="eyebrow">ЛИЧНЫЙ КАБИНЕТ</div><h1>Вход в игровой аккаунт</h1><p>На каждом сервере используется отдельный игровой аккаунт.</p></div></section>
<section class="section auth-section"><div class="shell auth-layout">
<div class="auth-card">
<?php if ($error): ?><div class="notice error"><?= e($error) ?></div><?php endif; ?>
<form method="post" class="stack-form">
<?= csrf_field() ?><?php if($returnPath!==''): ?><input type="hidden" name="return" value="<?= e($returnPath) ?>"><?php endif; ?>
<label>Сервер<select name="server_id" required><?php foreach ($servers as $server): ?><option value="<?= (int)$server['id'] ?>" <?= $selected && (int)$selected['id']===(int)$server['id']?'selected':'' ?>><?= e($server['name']) ?></option><?php endforeach; ?></select></label>
<label>Игровой ник<input name="nickname" autocomplete="username" required></label>
<label>Игровой пароль<input type="password" name="password" autocomplete="current-password" required></label>
<button class="button primary wide" type="submit">Войти</button>
</form>
<p class="form-note">Регистрация выполняется в игре. Для входа используй игровой ник и пароль.</p><p class="form-note admin-login-note"><a href="<?= e(app_url('admin/login.php')) ?>">Отдельный вход для администрации</a></p>
</div>
<div class="auth-info"><div class="eyebrow">ЕДИНЫЙ ИНТЕРФЕЙС</div><h2>Всё о персонаже в одном месте</h2><ul><li>Проверяй деньги, банк и донат-баланс</li><li>Смотри машины, дома, бизнесы и семью</li><li>Активируй промокоды и покупай услуги</li><li>Безопасно меняй игровой пароль</li></ul></div>
</div></section>
<?php require __DIR__ . '/includes/footer.php'; ?>
