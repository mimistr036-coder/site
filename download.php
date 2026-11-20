<?php
require_once __DIR__ . '/includes/bootstrap.php';

$pageTitle = 'Скачать LONG MOBILE';
$metaDescription = 'Скачай официальный APK LONG MOBILE для Android и начни играть. Один APK, простая установка и автоматические обновления через клиент.';
$preloadImage = 'assets/img/game/hero-world.webp';
$metaImage = 'assets/img/game/hero-world.webp';

$launcherApkSetting = trim((string) setting('launcher_apk', ''));
$launcherUrlSetting = trim((string) setting('launcher_url', ''));
$launcher = $launcherApkSetting !== '' ? asset_url($launcherApkSetting) : ($launcherUrlSetting !== '' ? $launcherUrlSetting : '#');
$launcherAvailable = $launcher !== '#';
$launcherVersion = trim((string) setting('launcher_version', ''));
$launcherAndroid = trim((string) setting('launcher_android', 'Android 8.0+'));
$launcherButtonText = trim((string) setting('launcher_button_text', 'Скачать APK'));
if ($launcherButtonText === '') { $launcherButtonText = 'Скачать APK'; }

$structuredData = array(
    '@context' => 'https://schema.org',
    '@type' => 'SoftwareApplication',
    'name' => 'LONG MOBILE',
    'applicationCategory' => 'GameApplication',
    'operatingSystem' => $launcherAndroid !== '' ? $launcherAndroid : 'Android',
    'url' => public_url('download.php'),
    'description' => $metaDescription,
    'offers' => array('@type' => 'Offer', 'price' => '0', 'priceCurrency' => 'RUB')
);
if ($launcherVersion !== '') { $structuredData['softwareVersion'] = $launcherVersion; }
if ($launcherAvailable) {
    $structuredData['downloadUrl'] = is_external_asset($launcher)
        ? $launcher
        : public_url(ltrim($launcherApkSetting, '/'));
}

require __DIR__ . '/includes/header.php';
?>
<main class="lm-download-v99">
    <section class="lm-download-v99-hero" aria-labelledby="download-title">
        <div class="lm-download-v99-world" aria-hidden="true"></div>
        <div class="lm-download-v99-shade" aria-hidden="true"></div>
        <div class="lm-download-v99-lines" aria-hidden="true"></div>

        <div class="shell lm-download-v99-hero-shell">
            <div class="lm-download-v99-copy" data-reveal>
                <div class="lm-download-v99-kicker"><span></span>Официальный клиент · Android APK</div>
                <h1 id="download-title">Скачать <strong>LONG MOBILE</strong></h1>
                <p class="lm-download-v99-lead">Погрузись в живой мир криминальной России прямо на телефоне. Развивай персонажа, собирай автопарк, создавай бизнес, знакомься с игроками и участвуй в событиях вместе с тысячами других игроков.</p>
                <p class="lm-download-v99-accent">Один официальный APK — скачал, установил и вошёл в игру.</p>

                <?php if ($launcherAvailable): ?>
                <a class="lm-download-v99-button" href="<?= e($launcher) ?>"<?= $launcherApkSetting !== '' ? ' download' : '' ?>>
                    <i class="fa-solid fa-download" aria-hidden="true"></i>
                    <span><?= e($launcherButtonText) ?></span>
                    <i class="fa-solid fa-arrow-right" aria-hidden="true"></i>
                </a>
                <?php else: ?>
                <div class="lm-download-v99-button is-disabled" aria-disabled="true">
                    <i class="fa-solid fa-lock" aria-hidden="true"></i>
                    <span>APK ещё не опубликован</span>
                </div>
                <?php endif; ?>

                <a class="lm-download-v99-scroll" href="#install">
                    <span>Как установить</span>
                    <i class="fa-solid fa-arrow-down" aria-hidden="true"></i>
                </a>
            </div>

            </div>
        </div>
    </section>

    <section class="lm-download-v99-install" id="install" aria-labelledby="install-title">
        <div class="shell">
            <div class="lm-download-v99-install-head" data-reveal>
                <span>Установка</span>
                <h2 id="install-title">Три шага — и ты в игре</h2>
                <p>Установка занимает пару минут. После первого запуска клиент сам проверит игровые файлы и доступные обновления.</p>
            </div>

            <div class="lm-download-v99-steps" data-reveal>
                <article>
                    <div class="lm-download-v99-step-icon"><b>01</b><i class="fa-solid fa-download" aria-hidden="true"></i></div>
                    <div><h3>Скачай APK</h3><p>Нажми кнопку выше и дождись полной загрузки установочного файла.</p></div>
                </article>
                <article>
                    <div class="lm-download-v99-step-icon"><b>02</b><i class="fa-solid fa-shield-halved" aria-hidden="true"></i></div>
                    <div><h3>Разреши установку</h3><p>Если Android попросит разрешение на установку из браузера — подтверди его в настройках.</p></div>
                </article>
                <article>
                    <div class="lm-download-v99-step-icon"><b>03</b><i class="fa-solid fa-gamepad" aria-hidden="true"></i></div>
                    <div><h3>Запусти LONG MOBILE</h3><p>Открой клиент, дождись проверки файлов и выбери сервер для начала игры.</p></div>
                </article>
            </div>

            <div class="lm-download-v99-note" data-reveal>
                <i class="fa-solid fa-circle-info" aria-hidden="true"></i>
                <p><b>Android блокирует установку?</b> В системном окне открой настройки и разреши установку неизвестных приложений для браузера, из которого скачан APK.</p>
            </div>
        </div>
    </section>
</main>
<?php require __DIR__ . '/includes/footer.php'; ?>
