# Кейс: serverless-бот

**Пример, не шаблон.** Проект `ticketbot` вымышлен. Он показывает, как скилл
выводит роли для бота на serverless-платформе с базой данных, миграциями и
отдельным dashboard.

---

## 1. Контекст проекта

- Бот поддержки в мессенджере.
- Serverless-рантайм, TypeScript в strict-режиме.
- Управляемая SQL-база данных, SQL-миграции.
- Stateful worker для длительной обработки вложений.
- Отдельный dashboard-worker.
- Unit- и integration-тесты, линтер, форматтер.
- Окружения: dev, staging, production.

---

## 2. Обнаруженный стек (пример)

| Категория | Факт | Вывод |
|---|---|---|
| Runtime | serverless-платформа | нет собственного сервера |
| Язык | TypeScript, `strict: true` | typecheck обязателен |
| Бот | библиотека мессенджера | обработка событий |
| БД | управляемая SQL-база | SQL-миграции |
| Долгие задачи | stateful worker | отдельный контекст |
| Тесты | unit + integration | автотесты |
| Качество | линтер + форматтер + `tsc --noEmit` | lint/format/typecheck |
| Деплой | platform CLI, окружения | production gate |
| Dashboard | отдельный worker + SPA | отдельный контекст |

---

## 3. Команды (пример)

```yaml
commands:
  gen_types:   { cmd: "npm run gen:types", source: "package.json", safety: "mutating", human_gate: false }
  test:        { cmd: "npm test", source: "package.json", safety: "read-only", human_gate: false }
  coverage:    { cmd: "npm run test:coverage", source: "package.json", safety: "read-only", human_gate: false }
  lint:        { cmd: "npm run lint", source: "package.json", safety: "read-only", human_gate: false }
  format:      { cmd: "npm run format", source: "package.json", safety: "read-only", human_gate: false }
  typecheck:   { cmd: "npm run typecheck", source: "package.json", safety: "read-only", human_gate: false }
  migrate_dev: { cmd: "npm run db:migrate:dev", source: "package.json", safety: "mutating", human_gate: false }
  migrate_prod:{ cmd: "npm run db:migrate:production", source: "package.json", safety: "production", human_gate: true }
  deploy_dev:  { cmd: "npm run deploy:dev", source: "package.json", safety: "mutating", human_gate: false }
  deploy_prod: { cmd: "npm run deploy:production", source: "package.json", safety: "production", human_gate: true }
```

---

## 4. Риски (пример)

| Риск | Механизм |
|---|---|
| Файлы локальных секретов | `deny` read/edit |
| Секреты платформы | `deny`, значения не читать |
| Production deploy | `deny` + `question` |
| Миграции production | `deny` + human gate |
| Сгенерированные справочники | проверка перед деплоем, human gate |
| Dashboard production | отдельный human gate |
| Состояние stateful worker | не удалять без подтверждения |

---

## 5. Типы работ (пример)

- проектирование схемы и логики;
- реализация бота;
- реализация dashboard;
- тесты;
- ревью;
- миграции;
- деплой и эксплуатация;
- документация.

---

## 6. Выведенные роли (пример)

| Роль | Capability | Почему |
|---|---|---|
| `ticketbot-orchestrator` | coordinator | Несколько этапов и окружений |
| `ticketbot-planner` | planner | Схема, миграции, API |
| `ticketbot-bot` | implementer | `src/**`, тесты бота |
| `ticketbot-dashboard` | implementer | `dashboard/**` (отдельный контекст) |
| `ticketbot-verifier` | verifier | Тесты, линтер, typecheck |
| `ticketbot-reviewer` | reviewer | Безопасность, миграции, секреты |
| `ticketbot-operator` | operator | Деплой и миграции только через gates |

Бот и dashboard можно вести параллельно, если пути не пересекаются.
Если контекст общий — одна роль implementer.

---

## 7. Write ownership (пример)

```yaml
write_ownership:
  "src/**": "ticketbot-bot"
  "tests/**": "ticketbot-bot"
  "migrations/**": "ticketbot-bot"
  "app.config.ts": "ticketbot-bot"
  "platform.config.jsonc": "ticketbot-bot"
  "dashboard/**": "ticketbot-dashboard"
  "docs/**": "ticketbot-reviewer"
```

---

## 8. Human gates (пример)

- `deploy:production` для бота и dashboard;
- `db:migrate:production`;
- изменение секретов;
- регенерация сгенерированных справочников;
- удаление данных БД или состояния worker'а.

---

## 9. Права (пример)

- Bot: read, edit `src/**`, `tests/**`, `migrations/**`, `app.config.ts`,
  `platform.config.jsonc`, `npm test`, `npm run lint`, `npm run typecheck`.
- Dashboard: read, edit `dashboard/**`, dashboard-команды.
- Verifier: read, `npm test`, `npm run lint`, `npm run typecheck`,
  `npm run format`.
- Reviewer: read, `git diff`, `git status`.
- Operator: read, dev/staging deploy `allow`; production `deny` + `question`.

---

## 10. Вывод

Serverless-проект требует другого набора ролей и human gates, чем backend или
инфраструктура. Скилл выводит их из работ, окружений и рисков, а не из
названия платформы.
