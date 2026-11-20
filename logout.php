<?php
require_once __DIR__ . '/includes/bootstrap.php';
logout_account();
logout_panel_admin();
flash_set('success', 'Вы вышли из аккаунта.');
redirect_to('index.php');
