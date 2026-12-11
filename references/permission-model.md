# Модель прав: deny-all → allow-minimum

**Файл:** `references/permission-model.md`
**Используется в:** Phase B3 и Phase C.
**Принцип:** начинать с `deny`, добавлять минимальные `allow`. Последнее совпавшее
правило побеждает.

---

## 1. Куда класть права

| Место | Что класть |
|---|---|
| `.opencode/opencode.jsonc` → `permissions` | Базовые запреты для всех агентов проекта (секреты, external dirs) |
| `.opencode/agents/<role>.md` → frontmatter `permissions` | Права конкретной роли |
| `.opencode/opencode.jsonc` → `agents.<id>.permissions` | Альтернатива frontmatter, если удобнее централизованно |

**Не использовать** `.opencode/permissions.jsonc` — OpenCode его не читает.

Порядок правил:

1. `{ "action": "*", "resource": "*", "effect": "deny" }` — закрыть всё.
2. `allow` на конкретные действия/ресурсы.
3. `deny`/`ask` на исключения, если нужно переопределить.

---

## 1.1. Shell-правила: сегменты и канонические команды

**Паттерн матчится с сегментом команды, а не со всей строкой** (см.
`opencode-v2-facts.md` §2.5). Из этого следуют обязательные правила генерации:

1. Никаких паттернов с префиксом `cd … &&`: правило `cd frontend && npm run
   lint*` мертво. Писать паттерн на сегмент (`npm run lint*`), каталог
   передавать параметром `workdir` инструмента shell.
2. Канонические точки входа проекта (цели task runner, scripts манифестов)
   либо разрешаются точными правилами, либо в промпте роли **дословно**
   заменяются эквивалентами. Молчаливая подмена (в профиле `make test`,
   в allowlist только голый инструмент, а модель запускает `make test`)
   запрещена: модель будет получать отказ.
3. Точные цели вместо широких: `make test*`/`make lint*` — можно;
   `make *` — нельзя (запрещённые `dev-*`/`prod-*` цели должны остаться
   закрыты `deny`).
4. Давать варианты запуска, которые модель реально пишет: например,
   `python -m <tool> *` рядом с голым `<tool> *`, если оба встречаются
   в проекте.
5. Не добавлять `echo *`/`head *` «для удобства»: вместо расширения
   allowlist промпт запрещает идиомы `; echo EXIT`, пайпы и перенаправления
   (см. `templates/agent-subagent.md`).
6. Покрытие проверяется механически в Phase D: каждая команда из профиля,
   на которую ссылается роль, должна матчиться ≥1 allow-правилом роли
   (позитивная достижимость), а не только отсутствию широких запретов.

---

