<?php
require_once __DIR__ . '/includes/bootstrap.php';
$pageTitle = 'Мобильная ролевая игра';
$metaDescription = 'LONG MOBILE — мобильная ролевая игра с открытым миром, автомобилями, работами, бизнесом, семьями и регулярными событиями.';
$servers = servers_all(false);
$news = news_list(3, 0, true);
$selectedServer = current_server();

$launcherApkSetting = trim((string) setting('launcher_apk', ''));
$launcherUrlSetting = trim((string) setting('launcher_url', ''));
$launcher = $launcherApkSetting !== '' ? asset_url($launcherApkSetting) : ($launcherUrlSetting !== '' ? $launcherUrlSetting : '#');
$launcherAvailable = $launcher !== '#';
$launcherVersion = trim((string) setting('launcher_version', ''));
$launcherAndroid = trim((string) setting('launcher_android', 'Android 8.0+'));
$launcherSize = trim((string) setting('launcher_size', ''));
$launcherButtonText = trim((string) setting('launcher_button_text', 'Скачать APK'));
if ($launcherButtonText === '') {
    $launcherButtonText = 'Скачать APK';
}
if ($launcherSize === '' && $launcherApkSetting !== '') {
    $relativeApk = ltrim(str_replace('\\', '/', $launcherApkSetting), '/');
    $localApk = __DIR__ . '/' . $relativeApk;
    if (is_file($localApk)) {
        $bytes = (int) filesize($localApk);
        if ($bytes >= 1073741824) {
            $launcherSize = number_format($bytes / 1073741824, 1, ',', ' ') . ' ГБ';
        } elseif ($bytes >= 1048576) {
            $launcherSize = number_format($bytes / 1048576, 1, ',', ' ') . ' МБ';
        } elseif ($bytes >= 1024) {
            $launcherSize = number_format($bytes / 1024, 0, ',', ' ') . ' КБ';
        }
    }
}

$serverStatuses = array();
foreach ($servers as $serverItem) {
    try {
        $serverStatuses[(int) $serverItem['id']] = server_status($serverItem, false);
    } catch (Exception $e) {
        $serverStatuses[(int) $serverItem['id']] = array(
            'online' => null,
            'max_online' => isset($serverItem['max_players']) ? (int) $serverItem['max_players'] : 1000,
            'reachable' => false,
            'maintenance' => false
        );
    }
}

$featureFallbacks = array(
    1 => 'assets/img/feature-family.webp',
    2 => 'assets/img/feature-business.webp',
    3 => 'assets/img/feature-cars.webp',
    4 => 'assets/img/feature-events.webp'
);
$featureTitles = array(
    1 => 'Вступай в семью',
    2 => 'Развивай бизнес',
    3 => 'Собирай автопарк',
    4 => 'Участвуй в событиях'
);
$featureDescriptions = array(
    1 => 'Находи единомышленников, создавай союзы и достигай целей вместе.',
    2 => 'Открывай своё дело, нанимай сотрудников и увеличивай доход.',
    3 => 'Покупай, тюнингуй и коллекционируй лучшие автомобили города.',
    4 => 'Регулярные ивенты, гонки и турниры с ценными наградами.'
);

$heroDesktopSetting = trim((string) setting('hero_background', ''));
$heroMobileSetting = trim((string) setting('hero_background_mobile', ''));
$heroDesktop = $heroDesktopSetting !== '' ? $heroDesktopSetting : 'assets/img/long-mobile-hero.webp';
$heroMobile = $heroMobileSetting !== '' ? $heroMobileSetting : 'assets/img/long-mobile-hero-mobile.webp';
$preloadImage = $heroDesktop;
$metaImage = $heroDesktop;

