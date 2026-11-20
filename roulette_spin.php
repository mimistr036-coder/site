<?php
require_once __DIR__ . '/includes/bootstrap.php';
header('Content-Type: application/json; charset=utf-8');
try {
    if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
        throw new Exception('Недопустимый метод запроса.');
    }
    verify_csrf();
    $context = current_account_context();
    if (!$context) {
        http_response_code(401);
        throw new Exception('Сессия истекла. Войдите в игровой аккаунт снова.');
    }
    $result = roulette_spin($context);
    echo json_encode(array(
        'ok' => true,
        'balance' => (int) $result['balance'],
        'prize' => array(
            'id' => (int) $result['prize']['id'],
            'name' => (string) $result['prize']['name'],
            'description' => (string) $result['prize']['description'],
            'image' => asset_url($result['prize']['image']),
            'reward' => reward_summary($result['reward'])
        )
    ), JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
} catch (Exception $e) {
    if (http_response_code() < 400) {
        http_response_code(400);
    }
    echo json_encode(array('ok' => false, 'message' => $e->getMessage()), JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
}
