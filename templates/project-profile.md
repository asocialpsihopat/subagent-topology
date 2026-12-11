# Шаблон профиля проекта

**Генерируется в Phase A.** Заполнить все поля. Не оставлять вымышленные значения:
если данных нет — `unknown` или `N/A`.

```yaml
project:
  name: ""                    # имя проекта
  root: ""                    # абсолютный путь к корню
  type: ""                    # greenfield | legacy | migration | maintenance
  domain: ""                  # code | infra | data | docs | design | mixed
  description: ""             # 2–3 предложения: что делает проект
  repo: ""                    # single | monorepo | multi-repo
  size: ""                    # small | medium | large
  risk: ""                    # low | medium | high | critical

stack:
  languages: []               # языки и версии (по манифестам/файлам)
  runtimes: []                # runtime/платформа
  frameworks: []              # фреймворки/библиотеки
  package_managers: []        # менеджеры зависимостей
  build_tools: []             # сборка/кодогенерация
  quality_tools: []           # линтеры, форматтеры, typecheck
  test_tools: []              # тестовые фреймворки
  data_stores: []             # СУБД/хранилища/кэш
  migrations: []              # инструмент и порядок миграций
  infra_cloud: []             # облако/IaC/платформенные сервисы
  containers: []              # контейнеры/оркестрация
  ci_cd: []                   # CI/CD-платформа и конфиги
  deploy_runtime: []          # способ деплоя и runtime-таргеты
  observability: []           # логи/метрики/трейсы/health
  docs_adr: []                # документация и ADR

commands:
  install:    { cmd: "", source: "", workdir: "", safety: "read-only | mutating | destructive | production", human_gate: false }
  build:      { cmd: "", source: "", workdir: "", safety: "", human_gate: false }
  lint:       { cmd: "", source: "", workdir: "", safety: "", human_gate: false }
  format:     { cmd: "", source: "", workdir: "", safety: "", human_gate: false }
  typecheck:  { cmd: "", source: "", workdir: "", safety: "", human_gate: false }
  test:       { cmd: "", source: "", workdir: "", safety: "", human_gate: false }
  verify:     { cmd: "", source: "", workdir: "", safety: "", human_gate: false }
  run:        { cmd: "", source: "", workdir: "", safety: "", human_gate: false }
  deploy:     { cmd: "", source: "", workdir: "", safety: "", human_gate: false }
  check:      { cmd: "", source: "", workdir: "", safety: "", human_gate: false }

# cmd — голая форма (один сегмент); каталог — workdir, не "cd ... && ...".
risk_surface:
  production_targets: []      # production-окружения/хосты/сервисы
  destructive_commands: []    # команды, которые нельзя запускать агентам
  secrets: []                 # secret-файлы/паттерны (имена, не значения)
  external_services: []       # внешние API/сервисы
  data_sensitivity: ""        # none | internal | personal | regulated
  compliance_constraints: []  # ограничения проекта/закона
  naming_policy: []           # правила плейсхолдеров/имён

work_types:
  - type: ""                  # design | implementation | tests | review | docs | refactor | migration | ops | research
    frequency: ""             # low | medium | high
    complexity: ""            # low | medium | high
    context_needed: []        # какие документы/файлы нужны
    tools: []                 # инструменты/команды
    risk: ""                  # low | medium | high | critical
    parallelizable: false
    outputs: []               # ожидаемые артефакты

opencode:
  version: ""                 # opencode --version
  existing_agents: []         # .opencode/agents/*
  global_agents_found: []     # project-роли, найденные в глобальном конфиге
  available_providers: []     # провайдеры из конфига
  available_free_models: []   # бесплатные модели OpenRouter на момент анализа
  subagent_depth: 1           # experimental.subagent_depth

evidence:
  - file: ""                  # источник
    finding: ""               # что найдено
    conclusion: ""            # какой вывод сделан

unknowns: []                  # что не удалось доказать
notes: |
  # Свободные заметки Phase 0–A: риски, сомнения, решения.
```

---

## Промпт A1: стек и технологии

> «Определи стек проекта по доказательствам. Для каждого вывода укажи источник:
> файл → признак → вывод. Не угадывай. Неизвестное помечай как `unknown`.
> Покрой языки и рантаймы, фреймворки, пакетные менеджеры, сборку,
> линтеры/форматтеры/typecheck, тесты, хранилища данных и миграции,
> инфраструктуру/облако, контейнеры, CI/CD, деплой/рантайм, секреты,
> наблюдаемость, документацию/ADR.»

---

## Промпт A2: команды

> «Извлеки команды install/build/lint/format/typecheck/test/verify/run/deploy/check.
> Для каждой укажи источник (манифест, CI, task runner, README) и классификацию:
> `read-only` / `mutating` / `destructive` / `production`. Отдельно отметь
> команды, требующие human gate.»

---

## Промпт A3: риски и ограничения

> «Найди production-таргеты, destructive-операции, секреты, внешние сервисы,
> миграции данных, compliance/naming-ограничения, запрещённые инструменты.
> Для каждого ресурса предложи `deny` / `ask` / `allow` и обоснуй. Отдельно
> выдели human gates.»

---

## Промпт A4: инвентаризация работ

> «Перечисли все типы работ в проекте: проектирование, реализация, тесты,
> ревью, документация, рефакторинг, миграции, эксплуатация, исследование.
> Для каждого: частота, сложность, нужный контекст, инструменты, риск,
> возможность параллелизма, ожидаемые артефакты.»
