# Dead Message

Многостраничный мессенджер в стиле matte glass. Статические HTML/CSS/JS-страницы публикуются через GitHub Pages, аккаунты и пользовательские данные хранятся в Supabase.

## Страницы

- `index.html` — главная и описание сервиса.
- `messages.html` — личные диалоги и realtime-переписка.
- `people.html` — поиск пользователей и открытие чата.
- `profile.html` — профиль пользователя.
- `about.html` — сведения о данных и приватности.

## Публикация на GitHub Pages

В репозитории уже добавлен workflow `.github/workflows/pages.yml`. Он публикует статические страницы при обновлении ветки `main` (или вручную через **Actions → Publish Dead Message to GitHub Pages → Run workflow**).

1. В GitHub открой **Settings → Pages** и выбери источник **GitHub Actions**.
2. После добавления изменений в `main` открой **Actions** и дождись успешного workflow.
3. Для репозитория `mimistr036-coder/site` адрес Pages будет `https://mimistr036-coder.github.io/site/`.
4. В Supabase открой **Authentication → URL Configuration**: укажи адрес Pages как **Site URL** и добавь его в разрешённые redirect URLs. При собственном домене укажи его вместо адреса GitHub Pages.

Workflow публикует только `*.html`, `*.css` и `*.js`; `database.sql` и прочая документация не выкладываются в публичный каталог сайта.

## Локальный запуск

```sh
python3 -m http.server 8000 --bind 0.0.0.0
```

Открой `http://localhost:8000`. Сборка и PHP/Node-сервер не нужны; браузеру требуется доступ к Supabase и jsDelivr.

## Supabase и приватность

`supabase-client.js` содержит адрес проекта и публичный anon key. Такой ключ предназначен для браузера и ограничивается RLS; **не заменяй его secret/service-role ключом**. Профили, диалоги, участники и сообщения хранятся в Supabase Postgres. Файлы пользователей не загружаются. Сквозного шифрования, вложений и звонков пока нет.

Схема `database.sql` содержит таблицы, индексы, триггеры, RLS и RPC-функции; она уже применена к подключённому Supabase-проекту. Регистрация сейчас работает без подтверждения email, так как SMTP не настроен. Перед публичным запуском рекомендуется настроить SMTP и включить подтверждение почты в Supabase Auth.
