<?php
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/includes/core.php';
header('Content-Type: text/plain; charset=UTF-8');
echo "User-agent: *\n";
echo "Allow: /\n";
$base = rtrim(BASE_URL, '/');
foreach (array('/admin/', '/includes/', '/cache/', '/uploads/.htaccess', '/config.php', '/install.php', '/logout.php', '/payment_return.php', '/roulette_spin.php') as $path) {
    echo 'Disallow: ' . $base . $path . "\n";
}
echo 'Sitemap: ' . public_url('sitemap.xml') . "\n";