require __DIR__ . '/includes/header.php';
?>
<section class="lm-hero" style="--lm-hero-desktop:url('<?= e(asset_url($heroDesktop)) ?>');--lm-hero-mobile:url('<?= e(asset_url($heroMobile)) ?>')">
    <div class="shell lm-hero-inner">
        <div class="lm-hero-copy">
            <h1><span>Твой город.</span><strong>Твоя история.</strong></h1>
            <p><?= e(setting('hero_subtitle', 'LONG MOBILE — мобильная ролевая игра с живым миром. Работай, развивай бизнес, покупай автомобили и участвуй в событиях. Твоя история начинается здесь.')) ?></p>
            <div class="lm-hero-actions">
                <a class="button primary lm-main-button" href="<?= e(app_url('download.php')) ?>"><?= e(setting('hero_button_text', 'Начать играть')) ?></a>
                <a class="button ghost lm-more-button" href="#news">Узнать подробнее</a>
            </div>
        </div>
    </div>
</section>


<section class="lm-section lm-features" id="about">
    <div class="shell">
        <div class="lm-section-head" data-section="01 / ВОЗМОЖНОСТИ"><h2>Что тебя ждёт в <strong>Long Mobile?</strong></h2></div>
        <div class="lm-feature-carousel" data-feature-carousel>
            <div class="lm-feature-grid" tabindex="0" aria-label="Возможности Long Mobile — листайте карточки вбок">
            <?php for ($i = 1; $i <= 4; $i++):
                $featureImageSetting = trim((string) setting('feature_' . $i . '_image', ''));
                $featureImage = $featureImageSetting !== '' ? $featureImageSetting : $featureFallbacks[$i];
            ?>
            <article class="lm-feature-card">
                <img src="<?= e(asset_url($featureImage)) ?>" alt="<?= e(setting('feature_' . $i . '_title', $featureTitles[$i])) ?>" loading="lazy" width="560" height="700">
                <div>
                    <h3><?= e(setting('feature_' . $i . '_title', $featureTitles[$i])) ?></h3>
                    <p><?= e($featureDescriptions[$i]) ?></p>
                </div>
            </article>
            <?php endfor; ?>
            </div>
            <div class="lm-feature-progress" aria-hidden="true"><span data-feature-progress></span></div>
        </div>
    </div>
</section>


<section class="lm-section lm-servers" id="servers">
    <div class="shell">
        <div class="lm-section-head lm-section-head-row" data-section="02 / СЕРВЕРЫ">
            <h2>Выбери свой <strong>сервер</strong></h2>
            <?php if (count($servers) > 5): ?><a href="<?= e(app_url('servers.php')) ?>">Показать серверы</a><?php endif; ?>
        </div>
        <div class="lm-server-grid">
            <?php foreach (array_slice($servers, 0, 5) as $index => $server):
                $status = isset($serverStatuses[(int) $server['id']]) ? $serverStatuses[(int) $server['id']] : array();
                $online = isset($status['online']) && $status['online'] !== null ? (int) $status['online'] : null;
                $maxOnline = max(1, (int) (isset($status['max_online']) ? $status['max_online'] : $server['max_players']));
                $isOnline = !empty($status['reachable']) && empty($status['maintenance']);
            ?>
            <a class="lm-server-card<?= $selectedServer && (int) $selectedServer['id'] === (int) $server['id'] ? ' is-selected' : '' ?>" href="<?= e(app_url('login.php?server=' . (int) $server['id'])) ?>">
                <span class="lm-server-number"><?= str_pad((string) ($index + 1), 2, '0', STR_PAD_LEFT) ?></span>
                <h3><?= e($server['name']) ?></h3>
                <div class="lm-server-online">
                    <b<?= $online !== null ? ' data-lm-counter="' . (int) $online . '"' : '' ?>><?= $online === null ? '—' : format_number($online) ?></b><span>/ <?= format_number($maxOnline) ?></span>
                </div>
                <small class="<?= $isOnline ? 'online' : '' ?>"><i></i><?= !empty($status['maintenance']) ? 'техработы' : ($isOnline ? 'online' : 'offline') ?></small>
            </a>
            <?php endforeach; ?>
            <?php if (!$servers): ?><div class="empty-state">Серверы пока не добавлены.</div><?php endif; ?>
        </div>
        <?php if (count($servers) > 5): ?><div class="lm-center-link"><a class="button ghost" href="<?= e(app_url('servers.php')) ?>">Показать серверы</a></div><?php endif; ?>
    </div>
