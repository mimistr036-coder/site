<?php
require_once __DIR__ . '/includes/bootstrap.php';
$pageTitle = 'Рейтинг игроков';
$metaDescription = 'Рейтинг игроков LONG MOBILE по состоянию на выбранном сервере.';
$servers = servers_all(false);
$server = current_server();
$rows = array(); $error='';
if ($server) { try { $rows = top_accounts_by_money($server, 50); } catch(Exception $e){ $error=$e->getMessage(); } }
require __DIR__ . '/includes/header.php';
?>
<section class="page-hero compact-page"><div class="shell"><div class="eyebrow">РЕЙТИНГ СЕРВЕРА</div><h1>Топ по деньгам</h1><p>Выбери сервер и посмотри самых состоятельных игроков.</p></div></section>
<section class="section"><div class="shell">
<form method="get" class="server-select-form"><label>Сервер<select name="server" onchange="this.form.submit()"><?php foreach($servers as $s): ?><option value="<?= (int)$s['id'] ?>" <?= $server&&(int)$server['id']===(int)$s['id']?'selected':'' ?>><?= e($s['name']) ?></option><?php endforeach; ?></select></label></form>
<?php if($error): ?><div class="notice error"><?= e($error) ?></div><?php endif; ?>
<div class="top-table"><div class="top-head"><span>Место</span><span>Игрок</span><span>Уровень</span><span>Состояние</span></div><?php foreach($rows as $i=>$row): ?><div class="top-row"><span class="place"><?= $i+1 ?></span><b><?= e($row['nickname']) ?></b><span><?= (int)$row['level'] ?></span><strong><?= format_money($row['money']) ?></strong></div><?php endforeach; ?><?php if(!$rows): ?><div class="empty-state compact">Нет данных для рейтинга.</div><?php endif; ?></div>
</div></section>
<?php require __DIR__ . '/includes/footer.php'; ?>
