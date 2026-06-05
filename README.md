# MyBank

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

Для локального запуска обычно достаточно PostgreSQL с пользователем `postgres`.

Поддерживаемые переменные:

```bash
DATABASE_USERNAME=postgres
DATABASE_PASSWORD=
DATABASE_HOST=localhost
DATABASE_PORT=5432
DATABASE_NAME=bank_app_production
CACHE_DATABASE_NAME=bank_app_production_cache
QUEUE_DATABASE_NAME=bank_app_production_queue
CABLE_DATABASE_NAME=bank_app_production_cable
```

В development используются базы:

```text
bank_app_development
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

В GitLab CI настроены две стадии:

- `lint` запускает RuboCop
- `test` поднимает PostgreSQL и запускает RSpec

Команды из pipeline:

```bash
bundle exec rubocop
bundle exec rails db:test:prepare
bundle exec rspec
```
