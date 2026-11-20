<?php
require_once __DIR__ . '/includes/bootstrap.php';
$pageTitle = 'Магазин';
$metaDescription = 'Магазин LONG MOBILE: быстрое пополнение донат-баланса и игровые товары.';
$context = current_account_context();
$server = $context ? $context['server'] : current_server();
$products = $server ? active_products((int) $server['id']) : array();
$error = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    try {
        verify_csrf();
        $context = require_login();
        if (isset($_POST['topup'])) {
            $order = create_donate_order($context, (int) $_POST['amount_stars']);
            header('Location: ' . $order['confirmation_url']);
            exit;
        }
        $product = product_by_id((int) $_POST['product_id']);
        if (!$product || (int) $product['is_enabled'] !== 1) {
            throw new Exception('Товар не найден или временно скрыт.');
        }
        $result = purchase_product_auto($context, $product);
        if ($result['mode'] === 'stars') {
            header('Location: ' . $result['confirmation_url']);
            exit;
        }
        flash_set('success', 'Покупка завершена. Награда начислена, остаток: ' . format_number($result['balance']) . ' DR.');
        redirect_to('donate.php#catalog');
    } catch (Exception $e) {
        $error = $e->getMessage();
    }
}

$rate = max(0.01, (float) setting('telegram_stars_rate', '2'));
$minStars = max(1, (int) setting('telegram_min_stars', '1'));
$maxStars = max($minStars, (int) setting('telegram_max_stars', '100000'));
$defaultStars = min($maxStars, max($minStars, 100));
$pageEnabled = setting('donate_page_enabled', '1') === '1';
$topupEnabled = $pageEnabled && setting('donate_topup_enabled', '1') === '1';
$productsEnabled = $pageEnabled && setting('donate_products_enabled', '1') === '1';
$accountOnline = $context ? ((int) account_value($context['server'], $context['account'], 'account_online', 0) === 1) : false;
$donateBalance = $context ? (int) account_value($context['server'], $context['account'], 'account_donate', 0) : 0;
$accountName = $context ? (string) account_value($context['server'], $context['account'], 'account_name', 'Игрок') : '';
$flash = flash_get();

$groupedProducts = array();
foreach (product_category_labels() as $key => $label) { $groupedProducts[$key] = array(); }
foreach ($products as $product) {
    $category = isset($product['category']) && isset($groupedProducts[$product['category']]) ? $product['category'] : 'services';
    $groupedProducts[$category][] = $product;
}

$quickStars = array();
foreach (array(50, 100, 250, 500) as $preset) {
    if ($preset >= $minStars && $preset <= $maxStars) { $quickStars[] = $preset; }
}
if (!$quickStars) { $quickStars[] = $defaultStars; }

