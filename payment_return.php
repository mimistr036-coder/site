<?php
require_once __DIR__ . '/includes/bootstrap.php';
$pageTitle = 'Статус оплаты';
$order = order_by_token(isset($_GET['order']) ? (string) $_GET['order'] : '');
require __DIR__ . '/includes/header.php';
?>
<section class="section payment-result-section"><div class="shell"><div class="payment-result-card">
<?php if(!$order): ?><div class="status-symbol error">×</div><h1>Заказ не найден</h1><p>Проверьте ссылку или откройте историю оплат в кабинете.</p>
<?php elseif($order['status']==='succeeded'): ?><div class="status-symbol success">✓</div><h1>Оплата прошла успешно</h1><?php if($order['order_type']==='roulette'): ?><p>Одна прокрутка уже добавлена на аккаунт <b><?= e($order['nickname']) ?></b>.</p><a class="button primary" href="<?= e(app_url('cabinet.php?tab=roulette')) ?>">Открыть рулетку</a><?php else: ?><p>Награда начислена на аккаунт <b><?= e($order['nickname']) ?></b>.</p><div class="notice warning"><?= e(setting('reward_relog_notice','Полностью перезайдите в игровой аккаунт, чтобы получить обновлённые данные.')) ?></div><a class="button primary" href="<?= e(app_url('cabinet.php?tab=donate')) ?>">Открыть кабинет</a><?php endif; ?>
<?php elseif($order['status']==='credit_error'): ?><div class="status-symbol error">!</div><h1>Оплата получена, начисление требует проверки</h1><p>Не оплачивайте заказ повторно. Администрация увидит ошибку в журнале платежей.</p><a class="button primary" href="<?= e(app_url('cabinet.php?tab=history')) ?>">История оплат</a>
<?php elseif($order['status']==='crediting'): ?><div class="status-symbol pending">…</div><h1>Оплата получена, награда обрабатывается</h1><p>Не оплачивайте заказ повторно. Обычно начисление занимает несколько секунд; при задержке администрация сможет повторить обработку.</p><div class="payment-result-actions"><a class="button primary" href="<?= e(app_url('payment_return.php?order='.rawurlencode($order['order_token']))) ?>">Обновить статус</a><a class="button ghost" href="<?= e(app_url('cabinet.php?tab=history')) ?>">История оплат</a></div>
<?php else: ?><div class="status-symbol pending">…</div><h1>Ожидаем оплату в Telegram</h1><p>Статус заказа: <b><?= e($order['status']) ?></b>. После успешной оплаты бот автоматически отправит подтверждение сайту.</p><div class="payment-result-actions"><?php if(telegram_payments_enabled()): ?><a class="button primary" href="<?= e(telegram_payment_bot_url($order['order_token'])) ?>">Открыть Telegram-бота</a><?php endif; ?><a class="button ghost" href="<?= e(app_url('payment_return.php?order='.rawurlencode($order['order_token']))) ?>">Обновить статус</a></div><?php endif; ?>
</div></div></section>
<?php require __DIR__ . '/includes/footer.php'; ?>
