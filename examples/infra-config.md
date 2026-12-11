# Кейс: инфраструктурный репозиторий

**Пример, не шаблон.** Проект `fleet-config` вымышлен. Он показывает, как скилл
выводит роли для репозитория, где основная работа — декларативная конфигурация
инфраструктуры и статическая проверка.

---

## 1. Контекст проекта

- Репозиторий управляет парком серверов декларативно.
- Несколько окружений, включая production.
- Конфигурация разбита на переиспользуемые роли/модули и инвентарь.
- Секреты хранятся в отдельном secret store, не в репозитории.
- Есть команды проверки синтаксиса, линта и dry-run.
- Автотестов мало или нет.

Конкретные инструменты и хосты в примере условны и не являются рекомендацией
для других проектов.

---

## 2. Что обнаружено (пример)

| Категория | Пример факта | Вывод |
|---|---|---|
| Формат конфигурации | `*.yml`, шаблоны | декларативная конфигурация |
| Инструмент | каталоги ролей/модулей, инвентарь | IaC-репозиторий |
| Проверки | цели `lint`, `syntax`, `check` | есть статическая проверка |
| Секреты | отдельный secret store | запрет чтения/записи агентами |
| Production | несколько боевых хостов | human gate на любые изменения |
| Тесты | минимум/нет | verifier ограничивается lint/syntax |

---

## 3. Команды (пример)

```yaml
commands:
  lint:    { cmd: "<lint-command>", source: "task runner", safety: "read-only", human_gate: false }
  syntax:  { cmd: "<syntax-check>", source: "task runner", safety: "read-only", human_gate: false }
  check:   { cmd: "<dry-run>", source: "task runner", safety: "read-only", human_gate: false }
  deploy:  { cmd: "<deploy-command>", source: "task runner/README", safety: "production", human_gate: true }
```

---

## 4. Типы работ (пример)

- проектирование структуры;
- написание и правка конфигурации;
- проверка синтаксиса и линта;
- ревью безопасности и идемпотентности;
- эксплуатация и диагностика;
- документирование.

---

## 5. Выведенные роли (пример)

| Роль | Capability | Почему |
|---|---|---|
| `fleet-config-orchestrator` | coordinator | Несколько этапов, нужен контроль gates |
| `fleet-config-planner` | planner | Структура и acceptance criteria |
| `fleet-config-implementer` | implementer | Правка конфигурации в owned paths |
| `fleet-config-verifier` | verifier | Lint/syntax/check |
| `fleet-config-reviewer` | reviewer | Безопасность, идемпотентность, секреты |
| `fleet-config-operator` | operator | Диагностика и операции на хостах с подтверждением |

Топология: **pipeline** с human gate перед production.

---

## 6. Write ownership (пример)

```yaml
write_ownership:
  "roles/**": "fleet-config-implementer"
  "inventory/**": "fleet-config-implementer"
  "tests/**": "fleet-config-implementer"
  "docs/**": "fleet-config-reviewer"
```

Оркестратор, planner и verifier не входят в `write_ownership` (кроме state).

---

## 7. Human gates (пример)

| Действие | Механизм |
|---|---|
| Изменение production-хостов | `deny` + `question` |
| Секреты | `deny` |
| Destructive-команды | `deny` |
| Перезапуск сервисов на production | `deny` + `question` |
| Force-push | `deny` |

---

## 8. Права (пример)

- Оркестратор: `deny *`, `subagent` на роли, read docs/state, `question`.
- Planner: read, edit `.opencode/state/`.
- Implementer: read, edit owned paths, безопасные lint/syntax-команды.
- Verifier: read, lint/syntax/check, `git diff`, `git status`.
- Reviewer: read, `git diff`, `git status`.
- Operator: read, диагностические команды `allow`, изменяющие `ask`,
  deploy `deny`.

---

## 9. Типичные ошибки, которые предотвращает скилл

- оркестратор пишет файлы через shell, хотя `edit` запрещён;
- `sleep` и polling вместо ожидания `<background-result>`;
- переиспользование `sessionID` между ролями;
- оркестратор выполняет работу implementer сам;
- нет fallback при ошибках провайдера;
- реальные значения попадают в примеры;
- project-роли живут в глобальном конфиге.

Скилл предотвращает это через:

- `shell: deny` для оркестратора;
- async protocol и `steps: 5`;
- гигиену сессий;
- mutation deny + `do_not`;
- failure policy;
- security checklist;
- global leak audit;
- behavioral smoke test.

---

## 10. Вывод

Для инфраструктурного проекта роли и права выводятся из **работ и рисков**,
а не из названия технологии. Тот же скилл на другом проекте даст другой набор
ролей и другую топологию.
