<?php
require_once __DIR__ . '/includes/bootstrap.php';
$item = news_by_id(isset($_GET['id']) ? (int) $_GET['id'] : 0, true);
if (!$item) { http_response_code(404); $pageTitle='Новость не найдена'; $metaRobots='noindex,follow'; require __DIR__.'/includes/header.php'; echo '<section class="section"><div class="shell empty-state">Новость не найдена.</div></section>'; require __DIR__.'/includes/footer.php'; exit; }
$pageTitle = $item['title'];
$metaDescription = short_text($item['excerpt'] !== '' ? $item['excerpt'] : strip_tags($item['content']), 170);
$metaImage = $item['image'];
$ogType = 'article';
$publishedDate = date(DATE_ATOM, strtotime($item['published_at'] ?: $item['created_at']));
$modifiedDate = date(DATE_ATOM, strtotime($item['updated_at'] ?: ($item['published_at'] ?: $item['created_at'])));
$structuredData = array(
    '@context' => 'https://schema.org',
    '@type' => 'NewsArticle',
    'headline' => $item['title'],
    'description' => $metaDescription,
    'image' => array(seo_absolute_asset($item['image'])),
    'datePublished' => $publishedDate,
    'dateModified' => $modifiedDate,
    'mainEntityOfPage' => public_url('news_view.php?id=' . (int) $item['id']),
    'author' => array('@type' => 'Organization', 'name' => setting('site_name', 'LONG MOBILE')),
    'publisher' => array('@id' => public_url('') . '#organization')
);
require __DIR__ . '/includes/header.php';
?>
<article class="article-page"><div class="article-cover" style="background-image:linear-gradient(180deg,rgba(5,6,9,.15),#0b0c0f),url('<?= e(asset_url($item['image'])) ?>')"><div class="shell"><time><?= e(date('d.m.Y',strtotime($item['published_at']?:$item['created_at']))) ?></time><h1><?= e($item['title']) ?></h1></div></div><div class="shell article-content"><?= $item['content'] ?></div></article>
<?php require __DIR__ . '/includes/footer.php'; ?>
