# FPI Bank

## Зависимости

- Ruby 4.0.1
- PostgreSQL
- Bundler

Основные gem'ы:

- Rails 8
- PostgreSQL adapter `pg`
- Slim
- RSpec
- RuboCop
- Kaminari
- Bullet для проверки N+1 в development

## Переменные окружения

В репозитории хранятся только шаблоны переменных окружения. Локальные секреты и настройки держите в `.env`, `.env.development` или `.env.production`.

```bash
cp .env.example .env
cp .env.development.example .env.development
cp .env.production.example .env.production
```

После копирования заполните локальные env-файлы своими значениями. Docker Compose можно запускать с нужным env-файлом через `--env-file`.

Основные переменные:

| Переменная | Для чего нужна |
| --- | --- |
| `APP_HOST` | Хост приложения для URL в production, например `localhost` или домен. |
| `MAIL_FROM` | Email отправителя писем. Для Postmark должен быть подтвержденным Sender Signature. |
| `MAIL_FROM_NAME` | Имя отправителя писем. |
| `SMTP_ADDRESS` | Адрес SMTP-сервера. |
| `SMTP_PORT` | Порт SMTP-сервера, обычно `587`. |
| `SMTP_DOMAIN` | SMTP HELO/EHLO domain. |
| `SMTP_USERNAME` | SMTP username. |
| `SMTP_PASSWORD` | SMTP password/token. |
| `DATABASE_HOST` | Хост PostgreSQL. Для Docker Compose обычно `db`. |
| `DATABASE_PORT` | Порт PostgreSQL. |
| `DATABASE_USERNAME` | Пользователь PostgreSQL. |
| `DATABASE_PASSWORD` | Пароль PostgreSQL. |
| `DATABASE_NAME` | Основная production-база. |
| `CACHE_DATABASE_NAME` | База Solid Cache. |
| `CABLE_DATABASE_NAME` | База Solid Cable. |
| `RAILS_MASTER_KEY` | Ключ для Rails credentials, если они используются в окружении. |
| `SECRET_KEY_BASE` | Rails secret key base для production. |

В development по умолчанию используются базы:

```text
bank_app_development
bank_app_development_cable
bank_app_test
```

## Установка и запуск

```bash
bundle install
bundle exec rails db:create
bundle exec rails db:migrate
bundle exec rails db:seed
bundle exec rails server
```

Приложение будет доступно по адресу:

```text
http://localhost:3000
```

## Docker

Для Docker используются отдельные compose-файлы:

- `docker-compose.yml` — общая база: PostgreSQL и volumes.
- `docker-compose.dev.yml` — development: bind mount кода, Rails в `development`, dev `setup/web/worker`.
- `docker-compose.prod.yml` — production-like запуск: build production image, `migrate/web/worker`.

В development Active Storage монтируется в `./storage`, поэтому файлы, созданные worker-контейнером, доступны web-контейнеру и видны локально в проекте. В production-like запуске используется Docker volume `rails_storage`.

Development:

```bash
cp .env.development.example .env.development
docker compose --env-file .env.development -f docker-compose.yml -f docker-compose.dev.yml up --build
```

Production-like:

```bash
cp .env.production.example .env.production
docker compose --env-file .env.production -f docker-compose.yml -f docker-compose.prod.yml up -d --build
```

Остановить выбранный набор сервисов:

```bash
docker compose --env-file .env.development -f docker-compose.yml -f docker-compose.dev.yml down
docker compose --env-file .env.production -f docker-compose.yml -f docker-compose.prod.yml down
```

## Тесты и проверки

RSpec:

```bash
bundle exec rspec
```

Один файл:

```bash
bundle exec rspec spec/requests/users_spec.rb
```

RuboCop:

```bash
bundle exec rubocop
```

## CI

CI описан в `.gitlab-ci.yml` и запускается в GitLab Runner с доступом к Docker.

Pipeline состоит из стадий:

- `build` — собирает production Docker-образ и публикует его с тегом `$CI_COMMIT_SHA`.
- `lint` — запускает RuboCop внутри собранного образа.
- `test` — поднимает PostgreSQL `16-alpine`, готовит test-базу и запускает RSpec.
- `publish` — на default branch дополнительно публикует образ с тегом `latest`.

Для pipeline нужны переменные GitLab CI/CD:

| Переменная | Для чего нужна |
| --- | --- |
| `DOCKERHUB_USERNAME` | Имя пользователя DockerHub. |
| `DOCKERHUB_TOKEN` | Токен DockerHub для `docker login` и `docker push`. |

Основные команды, которые выполняет pipeline:

```bash
docker build -t "$IMAGE_TAG" .
bundle exec rubocop
./bin/rails db:test:prepare
bundle exec rspec
```

[Ссылка на видео с демонстрацией](https://youtu.be/sy8O-QozYIo)