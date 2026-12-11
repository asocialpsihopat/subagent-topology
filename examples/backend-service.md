# Кейс: backend-сервис

**Пример, не шаблон.** Проект `taskflow-api` вымышлен. Он показывает, как скилл
выводит роли для сервиса с backend, frontend, базой данных, миграциями,
тестами и контейнерами.

---

## 1. Контекст проекта

- API для управления задачами и проектами.
- Фоновые задачи и периодические job'ы.
- Web-интерфейс в отдельном каталоге.
- Реляционная база данных, кэш и очередь задач.
- Миграции схемы данных.
- Контейнеры для dev и prod.
- Автотесты, линтер, typecheck.

---

## 2. Обнаруженный стек (пример)

| Категория | Факт | Вывод |
|---|---|---|
| Язык | `requires-python >= 3.12` | Python 3.12 |
| Web | FastAPI + Uvicorn | HTTP API |
| ORM/БД | SQLAlchemy async, asyncpg, Alembic | PostgreSQL + миграции |
| Кэш/очереди | Redis, Celery | фоновые задачи |
| Тесты | pytest, pytest-asyncio, coverage | автотесты |
| Качество | ruff, mypy | lint + typecheck |
| Контейнеры | Dockerfile, docker-compose | контейнерный запуск |
| Frontend | отдельный каталог | отдельный контекст |
| Документация | docs/, ADR | обязательное чтение |

---

## 3. Команды (пример)

```yaml
commands:
  install:   { cmd: "make install", source: "Makefile", safety: "mutating", human_gate: false }
  test:      { cmd: "make test", source: "Makefile", safety: "read-only", human_gate: false }
  lint:      { cmd: "make lint", source: "Makefile", safety: "read-only", human_gate: false }
  typecheck: { cmd: "make typecheck", source: "Makefile", safety: "read-only", human_gate: false }
  migrate:   { cmd: "make migrate", source: "Makefile", safety: "mutating", human_gate: false }
  dev-up:    { cmd: "make dev-up", source: "Makefile", safety: "mutating", human_gate: false }
  prod-up:   { cmd: "make prod-up", source: "Makefile", safety: "production", human_gate: true }
  run:       { cmd: "make run", source: "Makefile", safety: "mutating", human_gate: false }
```

---

## 4. Риски (пример)

| Риск | Механизм |
|---|---|
| `.env` и секреты | `deny` read/edit |
| Production compose | `deny` + `question` |
| Миграции production | `deny` + human gate |
| Удаление volumes/контейнеров | `deny` или human gate |
| Персональные данные пользователей | не выносить в примеры/логи |
| Изменение схемы БД | только через миграции и ревью |

---

## 5. Типы работ (пример)

- проектирование API и моделей;
- backend-реализация;
- frontend-реализация;
- тесты;
- ревью;
- миграции;
- эксплуатация и диагностика;
- документация.

---

## 6. Выведенные роли (пример)

| Роль | Capability | Почему |
|---|---|---|
| `taskflow-api-orchestrator` | coordinator | Несколько этапов и ролей |
| `taskflow-api-planner` | planner | Декомпозиция API/БД/UI |
| `taskflow-api-backend` | implementer | `app/`, миграции, тесты backend |
| `taskflow-api-frontend` | implementer | отдельный каталог frontend |
| `taskflow-api-verifier` | verifier | pytest, ruff, mypy |
| `taskflow-api-reviewer` | reviewer | Безопасность, миграции, данные |
| `taskflow-api-operator` | operator | Контейнеры и окружения, только с gates |

Backend и frontend можно вести параллельно, если их пути не пересекаются.
Иначе — одна роль implementer или последовательный pipeline.

---

## 7. Write ownership (пример)

```yaml
write_ownership:
  "app/**": "taskflow-api-backend"
  "alembic_migrations/**": "taskflow-api-backend"
  "tests/**": "taskflow-api-backend"
  "frontend/**": "taskflow-api-frontend"
  "docs/**": "taskflow-api-reviewer"
  "Makefile": "taskflow-api-backend"
```

Оркестратор, planner, verifier и reviewer не пишут код.

---

## 8. Human gates (пример)

- `make prod-up` / `make prod-down`;
- миграции production;
- удаление volumes/контейнеров;
- изменение `.env`/секретов;
- любые destructive-операции с БД.

---

## 9. Права (пример)

- Backend: read, edit `app/**`, `tests/**`, `alembic_migrations/**`,
  `make lint`, `make test`, `make typecheck`.
- Frontend: read, edit `frontend/**`, frontend-команды проверки.
- Verifier: read, `make lint`, `make test`, `make typecheck`.
- Reviewer: read, `git diff`, `git status`.
- Operator: чтение состояния и безопасная диагностика; production — `deny`.

---

## 10. Вывод

Один и тот же скилл на инфраструктурном проекте даёт один набор ролей, а на
backend-сервисе — другой. Роли выводятся из работ и рисков, а не из стека.
