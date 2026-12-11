# Шаблон project-local конфигурации OpenCode

**Куда:** `.opencode/opencode.jsonc` (или `.opencode/opencode.json`) в проекте.
**Не создавать** `.opencode/permissions.jsonc` — OpenCode его не читает.

Назначение файла:

- базовые запреты для всех агентов проекта;
- опционально — централизованные определения агентов;
- опционально — `experimental.subagent_depth`.

Права конкретных ролей лучше держать во frontmatter `.opencode/agents/*.md`,
чтобы каждый агент был самодостаточным.

---

## Минимальный вариант

```jsonc
{
  "$schema": "https://opencode.ai/config.json",

  // Базовые запреты проекта. Действуют до агентских правил.
  "permissions": [
    { "action": "external_directory", "resource": "*", "effect": "deny" },

    // Secret-пути из Phase A3. Заменить на реальные шаблоны проекта.
    { "action": "read", "resource": "<secret-path-1>", "effect": "deny" },
    { "action": "edit", "resource": "<secret-path-1>", "effect": "deny" },

    { "action": "read", "resource": "<secret-path-2>", "effect": "deny" },
    { "action": "edit", "resource": "<secret-path-2>", "effect": "deny" }
  ]
}
```

---

## Вариант с централизованными агентами

Использовать, если не хочется дублировать `model`/`permissions` в каждом
Markdown-файле. ID должны совпадать с ID в `.opencode/agents/*.md`.

```jsonc
{
  "$schema": "https://opencode.ai/config.json",

  "permissions": [
    { "action": "external_directory", "resource": "*", "effect": "deny" },
    { "action": "read", "resource": "<secret-path>", "effect": "deny" },
    { "action": "edit", "resource": "<secret-path>", "effect": "deny" }
  ],

  "agents": {
    "<project>-orchestrator": {
      "mode": "primary",
      "steps": 5,
      "model": "openrouter/<orchestrator-model>:free",
      "permissions": [
        { "action": "*", "resource": "*", "effect": "deny" },
        { "action": "subagent", "resource": "<project>-planner", "effect": "allow" },
        { "action": "subagent", "resource": "<project>-implementer", "effect": "allow" },
        { "action": "subagent", "resource": "<project>-verifier", "effect": "allow" },
        { "action": "subagent", "resource": "<project>-reviewer", "effect": "allow" },
        { "action": "read", "resource": "AGENTS.md", "effect": "allow" },
        { "action": "read", "resource": "docs/**", "effect": "allow" },
        { "action": "read", "resource": ".opencode/project-profile.md", "effect": "allow" },
        { "action": "read", "resource": ".opencode/orchestration-spec.md", "effect": "allow" },
        { "action": "read", "resource": ".opencode/state/**", "effect": "allow" },
        { "action": "question", "resource": "*", "effect": "allow" }
      ]
    }

    // Остальные роли — по спеке.
  }

  // Только если выбрана hierarchical-топология:
  // "experimental": { "subagent_depth": 2 }
}
```

---

## Иерархия

`experimental.subagent_depth`:

- `1` (по умолчанию) — субагент не может запускать субагентов;
- `2` — один уровень иерархии.

Включать `2` только если в `orchestration-spec.md` выбрана hierarchical-топология
и это действительно нужно. Для большинства проектов достаточно `1`.

---

## Проверка

```bash
# JSON (если файл без комментариев)
python3 -c "import json; json.load(open('.opencode/opencode.json')); print('OK')"

# JSONC: проверить через OpenCode
opencode debug config
opencode debug agents
```

---

## Частые ошибки

| Ошибка | Последствие |
|---|---|
| Файл называется `permissions.jsonc` | Не читается OpenCode |
| Права только в глобальном конфиге | Проект зависит от глобальных настроек |
| `shell: ask` вместо `deny` | Шторм подтверждений, а не защита |
| Нет `*: deny` в начале | Агент наследует allow-all |
| `experimental.subagent_depth: 2` без необходимости | Лишняя сложность и риск |
