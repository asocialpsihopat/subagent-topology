# Формат handoff-отчёта

**Используется:** всеми субагентами.
**Куда:** `.opencode/state/<role>-report-<stage-id>.md`.
**Кто читает:** оркестратор на следующем ходу, следующие роли по необходимости.

---

## Формат (точный, без вариаций)

```text
STAGE: <stage-id>
AGENT: <agent-id>
SESSION_ID: <sessionID из вызова subagent>
STATUS: completed | blocked | error
SUMMARY: <2–3 предложения: что сделано, ключевые решения, результат>
FILES_CHANGED:
  - <path>: <краткое описание изменения>
COMMANDS_RUN:
  - <точная команда 1>
  - <точная команда 2>
VERIFICATION: <PASS/FAIL> — <какие проверки прошли/упали, краткий вывод>
RISKS: <риски, неизвестное, отклонения от плана, техдолг>
NEXT: <следующий этап или "awaiting orchestrator decision">
```

---

## Правила полей

| Поле | Обязательно | Правила |
|---|---|---|
| `STAGE` | Да | Точный ID этапа из спеки |
| `AGENT` | Да | Точный ID роли |
| `SESSION_ID` | Да | Из `<background-result>` |
| `STATUS` | Да | `completed`, `blocked`, `error` |
| `SUMMARY` | Да | 2–3 предложения, без markdown |
| `FILES_CHANGED` | Если есть | Список; пусто = `(none)` |
| `COMMANDS_RUN` | Если есть | Точные команды; пусто = `(none)` |
| `VERIFICATION` | Да | `PASS`/`FAIL` + краткое доказательство; если проверок нет — `N/A` |
| `RISKS` | Да | Пусто = `(none)` |
| `NEXT` | Да | Следующий этап или `awaiting orchestrator decision` |

---

## Пример: completed (implementer)

```text
STAGE: stage-1
AGENT: sample-implementer
SESSION_ID: ses_abc123def456
STATUS: completed
SUMMARY: Реализован endpoint и добавлены тесты. Линтер и тесты проходят.
FILES_CHANGED:
  - src/api/handler.ts: добавлен обработчик и валидация
  - tests/handler.test.ts: добавлены unit-тесты
COMMANDS_RUN:
  - npm run lint
  - npm test
VERIFICATION: PASS — lint (0 errors), tests (12 passed)
RISKS: (none)
NEXT: stage-2
```

---

## Пример: blocked (verifier)

```text
STAGE: stage-2
AGENT: sample-verifier
SESSION_ID: ses_def456ghi789
STATUS: blocked
SUMMARY: Тесты падают на проверке типов; причина — несовместимость версии зависимости.
FILES_CHANGED: (none)
COMMANDS_RUN:
  - npm run typecheck
  - npm test
VERIFICATION: FAIL — typecheck: 3 ошибки в src/lib/parser.ts
RISKS: Требуется решение planner: обновить зависимость или изменить типы.
NEXT: awaiting orchestrator decision
```

---

## Пример: error (implementer)

```text
STAGE: stage-1
AGENT: sample-implementer
SESSION_ID: ses_ghi789jkl012
STATUS: error
SUMMARY: Провайдер вернул ошибку rate limit во время генерации; файл мог быть записан частично.
FILES_CHANGED:
  - src/api/handler.ts: (возможно, неполный)
COMMANDS_RUN:
  - npm run lint
VERIFICATION: FAIL — работа прервана ошибкой провайдера
RISKS: Возможна частичная запись. Нужен retry.
NEXT: awaiting orchestrator retry/fallback
```

---

## Обработка оркестратором

1. Прочитать `.opencode/state/<role>-report-<stage-id>.md`.
2. Разобрать `STATUS`:
   - `completed` → проверить acceptance → следующий этап;
   - `blocked` → проанализировать `RISKS` → retry / изменить план / спросить пользователя;
   - `error` → retry 1× → fallback → `question` пользователю.
3. Зафиксировать решение.
4. Запустить следующую роль → завершить ход.
