<?php
require_once __DIR__ . '/includes/bootstrap.php';
header('Content-Type: application/xml; charset=UTF-8');
$urls = array(
    array('loc' => public_url('index.php'), 'changefreq' => 'weekly', 'priority' => '1.0'),
    array('loc' => public_url('servers.php'), 'changefreq' => 'hourly', 'priority' => '0.9'),
    array('loc' => public_url('download.php'), 'changefreq' => 'weekly', 'priority' => '0.9'),
    array('loc' => public_url('news.php'), 'changefreq' => 'daily', 'priority' => '0.8'),
    array('loc' => public_url('top.php'), 'changefreq' => 'daily', 'priority' => '0.6'),
    array('loc' => public_url('donate.php'), 'changefreq' => 'weekly', 'priority' => '0.6')
);
$offset = 0;
do {
    $batch = news_list(100, $offset, true);
    foreach ($batch as $item) {
        $urls[] = array(
            'loc' => public_url('news_view.php?id=' . (int) $item['id']),
            'lastmod' => date('c', strtotime($item['updated_at'] ?: ($item['published_at'] ?: $item['created_at']))),
            'changefreq' => 'monthly',
            'priority' => '0.7'
        );
    }
    $offset += count($batch);
} while (count($batch) === 100 && $offset < 5000);
echo '<?xml version="1.0" encoding="UTF-8"?>' . "\n";
echo '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">' . "\n";
foreach ($urls as $url) {
    echo "  <url>\n";
    echo '    <loc>' . htmlspecialchars($url['loc'], ENT_XML1, 'UTF-8') . "</loc>\n";
    if (!empty($url['lastmod'])) { echo '    <lastmod>' . htmlspecialchars($url['lastmod'], ENT_XML1, 'UTF-8') . "</lastmod>\n"; }
    echo '    <changefreq>' . $url['changefreq'] . "</changefreq>\n";
    echo '    <priority>' . $url['priority'] . "</priority>\n";
    echo "  </url>\n";
}
echo '</urlset>';