</section>


<section class="lm-section lm-news" id="news">
    <div class="shell">
        <div class="lm-section-head" data-section="03 / НОВОСТИ">
            <h2>Наши <strong>новости</strong></h2>
        </div>
        <div class="lm-news-layout lm-news-count-<?= count($news) ?>">
            <?php foreach ($news as $index => $item):
                $newsImage = trim((string) $item['image']) !== '' ? $item['image'] : 'assets/img/news-default.webp';
                $newsDate = date('d.m.Y', strtotime($item['published_at'] ?: $item['created_at']));
            ?>
            <a class="lm-news-card<?= $index === 0 ? ' lm-news-main' : '' ?>" href="<?= e(app_url('news_view.php?id=' . (int) $item['id'])) ?>">
                <div class="lm-news-image"><img src="<?= e(asset_url($newsImage)) ?>" alt="<?= e($item['title']) ?>" loading="lazy" width="640" height="360"><span><?= $index === 1 ? 'Обновление' : 'Событие' ?></span></div>
                <div class="lm-news-copy">
                    <h3><?= e($item['title']) ?></h3>
                    <p><?= e(short_text($item['excerpt'], $index === 0 ? 132 : 86)) ?></p>
                    <time><?= e($newsDate) ?></time>
                </div>
            </a>
            <?php endforeach; ?>
            <?php if (!$news): ?><div class="empty-state">Новости пока не опубликованы.</div><?php endif; ?>
        </div>
    </div>
</section>


<section class="lm-download" id="download">
    <div class="shell">
        <div class="lm-download-card">
            <div class="lm-download-copy">
                <span class="lm-download-eyebrow">Официальный клиент</span>
                <h2>Скачай APK Long Mobile</h2>
                <p>Установи клиент на Android, выбери сервер и начни игру. Обновления загружаются автоматически через лаунчер.</p>

                <div class="lm-download-meta" aria-label="Информация о приложении">
                    <div><small>Платформа</small><b><?= e($launcherAndroid !== '' ? $launcherAndroid : 'Android') ?></b></div>
                    <?php if ($launcherVersion !== ''): ?><div><small>Версия</small><b><?= e($launcherVersion) ?></b></div><?php endif; ?>
                    <?php if ($launcherSize !== ''): ?><div><small>Размер</small><b><?= e($launcherSize) ?></b></div><?php endif; ?>
                    <div><small>Обновления</small><b>Автоматически</b></div>
                </div>

                <div class="lm-download-actions">
                    <a class="button primary lm-download-button" href="<?= e(app_url('download.php')) ?>">Перейти к установке</a>
                </div>

                <div class="lm-install-guide" aria-label="Инструкция по установке APK">
                    <div class="lm-install-guide-head">
                        <span>Как установить APK</span>
                        <small>Займёт около минуты</small>
                    </div>
                    <ol>
                        <li><b>Скачай APK</b><span>Нажми кнопку выше и дождись полной загрузки файла.</span></li>
                        <li><b>Разреши установку</b><span>Android может попросить разрешить установку из браузера.</span></li>
                        <li><b>Запусти LONG MOBILE</b><span>Открой лаунчер — игровые файлы и обновления загрузятся автоматически.</span></li>
                    </ol>
                </div>
            </div>

            <div class="lm-download-visual" aria-hidden="true">
                <div class="lm-download-phone-wrap">
                    <div class="lm-landscape-phone">
                        <span class="lm-phone-camera"></span>
                        <div class="lm-landscape-screen">
                            <div class="lm-phone-screen-copy">
                                <strong>LONG <em>MOBILE</em></strong>
                                <span>Открытый мир<br>в твоём телефоне</span>
                            </div>
                            <span class="lm-phone-screen-button">Начать играть</span>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>
</section>
<?php require __DIR__ . '/includes/footer.php'; ?>
