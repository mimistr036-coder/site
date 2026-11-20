<?php
require_once __DIR__ . '/includes/bootstrap.php';
$pageTitle = 'Новости';
$metaDescription = 'Новости LONG MOBILE: обновления игры, новые автомобили, события, акции и важные объявления проекта.';
$page = max(1, isset($_GET['page']) ? (int) $_GET['page'] : 1);
$perPage = 9;
$items = news_list($perPage, ($page-1)*$perPage, true);
require __DIR__ . '/includes/header.php';
?>
<section class="page-hero compact-page"><div class="shell"><div class="eyebrow">LONG MOBILE</div><h1>Новости проекта</h1><p>Обновления, события, акции и важные объявления.</p></div></section>
<section class="section"><div class="shell"><div class="news-grid-page">
<?php foreach ($items as $item): ?><a class="news-list-card" href="<?= e(app_url('news_view.php?id='.(int)$item['id'])) ?>"><img src="<?= e(asset_url($item['image'])) ?>" alt="<?= e($item['title']) ?>" loading="lazy" width="720" height="405"><div><time><?= e(date('d.m.Y',strtotime($item['published_at']?:$item['created_at']))) ?></time><h2><?= e($item['title']) ?></h2><p><?= e(short_text($item['excerpt'],180)) ?></p><span>Читать новость</span></div></a><?php endforeach; ?>
<?php if (!$items): ?><div class="empty-state">Новостей на этой странице нет.</div><?php endif; ?>
</div><div class="pagination"><?php if($page>1): ?><a class="button ghost" href="?page=<?= $page-1 ?>">Назад</a><?php endif; ?><?php if(count($items)===$perPage): ?><a class="button ghost" href="?page=<?= $page+1 ?>">Дальше</a><?php endif; ?></div></div></section>
<?php require __DIR__ . '/includes/footer.php'; ?>