require __DIR__ . '/includes/header.php';
?>
<main class="lm-shop-lite">
    <section class="lm-shop-lite-head">
        <div class="shell">
            <div class="lm-shop-lite-title" data-reveal>
                <span>МАГАЗИН</span>
                <h1>Пополнить баланс</h1>
                <p>Введи сумму, проверь сколько получишь DR и переходи к оплате. Без лишних шагов.</p>
            </div>

            <?php if ($context): ?>
            <div class="lm-shop-lite-account" data-reveal>
                <div><small>Аккаунт</small><b><?= e($accountName) ?></b></div>
                <div><small>Сервер</small><b><?= $server ? e($server['name']) : '—' ?></b></div>
                <div><small>Баланс</small><b class="accent"><?= format_number($donateBalance) ?> DR</b></div>
            </div>
            <?php endif; ?>
        </div>
    </section>

    <section class="lm-shop-lite-body">
        <div class="shell">
            <?php if ($flash): ?><div class="notice <?= e($flash['type']) ?> lm-shop-lite-notice"><?= e($flash['message']) ?></div><?php endif; ?>
            <?php if ($error): ?><div class="notice error lm-shop-lite-notice"><?= e($error) ?></div><?php endif; ?>

            <?php if (!$pageEnabled): ?>
                <div class="lm-shop-lite-empty" data-reveal>
                    <i class="fa-solid fa-store-slash"></i>
                    <h2>Магазин временно недоступен</h2>
                    <p><?= e(setting('donate_unavailable_message', 'Попробуйте немного позже.')) ?></p>
                </div>
            <?php else: ?>

            <section id="topup" class="lm-shop-lite-topup" data-reveal>
                <div class="lm-shop-lite-topup-main">
                    <div class="lm-shop-lite-topup-heading">
                        <div>
                            <small>ПОПОЛНЕНИЕ</small>
                            <h2>Сколько Stars?</h2>
                        </div>
                        <span>1 ⭐ = <?= e(rtrim(rtrim(number_format($rate, 2, '.', ''), '0'), '.')) ?> DR</span>
                    </div>

                    <?php if ($topupEnabled): ?>
                    <form method="post" class="lm-shop-lite-form">
                        <?= csrf_field() ?>
                        <input type="hidden" name="topup" value="1">

                        <label class="lm-shop-lite-amount">
                            <input type="number" name="amount_stars" min="<?= $minStars ?>" max="<?= $maxStars ?>" value="<?= $defaultStars ?>" required data-donate-amount aria-label="Количество Telegram Stars">
                            <span>⭐</span>
                        </label>

                        <div class="lm-shop-lite-presets">
                            <?php foreach ($quickStars as $preset): ?>
                                <button type="button" data-stars="<?= (int) $preset ?>"><?= (int) $preset ?></button>
                            <?php endforeach; ?>
                        </div>

                        <div class="lm-shop-lite-result">
                            <span>Получишь</span>
                            <strong><span data-donate-result><?= max(1, (int) floor($defaultStars * $rate)) ?></span> DR</strong>
                        </div>

                        <?php if (!$context): ?>
                            <a class="button primary wide lm-shop-lite-pay" href="<?= e(app_url('login.php')) ?>">Войти и пополнить</a>
                        <?php else: ?>
                            <button class="button primary wide lm-shop-lite-pay" type="submit" <?= !telegram_payments_enabled() ? 'disabled' : '' ?>>Перейти к оплате <i class="fa-brands fa-telegram"></i></button>
                        <?php endif; ?>

                        <?php if (!telegram_payments_enabled()): ?><p class="lm-shop-lite-muted">Оплата пока не настроена администрацией.</p><?php endif; ?>
                        <?php if ($context && $accountOnline): ?><p class="lm-shop-lite-warning"><i class="fa-solid fa-circle-exclamation"></i> Перед покупкой выйди из игры.</p><?php endif; ?>
                    </form>
                    <?php else: ?>
                    <div class="lm-shop-lite-off"><i class="fa-solid fa-clock"></i><p><?= e(setting('donate_unavailable_message', 'Пополнение временно недоступно.')) ?></p></div>
                    <?php endif; ?>
                </div>

                <aside class="lm-shop-lite-side">
                    <h3>Как это работает</h3>
                    <ol>
                        <li><b>1</b><span>Укажи количество Stars</span></li>
                        <li><b>2</b><span>Оплати в Telegram</span></li>
                        <li><b>3</b><span>DR автоматически придут на аккаунт</span></li>
                    </ol>
                    <p><?= e(setting('reward_relog_notice', 'После начисления полностью перезайди в игровой аккаунт.')) ?></p>
                </aside>
            </section>

            <?php if ($productsEnabled): ?>
            <section id="catalog" class="lm-shop-lite-catalog">
                <div class="lm-shop-lite-catalog-head" data-reveal>
                    <div><small>КАТАЛОГ</small><h2>Товары</h2></div>
                    <?php if ($context): ?><span><?= format_number($donateBalance) ?> DR на балансе</span><?php endif; ?>
                </div>

                <?php $hasProducts = false; foreach (product_category_labels() as $key => $label): if (!$groupedProducts[$key]) continue; $hasProducts = true; ?>
                <div class="lm-shop-lite-category">
                    <h3><?= e($label) ?></h3>
                    <div class="lm-shop-lite-grid">
                        <?php foreach ($groupedProducts[$key] as $product):
                            $rewards = json_decode_array($product['rewards_json']);
                            $price = product_price_donate($product);
                            $stars = product_price_stars($product);
                            $canDonate = $context && $donateBalance >= $price;
                        ?>
                        <article class="lm-shop-lite-product" data-reveal>
                            <div class="lm-shop-lite-product-image">
                                <img src="<?= e(asset_url(product_display_image($product, $server))) ?>" alt="<?= e($product['name']) ?>" loading="lazy" draggable="false">
                            </div>
                            <div class="lm-shop-lite-product-content">
                                <h4><?= e($product['name']) ?></h4>
                                <?php if (!empty($product['description'])): ?><p><?= e($product['description']) ?></p><?php endif; ?>
                                <small><?= e(reward_summary($rewards)) ?></small>
                                <div class="lm-shop-lite-product-bottom">
                                    <div><b><?= format_number($price) ?> DR</b><span>или <?= format_stars($stars) ?></span></div>
                                    <form method="post"><?= csrf_field() ?><input type="hidden" name="product_id" value="<?= (int) $product['id'] ?>"><button class="button compact <?= $canDonate ? 'primary' : 'ghost' ?>" type="submit" <?= !$context || (!$canDonate && !telegram_payments_enabled()) ? 'disabled' : '' ?>><?= $canDonate ? 'Купить' : 'За Stars' ?></button></form>
                                </div>
                            </div>
                        </article>
                        <?php endforeach; ?>
                    </div>
                </div>
                <?php endforeach; if (!$hasProducts): ?><div class="empty-state">Доступных товаров пока нет.</div><?php endif; ?>
            </section>
            <?php endif; ?>

            <?php endif; ?>
        </div>
    </section>
</main>
<script>
window.UNITY_STARS_RATE = <?= json_encode($rate) ?>;
(function(){
  var amount = document.querySelector('[data-donate-amount]');
  var presets = document.querySelectorAll('[data-stars]');
  if (!amount || !presets.length) return;
  presets.forEach(function(button){
    button.addEventListener('click', function(){
      amount.value = button.getAttribute('data-stars');
      amount.dispatchEvent(new Event('input', {bubbles:true}));
      presets.forEach(function(item){ item.classList.toggle('active', item === button); });
    });
  });
})();
</script>
<?php require __DIR__ . '/includes/footer.php'; ?>
