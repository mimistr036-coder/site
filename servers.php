<?php
require_once __DIR__ . '/includes/bootstrap.php';
$pageTitle = 'Игровые серверы';
$metaDescription = 'Список игровых серверов LONG MOBILE: выбери город, проверь онлайн и войди в свой игровой аккаунт.';
$servers = servers_all(false);
$selectedServer = current_server();
$statuses = array();
$totalOnline = 0;
$totalCapacity = 0;
$availableServers = 0;
foreach ($servers as $server) {
    try {
        $statuses[(int) $server['id']] = server_status($server, false);
    } catch (Exception $e) {
        $statuses[(int) $server['id']] = array('online'=>null,'max_online'=>$server['max_players'],'reachable'=>false,'maintenance'=>false);
    }
    $status = $statuses[(int) $server['id']];
    $online = isset($status['online']) && $status['online'] !== null ? max(0, (int) $status['online']) : 0;
    $capacity = max(1, (int) (isset($status['max_online']) ? $status['max_online'] : $server['max_players']));
    $totalOnline += $online;
    $totalCapacity += $capacity;
    if (!empty($status['reachable']) && empty($status['maintenance'])) { $availableServers++; }
}
require __DIR__ . '/includes/header.php';
?>
<section class="lm-servers-page-hero">
    <div class="shell lm-servers-page-hero-shell">
        <div class="lm-servers-page-copy">
            <div class="eyebrow">LONG MOBILE / SERVERS</div>
            <h1>Выбери свой <strong>город</strong></h1>
            <p>Все игровые миры LONG MOBILE в одном месте. Смотри актуальный онлайн, состояние сервера и заходи в аккаунт нужного города.</p>
            <div class="lm-servers-page-actions">
                <a class="button primary" href="#server-list"><i class="fa-solid fa-server" aria-hidden="true"></i><span>Выбрать сервер</span></a>
                <a class="button ghost" href="<?= e(app_url('download.php')) ?>"><i class="fa-brands fa-android" aria-hidden="true"></i><span>Скачать игру</span></a>
            </div>
        </div>
        <div class="lm-servers-summary" aria-label="Общая статистика серверов">
            <div><span>Сейчас в игре</span><b data-lm-counter="<?= (int) $totalOnline ?>"><?= format_number($totalOnline) ?></b><small>игроков</small></div>
            <div><span>Доступно</span><b><?= (int) $availableServers ?><em>/<?= count($servers) ?></em></b><small>серверов</small></div>
            <div><span>Общая вместимость</span><b><?= format_number($totalCapacity) ?></b><small>слотов</small></div>
        </div>
    </div>
</section>

<section class="lm-servers-catalog" id="server-list">
    <div class="shell">
        <div class="lm-servers-catalog-head">
            <div>
                <span class="lm-servers-catalog-kicker">Игровые миры</span>
                <h2>Серверы LONG MOBILE</h2>
            </div>
            <p>Нажми на карточку сервера — он будет выбран автоматически перед входом в игровой аккаунт.</p>
        </div>

        <div class="lm-servers-page-grid">
        <?php foreach ($servers as $index => $server):
            $status = $statuses[(int)$server['id']];
            $online = isset($status['online']) && $status['online'] !== null ? max(0, (int)$status['online']) : null;
            $max = max(1,(int)(isset($status['max_online'])?$status['max_online']:$server['max_players']));
            $isOnline = !empty($status['reachable']) && empty($status['maintenance']);
            $isMaintenance = !empty($status['maintenance']);
            $selected = $selectedServer && (int)$selectedServer['id']===(int)$server['id'];
            $percent = $online === null ? 0 : min(100, max(0, ($online / $max) * 100));
            $description = trim((string) $server['description']);
            if ($description === '') { $description = 'Живой игровой мир LONG MOBILE с общей экономикой, событиями и активным сообществом.'; }
            $image = trim((string) $server['card_image']);
            if ($image === '') { $image = 'assets/img/server-default.webp'; }
            $accent = css_color((string) $server['accent_color'], '#0030CE');
        ?>
            <a class="lm-server-world<?= $selected?' is-selected':'' ?><?= $isMaintenance?' is-maintenance':'' ?>" href="<?= e(app_url('login.php?server='.(int)$server['id'])) ?>" style="--server-accent:<?= e($accent) ?>;--server-image:url('<?= e(asset_url($image)) ?>')">
                <div class="lm-server-world-image" aria-hidden="true"></div>
                <div class="lm-server-world-content">
                    <div class="lm-server-world-topline">
                        <span class="lm-server-world-index"><?= str_pad((string)($index+1),2,'0',STR_PAD_LEFT) ?></span>
                        <div class="lm-server-world-badges">
                            <?php if ($selected): ?><span class="is-selected-badge">Выбран</span><?php endif; ?>
                            <?php if ((int)$server['x2_enabled'] === 1): ?><span class="is-x2">x2</span><?php endif; ?>
                            <span class="is-status<?= $isOnline?' online':'' ?><?= $isMaintenance?' maintenance':'' ?>"><i></i><?= $isMaintenance?'Техработы':($isOnline?'Online':'Offline') ?></span>
                        </div>
                    </div>
                    <div class="lm-server-world-title">
                        <span><?= e(trim((string)$server['short_name']) !== '' ? $server['short_name'] : 'LONG MOBILE') ?></span>
                        <h3><?= e($server['name']) ?></h3>
                    </div>
                    <p><?= e($description) ?></p>
                    <div class="lm-server-world-capacity">
                        <div><span>Онлайн</span><b><?= $online===null?'—':format_number($online) ?> <em>/ <?= format_number($max) ?></em></b></div>
                        <div class="lm-server-world-meter"><span style="width:<?= e(number_format($percent, 2, '.', '')) ?>%"></span></div>
                    </div>
                    <div class="lm-server-world-footer">
                        <span><?= $isMaintenance ? 'Сервер временно недоступен' : ($isOnline ? 'Можно заходить прямо сейчас' : 'Статус обновится автоматически') ?></span>
                        <b>Выбрать <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></b>
                    </div>
                </div>
            </a>
        <?php endforeach; ?>
        <?php if(!$servers): ?><div class="empty-state">Серверы пока не добавлены.</div><?php endif; ?>
        </div>

        <?php if ($servers): ?>
        <div class="lm-servers-help">
            <div><i class="fa-solid fa-circle-info" aria-hidden="true"></i><span><b>Нет клиента?</b> Сначала установи LONG MOBILE на Android, затем вернись сюда и выбери сервер.</span></div>
            <a href="<?= e(app_url('download.php')) ?>">Перейти к установке <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></a>
        </div>
        <?php endif; ?>
    </div>
</section>
<?php require __DIR__ . '/includes/footer.php'; ?>
