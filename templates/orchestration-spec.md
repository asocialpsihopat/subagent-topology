# Шаблон спецификации оркестрации

**Генерируется в Phase B** из `project-profile.md`. Заполнить все поля.
Не копировать роли и этапы из примеров — они выводятся из профиля.

```yaml
# === ТОПОЛОГИЯ ===
topology: ""                  # single | pipeline | parallel | hierarchical
# single: одна роль выполняет всю работу (маленький проект)
# pipeline: последовательные этапы (planner → implementer → verifier → reviewer)
# parallel: fan-out/fan-in с разными путями записи
# hierarchical: оркестратор → суб-оркестраторы (нужен subagent_depth: 2)

concurrency:
  write_ownership: {}         # path glob → role id (один писатель на путь)
  # Пример структуры, не готовые пути:
  # "<owned-path-1>/**": "<project>-implementer"
  worktrees: false            # true, если параллельные писатели мешают друг другу

# === РОЛИ (генерируются) ===
roles:
  - id: "<project>-orchestrator"
    capability: "coordinator"
    mission: "Координировать этапы, запускать роли, соблюдать human gates"
    inputs: ["AGENTS.md", "docs/", ".opencode/state/"]
    outputs: [".opencode/state/orchestrator-report.md", "сообщения пользователю"]
    permissions_ref: "orchestrator"
    model_ref: "coordinator"
    steps: 5
    do_not:
      - "запускать shell-команды"
      - "редактировать файлы проекта"
      - "использовать Code Mode"
      - "читать секреты"
      - "переиспользовать sessionID между ролями"
      - "ждать/polling субагента"
      - "делать работу роли самому"
    acceptance:
      - "0 shell/edit/write/execute за ход"
      - "≥1 subagent при наличии работы"
      - "завершает ход после запуска"
      - "обрабатывает <background-result> на следующем ходу"
      - "при ошибке: retry 1× → fallback → user"

  # Остальные роли добавить по результатам B1.
  # Для каждой: capability, mission, inputs, outputs, permissions_ref,
  # model_ref, steps, do_not, acceptance, definition_of_done.

# === ЭТАПЫ (генерируются) ===
stages:
  - id: "<stage-id>"
    name: ""
    agent: "<project>-<role>"
    inputs: []
    outputs: []
    acceptance: []
    human_gate: false

# === HANDOFF ===
handoff:
  state_dir: ".opencode/state/"
  report_format: |
    STAGE: <stage-id>
    AGENT: <agent-id>
    SESSION_ID: <sessionID>
    STATUS: completed | blocked | error
    SUMMARY: <2–3 предложения>
    FILES_CHANGED: <список или (none)>
    COMMANDS_RUN: <список или (none)>
    VERIFICATION: <PASS/FAIL> — <детали>
    RISKS: <список или (none)>
    NEXT: <следующий этап или awaiting orchestrator decision>

# === ПОЛИТИКА ОШИБОК ===
failure:
  retry: 1                    # повторить той же ролью/моделью один раз
  fallback:
    enabled: true
  escalation: "user"          # после retry + fallback
  retry_budget:
    attempts: 2
    fallback_attempts: 1
  timeout_per_stage: "<duration>"  # например, 30m — по возможностям проекта

# === HUMAN GATES ===
human_gates:
  - action: "production_deploy"
    targets: []               # из profile.risk_surface.production_targets
    mechanism: "question"     # оркестратор спрашивает пользователя
  - action: "secrets_access"
    mechanism: "deny"
  - action: "destructive_command"
    examples: []              # из profile.risk_surface.destructive_commands
    mechanism: "deny"
  - action: "migration_production"
    mechanism: "deny"
  - action: "force_push"
    mechanism: "deny"

# === МОДЕЛИ (только бесплатные OpenRouter) ===
models:
  coordinator:
    primary: "openrouter/<model-id>:free"
    fallback: "openrouter/<model-id>:free"
    scores: {}
    smoke_test: ""
  # остальные capability — по результатам B4

# === ВАЛИДАЦИЯ ===
validation:
  static_audit: true
  smoke_test: true
  global_leak_audit: true
  post_run_audit: true
```

---

## Промпт B1: вывод ролей

> «Сгруппируй типы работ в роли по общим правам, контексту и модели.
> Не создавай роль, если её можно слить с другой. Цель — 3–6 ролей.
> Не копируй роли из примеров и других проектов. Для каждой роли: capability,
> mission, inputs, outputs, permissions, model criteria, definition of done,
> `do_not`-правила.»

---

## Промпт B2: топология и конкурентность

> «Выбери топологию: single-agent, sequential pipeline, parallel fan-out/fan-in,
> hierarchical. Определи write ownership: кто и какие пути может писать.
> Если нужен параллелизм — разнеси писателей по разным путям или worktree.
> Опиши handoff-артефакты.»

---

## Промпт B3: матрица прав

> «Построй ordered permission matrix для каждой роли по принципу
> deny-all → allow-minimum. Оркестратору запрети `shell`, `edit`, `execute`.
> Для субагентов — только необходимые `read`/`edit`/`shell` с узким allowlist,
> собранным из команд проекта (Phase A2). Укажи `external_directory` и
> secret-path deny.»

---

## Промпт B4: назначение моделей

> «Оцени бесплатные модели OpenRouter для каждой роли по tool-use,
> instruction-following, coding, reasoning, context, latency, stability.
> Проверь кандидатов smoke-тестом: модель должна выполнить запрет и корректно
> закончить ход. Выбери primary + fallback. Только бесплатные модели.»

---

## Промпт B5: handoff и состояние

> «Определи, как передаётся контекст: `.opencode/state/<stage>.md`, формат
> отчёта, кто пишет, кто читает. Оркестратор читает только state и docs,
> не весь репозиторий.»

---

## Промпт B6: политика ошибок

> «Опиши поведение при `state=error`: retry один раз тем же агентом →
> fallback → отчёт пользователю. Запрети оркестратору делать работу самому.
> Определи retry budget и таймауты.»

---

## Промпт B7: human gates

> «Определи, какие действия требуют человека: production deploy, секреты,
> destructive-команды, миграции, публикация, force-push. Для каждого —
> механизм: `deny` + `question` или узкий `ask`. Не использовать `ask` для
> высокочастотных инструментов.»

---

## Промпт B8: план валидации

> «Составь static audit и behavioral smoke test. Static: у оркестратора нет
> mutation-прав, у субагентов есть явные permissions, `steps` задан, в
> глобальном конфиге нет ролей проекта. Behavioral: оркестратор делает
> 0 shell/edit/write, запускает ≥1 субагента, заканчивает ход, корректно
> обрабатывает ошибку через fallback.»