## 2. Базовые permissions проекта

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "permissions": [
    { "action": "external_directory", "resource": "*", "effect": "deny" },
    // Secret-пути из Phase A3 (заменить на реальные шаблоны проекта):
    { "action": "read", "resource": "<secret-path>", "effect": "deny" },
    { "action": "edit", "resource": "<secret-path>", "effect": "deny" }
  ]
}
```

Типичные secret-шаблоны (выбрать под проект, не копировать слепо):

- `.env`, `.env.*`;
- `*.key`, `*.pem`, `*.p12`;
- каталоги с credentials/secrets;
- конфиги с токенами;
- локальные файлы окружений.

**Агенты получают имена секретов, не значения.**

---

## 3. Матрица: Coordinator / Orchestrator

**Mission:** координировать этапы, запускать роли, соблюдать gates. Ноль мутаций.

```jsonc
{
  "agents": {
    "<project>-orchestrator": {
      "mode": "primary",
      "steps": 5,
      "permissions": [
        { "action": "*", "resource": "*", "effect": "deny" },

        { "action": "subagent", "resource": "<project>-planner", "effect": "allow" },
        { "action": "subagent", "resource": "<project>-implementer", "effect": "allow" },
        { "action": "subagent", "resource": "<project>-verifier", "effect": "allow" },
        { "action": "subagent", "resource": "<project>-reviewer", "effect": "allow" },
        // + другие роли проекта

        { "action": "read", "resource": "AGENTS.md", "effect": "allow" },
        { "action": "read", "resource": "docs/**", "effect": "allow" },
        { "action": "read", "resource": ".opencode/project-profile.md", "effect": "allow" },
        { "action": "read", "resource": ".opencode/orchestration-spec.md", "effect": "allow" },
        { "action": "read", "resource": ".opencode/state/**", "effect": "allow" },
        { "action": "question", "resource": "*", "effect": "allow" }
      ]
    }
  }
}
```

Почему так:

- `*: deny` закрывает `shell`, `edit`, `execute`, `webfetch` и всё остальное;
- `subagent` разрешён только на роли проекта;
- чтение ограничено документами и state;
- `question` нужен для human gates.

---

## 4. Матрица: Planner / Architect

**Mission:** анализ, декомпозиция, acceptance criteria. Пишет только state.

```jsonc
{
  "agents": {
    "<project>-planner": {
      "mode": "subagent",
      "steps": 6,
      "permissions": [
        { "action": "*", "resource": "*", "effect": "deny" },
        { "action": "read", "resource": "**", "effect": "allow" },
        { "action": "glob", "resource": "*", "effect": "allow" },
        { "action": "grep", "resource": "*", "effect": "allow" },
        { "action": "edit", "resource": ".opencode/state/**", "effect": "allow" },
        { "action": "question", "resource": "*", "effect": "allow" }
      ]
    }
  }
}
```

Если planner должен запускать исследования — добавить `subagent` на
`<project>-researcher`, но не давать `edit` на код.

---

## 5. Матрица: Implementer

**Mission:** реализация в выделенных путях.

```jsonc
{
  "agents": {
    "<project>-implementer": {
      "mode": "subagent",
      "steps": 12,
      "permissions": [
        { "action": "*", "resource": "*", "effect": "deny" },
        { "action": "read", "resource": "**", "effect": "allow" },
        { "action": "glob", "resource": "*", "effect": "allow" },
        { "action": "grep", "resource": "*", "effect": "allow" },

        // write_ownership из orchestration-spec:
        { "action": "edit", "resource": "<owned-path-1>/**", "effect": "allow" },
        { "action": "edit", "resource": "<owned-path-2>/**", "effect": "allow" },
        { "action": "edit", "resource": ".opencode/state/**", "effect": "allow" },

        // Безопасные команды из Phase A2:
        { "action": "shell", "resource": "<build-command> *", "effect": "allow" },
        { "action": "shell", "resource": "<lint-command> *", "effect": "allow" },
        { "action": "shell", "resource": "<test-command> *", "effect": "allow" },
        { "action": "shell", "resource": "git status *", "effect": "allow" },
        { "action": "shell", "resource": "git diff *", "effect": "allow" },
        { "action": "shell", "resource": "git add *", "effect": "allow" },
        { "action": "shell", "resource": "git commit *", "effect": "ask" }
      ]
    }
  }
}
```

Правила:

- `edit` только на пути из `write_ownership`;
- deploy/production/destructive — `deny`;
- `git commit` — `ask`, если проект требует подтверждения;
- не добавлять `shell: *`.

---

## 6. Матрица: Verifier

**Mission:** линт, тесты, сборка, typecheck. Без редактирования кода.

```jsonc
{
  "agents": {
    "<project>-verifier": {
      "mode": "subagent",
      "steps": 8,
      "permissions": [
        { "action": "*", "resource": "*", "effect": "deny" },
        { "action": "read", "resource": "**", "effect": "allow" },
        { "action": "glob", "resource": "*", "effect": "allow" },
        { "action": "grep", "resource": "*", "effect": "allow" },

        { "action": "shell", "resource": "<lint-command> *", "effect": "allow" },
        { "action": "shell", "resource": "<format-check-command> *", "effect": "allow" },
        { "action": "shell", "resource": "<typecheck-command> *", "effect": "allow" },
        { "action": "shell", "resource": "<test-command> *", "effect": "allow" },
        { "action": "shell", "resource": "<build-command> *", "effect": "allow" },
        { "action": "shell", "resource": "git status *", "effect": "allow" },
        { "action": "shell", "resource": "git diff *", "effect": "allow" },
        { "action": "edit", "resource": ".opencode/state/**", "effect": "allow" }
      ]
    }
  }
}
```

- Только команды проверки, никаких `--fix`/`--write`, если они меняют файлы.
- Если команда проверки пишет артефакты (coverage, dist), это допустимо, но
  путь должен быть в `.gitignore` или в разрешённых.

---

## 7. Матрица: Reviewer

**Mission:** ревью корректности, безопасности, соответствия правилам.

```jsonc
{
  "agents": {
    "<project>-reviewer": {
      "mode": "subagent",
      "steps": 8,
      "permissions": [
        { "action": "*", "resource": "*", "effect": "deny" },
        { "action": "read", "resource": "**", "effect": "allow" },
        { "action": "glob", "resource": "*", "effect": "allow" },
        { "action": "grep", "resource": "*", "effect": "allow" },
        { "action": "shell", "resource": "git diff *", "effect": "allow" },
        { "action": "shell", "resource": "git status *", "effect": "allow" },
        { "action": "edit", "resource": ".opencode/state/**", "effect": "allow" }
      ]
    }
  }
}
```

Если ревью требует запускать тесты — добавить только verify-команды, но не
давать `edit` на код. `edit` на `.opencode/state/**` разрешён для отчёта.

---

## 8. Матрица: Operator

**Mission:** эксплуатация, диагностика, окружения. Только если в проекте есть
соответствующие работы.

```jsonc
{
  "agents": {
    "<project>-operator": {
      "mode": "subagent",
      "steps": 10,
      "permissions": [
        { "action": "*", "resource": "*", "effect": "deny" },
        { "action": "read", "resource": "**", "effect": "allow" },
        { "action": "glob", "resource": "*", "effect": "allow" },
        { "action": "grep", "resource": "*", "effect": "allow" },

        { "action": "shell", "resource": "<diagnostic-command> *", "effect": "allow" },
        { "action": "shell", "resource": "<ops-command> *", "effect": "ask" },
        { "action": "shell", "resource": "<deploy-command> *", "effect": "deny" },
        { "action": "edit", "resource": ".opencode/state/**", "effect": "allow" }
      ]
    }
  }
}
```

- Диагностика (чтение состояния) — `allow`.
- Изменяющие операции — `ask` с human gate.
- Деплой/удаление/миграции production — `deny`; выполнение только человеком
  или через отдельный подтверждённый процесс.

---

## 9. Матрица: Researcher / Docs

```jsonc
{
  "agents": {
    "<project>-researcher": {
      "mode": "subagent",
      "steps": 8,
      "permissions": [
        { "action": "*", "resource": "*", "effect": "deny" },
        { "action": "read", "resource": "**", "effect": "allow" },
        { "action": "glob", "resource": "*", "effect": "allow" },
        { "action": "grep", "resource": "*", "effect": "allow" },
        { "action": "webfetch", "resource": "*", "effect": "allow" },
        { "action": "edit", "resource": "docs/**", "effect": "allow" },
        { "action": "edit", "resource": ".opencode/state/**", "effect": "allow" }
      ]
    }
  }
}
```

Если веб не нужен — убрать `webfetch`.

---

## 10. Матрица: Fallback

**Mission:** резерв для генерации/документации при недоступности основной модели.

```jsonc
{
  "agents": {
    "<project>-fallback": {
      "mode": "subagent",
      "steps": 6,
      "permissions": [
        { "action": "*", "resource": "*", "effect": "deny" },
        { "action": "read", "resource": "**", "effect": "allow" },
        { "action": "edit", "resource": ".opencode/state/**", "effect": "allow" },
        { "action": "question", "resource": "*", "effect": "allow" }
      ]
    }
  }
}
```

Fallback не должен получать больше прав, чем роль, которую он заменяет.

---

## 11. Секреты и внешние каталоги

```jsonc
{
  "permissions": [
    { "action": "external_directory", "resource": "*", "effect": "deny" },
    { "action": "read", "resource": "<secret-path>", "effect": "deny" },
    { "action": "edit", "resource": "<secret-path>", "effect": "deny" }
  ]
}
```

- `external_directory: deny` блокирует доступ вне рабочего каталога.
- Если проект legitimately использует внешние каталоги — разрешить конкретные
  пути, а не `*`.
- Секреты не читаются агентами; значения передаются runtime-окружением.

---

## 12. Валидация матрицы

- [ ] Оркестратор: `shell: deny`, `edit: deny`, `execute: deny`.
- [ ] Каждый субагент имеет явный `permissions` (не наследует allow-all).
- [ ] Verifier/Reviewer/Planner: нет `edit` на проектные пути.
- [ ] Implementer: `edit` только в пределах `write_ownership`.
- [ ] `git commit` — `ask`, если проект это требует.
- [ ] Production deploy — `deny` для всех агентов.
- [ ] Секреты: `deny` read/edit + `external_directory: deny`.
- [ ] `steps` задан для оркестратора (4–6) и субагентов (6–12).
- [ ] Нет `.opencode/permissions.jsonc`.
- [ ] `opencode debug agents` показывает ожидаемые права.
