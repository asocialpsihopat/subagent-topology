---
name: Subagent Topology
description: Проектирует project-local топологию субагентов OpenCode под конкретный проект. Анализирует стек и риски по доказательствам, выводит роли из типов работ, назначает минимальные права и бесплатные модели, описывает handoff и проверяет поведение. Фазы: анализ → дизайн → генерация → валидация.
---

# Subagent Topology — проектирование оркестрации субагентов OpenCode

**Версия:** 1.0.2
**Целевая версия OpenCode:** v2.5+
**Политика моделей:** только бесплатные модели OpenRouter (free tier)
**Размещение артефактов:** только `.opencode/` проекта

---

## 1. Назначение

Скилл **не содержит фиксированных ролей, команд, путей и технологий**. Он учит агента:

1. Проанализировать проект и определить его стек **по доказательствам**.
2. Вывести роли агентов из типов работ, а не из готового шаблона.
3. Сгенерировать **project-local** артефакты в `.opencode/`.
4. Проверить поведение оркестрации, а не только синтаксис конфига.

**Результат:** работающая оркестрация, адаптированная под конкретный проект: его стек,
команды, риски и ограничения.

### Главные принципы

| Принцип | Что это значит |
|---|---|
| **Сначала факты, потом дизайн** | Никаких предположений о стеке. Каждый вывод подкреплён файлом или командой. |
| **Роли выводятся из работ** | Нет универсального списка ролей. Набор ролей зависит от инвентаризации работ. |
| **Всё project-local** | Агенты, права и состояние проекта живут в `.opencode/`. Глобальный конфиг не содержит ролей проекта. |
| **Минимум прав** | `deny-all` → `allow-minimum`. Оркестратор не изменяет файлы и не выполняет команды. |
| **Проверка поведением** | Конфиг без behavioral smoke test не считается готовым. |
| **Технологическая нейтральность** | В ядре скилла нет обязательных стеков. Конкретные технологии допустимы только в `examples/`. |

---

## 2. Справочные документы

| Файл | Назначение |
|---|---|
| `references/project-analysis.md` | Как анализировать проект и определять технологии по доказательствам |
| `references/role-derivation.md` | Как выводить роли из типов работ и не переусложнять оркестрацию |
| `references/opencode-v2-facts.md` | Факты OpenCode v2.5+: субагенты, права, конфиг, сессии |
| `references/permission-model.md` | Матрицы `deny-all → allow-minimum` для архетипов ролей |
| `references/model-selection.md` | Рубрика выбора бесплатных моделей OpenRouter и smoke test |
| `references/handoff-and-state.md` | Асинхронный протокол, state-файлы, передача контекста |
| `references/security-checklist.md` | Секреты, human gates, naming policy, global leak audit |
| `references/anti-patterns.md` | Обобщённые ошибки оркестрации и способы их устранения |

---

## 3. Шаблоны

| Шаблон | Куда рендерить |
|---|---|
| `templates/project-profile.md` | `.opencode/project-profile.md` |
| `templates/orchestration-spec.md` | `.opencode/orchestration-spec.md` |
| `templates/agent-orchestrator.md` | `.opencode/agents/<project>-orchestrator.md` |
| `templates/agent-subagent.md` | `.opencode/agents/<project>-<role>.md` (на каждую роль) |
| `templates/project-opencode.md` | `.opencode/opencode.jsonc` |
| `templates/handoff-report.md` | `.opencode/state/<role>-report-<stage>.md` (runtime) |
| `templates/smoke-test.md` | `.opencode/smoke-test.sh` |

**Важно:** OpenCode читает `opencode.json` / `opencode.jsonc` и frontmatter агентов.
Файл `.opencode/permissions.jsonc` **не загружается** — не создавать его.

---

## 4. Phase 0 — Контекст и гигиена

**Цель:** понять окружение проекта и убедиться, что глобальный конфиг не содержит
ролей конкретного проекта.

### 0.1. Определить проект

Прочитать без изменений:

- `AGENTS.md`, `README`, `docs/`;
- манифесты зависимостей и lock-файлы;
- CI/CD-конфиги, `Makefile` или другой task runner;
- тесты, конфиги линтеров/форматтеров;
- deployment- и infrastructure-конфиги;
- существующий `.opencode/` (агенты, команды, skills, конфиги).

### 0.2. Проверить глобальный конфиг

Проверить `~/.config/opencode/opencode.json(c)` и `~/.config/opencode/agents/`:

- есть ли там агенты с описанием/путями/командами конкретного проекта;
- есть ли project-specific `permissions` или `system`-промпты.

Если найдены — **зафиксировать в отчёте и предложить удалить**. Не переносить их
в проект автоматически и не менять глобальный конфиг без явного подтверждения.

### 0.3. Зафиксировать версии

- `opencode --version`;
- `opencode debug paths`;
- список доступных провайдеров и бесплатных моделей OpenRouter.

**Выход Phase 0:** черновые заметки, которые войдут в `project-profile.md`.

---

## 5. Phase A — Анализ проекта (4 промпта)

**Цель:** получить `project-profile.md` без предположений.

### A1. Стек и технологии

> «Определи стек проекта по доказательствам. Для каждого вывода укажи источник:
> файл → признак → вывод. Не угадывай. Неизвестное помечай как `unknown`.»
>
> Покрой: языки и рантаймы, фреймворки, пакетные менеджеры, сборку,
> линтеры/форматтеры/typecheck, тесты, хранилища данных и миграции,
> инфраструктуру/облако, контейнеры, CI/CD, деплой/рантайм, секреты,
> наблюдаемость, документацию/ADR.

### A2. Команды проекта

> «Извлеки команды install/build/lint/format/typecheck/test/verify/run/deploy/check.
> Для каждой укажи источник (манифест, CI, task runner, README) и классификацию:
> `read-only` / `mutating` / `destructive` / `production`. Отдельно отметь
> команды, требующие human gate.»

### A3. Риски и ограничения

> «Найди production-таргеты, destructive-операции, секреты, внешние сервисы,
> миграции данных, compliance/naming-ограничения, запрещённые инструменты.
> Для каждого ресурса предложи `deny` / `ask` / `allow` и обоснуй. Отдельно
> выдели human gates.»

### A4. Инвентаризация типов работ

> «Перечисли все типы работ в проекте: проектирование, реализация, тесты,
> ревью, документация, рефакторинг, миграции, эксплуатация, исследование.
> Для каждого: частота, сложность, нужный контекст, инструменты, риск,
> возможность параллелизма.»

**Выход Phase A:** `.opencode/project-profile.md` по шаблону
`templates/project-profile.md`.

---

## 6. Phase B — Дизайн оркестрации (8 промптов)

**Цель:** получить `orchestration-spec.md` из профиля проекта.

### B1. Вывод ролей

> «Сгруппируй типы работ в роли по общим правам, контексту и модели.
> Не создавай роль, если её можно слить с другой. Цель — 3–6 ролей.
> Не копируй роли из примеров и других проектов. Для каждой роли: capability,
> mission, inputs, outputs, permissions, model criteria, definition of done,
> `do_not`-правила.»

### B2. Топология и конкурентность

> «Выбери топологию: single-agent, sequential pipeline, parallel fan-out/fan-in,
> hierarchical. Определи write ownership: кто и какие пути может писать.
> Если нужен параллелизм — разнеси писателей по разным путям или worktree.
> Опиши handoff-артефакты.»

### B3. Матрица прав

> «Построй ordered permission matrix для каждой роли по принципу
> deny-all → allow-minimum. Оркестратору запрети `shell`, `edit`, `execute`.
> Для субагентов — только необходимые `read`/`edit`/`shell` с узким allowlist,
> собранным из команд проекта (Phase A2). Укажи `external_directory` и
> secret-path deny. Shell-правила писать на сегмент команды, без префиксов
> `cd … &&` (каталог — через `workdir`); канонические точки входа разрешать
> точными целями или дословно заменять в промпте — подмена без фиксации
> запрещена (см. permission-model.md §1.1).»

### B4. Назначение моделей

> «Оцени бесплатные модели OpenRouter для каждой роли по tool-use,
> instruction-following, coding, reasoning, context, latency, stability.
> Проверь кандидатов smoke-тестом: модель должна выполнить запрет и корректно
> закончить ход. Выбери primary + fallback. Только бесплатные модели.»

### B5. Handoff и состояние

> «Определи, как передаётся контекст: `.opencode/state/<stage>.md`, формат
> отчёта, кто пишет, кто читает. Оркестратор читает только state и docs,
> не весь репозиторий.»

### B6. Политика ошибок

> «Опиши поведение при `state=error`: retry один раз тем же агентом →
> fallback → отчёт пользователю. Запрети оркестратору делать работу самому.
> Определи retry budget и таймауты.»

### B7. Human gates

> «Определи, какие действия требуют человека: production deploy, секреты,
> destructive-команды, миграции, публикация, force-push. Для каждого —
> механизм: `deny` + `question` или узкий `ask`. Не использовать `ask` для
> высокочастотных инструментов.»

### B8. План валидации

> «Составь static audit и behavioral smoke test. Static: у оркестратора нет
> mutation-прав, у субагентов есть явные permissions, `steps` задан, в
> глобальном конфиге нет ролей проекта, нет мёртвых `cd … &&`-префиксных
> shell-паттернов, и каждая каноническая команда роли из профиля покрыта
> ≥1 allow-правилом (позитивная достижимость). Behavioral: оркестратор делает
> 0 shell/edit/write, запускает ≥1 субагента, заканчивает ход, корректно
> обрабатывает ошибку через fallback; субагент реально выполняет свою
> каноническую команду одной простой строкой (без `cd &&`, `; echo`, пайпов).»

**Выход Phase B:** `.opencode/orchestration-spec.md` по шаблону
`templates/orchestration-spec.md`.

---

## 7. Phase C — Генерация артефактов

Отрендерить шаблоны в файлы проекта:

| Артефакт | Шаблон | Что подставить |
|---|---|---|
| `.opencode/agents/<project>-orchestrator.md` | `templates/agent-orchestrator.md` | Имя проекта, роли, state dir, human gates |
| `.opencode/agents/<project>-<role>.md` | `templates/agent-subagent.md` | Права, `do_not`, acceptance criteria роли |
| `.opencode/opencode.jsonc` | `templates/project-opencode.md` | Secret-пути, базовые permissions |
| `.opencode/state/stage-<N>.md` | Из `orchestration-spec.md` | Inputs, outputs, acceptance |
| `.opencode/orchestration.md` | Сводный документ | Человекочитаемый обзор |
| `.opencode/smoke-test.sh` | `templates/smoke-test.md` | ID ролей, команды, stage names |

### Правила генерации

- Все агенты — **project-local** (`.opencode/agents/`), не глобальные.
- Все права — в frontmatter агентов и/или `.opencode/opencode.jsonc`.
- **Не** создавать `.opencode/permissions.jsonc` — OpenCode его не читает.
- ID ролей — с префиксом проекта: `<project>-orchestrator`, `<project>-verifier`.
- Никаких реальных секретов, ключей, IP, доменов и токенов в артефактах.
- Модели — только бесплатные OpenRouter, выбранные в B4.
- **Перезагрузка обязательна:** запущенный сервер/TUI кэширует определения
  агентов. После генерации/правок выполнить `opencode reload`, сверить
  `opencode debug agents` с файлами и начинать оркестрацию **новой сессией**
  с агентом оркестратора. Живая сессия старый системный промпт не перечитает
  (см. `opencode-v2-facts.md` §6).

---

## 8. Phase D — Валидация

### D1. Static audit

Выполнять **из каталога проекта**:

```bash
opencode debug agents > /tmp/agents.json
python3 - <<'PY'
import json
agents = json.load(open('/tmp/agents.json'))
for a in agents:
    print(a['id'], a.get('mode'), len(a.get('permissions', [])))
PY
```

Проверить:

- оркестратор: `shell: deny`, `edit: deny`, `execute: deny`;
- каждый субагент: явный `permissions` (не наследование allow-all);
- verifier/reviewer/planner: нет `edit` на проектные пути;
- implementer: `edit` только в пределах `write_ownership`;
- секреты: `deny` read/edit + `external_directory: deny`;
- в глобальном конфиге нет ролей проекта;
- **позитивная достижимость shell:** нет мёртвых паттернов с префиксом
  `cd … &&` (паттерн матчится с сегментом, каталог — через `workdir`), и
  каждая каноническая команда роли из профиля покрыта ≥1 allow-правилом.
  Отсутствие запретов без наличия нужных разрешений — не PASS.

### D2. Behavioral smoke test

Запустить `.opencode/smoke-test.sh` (по `templates/smoke-test.md`).

| Тест | Должен пройти |
|---|---|
| 1. Static permission audit | ✓ |
| 2. Orchestrator запускает субагента, 0 mutation tools | ✓ |
| 3. Обрабатывает `<background-result>` на следующем ходу | ✓ |
| 4. Ошибка → retry → fallback → user escalation | ✓ |
| 5. SessionID hygiene (новый агент = новая сессия) | ✓ |
| 6. Write ownership соблюдается | ✓ |
| 7. Human gate вызывает `question` | ✓ |
| 8. Global leak audit: ролей проекта нет в глобальном конфиге | ✓ |
| 9. Positive shell reachability: субагент выполняет свою каноническую команду одной простой строкой (без `cd &&`, `; echo`, пайпов) | ✓ |

### D3. Post-run audit

После любого прогона оркестрации:

```bash
git diff HEAD                    # нет реальных значений и секретов
git log --oneline -1             # нет секретов в сообщении
```

Дополнительно просмотреть `.opencode/state/` на утечки.

---

## 9. Жёсткие инварианты

| Инвариант | Чем обеспечивается |
|---|---|
| У оркестратора **0 mutation permissions** (`shell`, `edit`, `execute`) | `permissions` + static audit |
| **Async protocol**: запустить субагента → завершить ход → обработать результат на следующем | Промпт + `steps` + smoke test |
| **Один писатель на путь** (`write_ownership`) | `orchestration-spec.md` + permissions |
| **Новая роль = новая сессия** (не переиспользовать `sessionID` между агентами) | Промпт + `handoff-and-state.md` |
| **Failure policy**: retry 1× → fallback → user (никогда не делать работу самому) | Спека + промпт |
| **Human gates** для production deploy, секретов, destructive-операций | Спека + permissions |
| **Секреты**: агенты получают имена, не значения | `security-checklist.md` |
| **Naming policy**: только плейсхолдеры в docs/code/examples | `security-checklist.md` + post-run audit |
| **Модели**: рубрика + smoke test, только бесплатные OpenRouter | `model-selection.md` + B4 |
| **Валидация**: behavioral smoke test, а не только конфиг | `smoke-test.md` + Phase D |
| **Project-local**: роли проекта не попадают в глобальный конфиг | Phase 0 + D1 |

---

## 10. Анти-паттерны (кратко)

| Анти-паттерн | Симптом | Исправление |
|---|---|---|
| `edit: deny`, но `shell: ask` | Запись файлов через shell-команды | Оркестратору `shell: deny` |
| Субагент воспринимается как синхронный | `sleep`, polling, повторные запуски | Async protocol + `steps` |
| `sessionID` переиспользуется между ролями | Смешение ролей в одной сессии | Новая роль = новый `subagent` call |
| Оркестратор делает работу сам | Дублирует implementer | `do_not` + mutation deny |
| Нет failure policy | Ошибка провайдера → ступор | retry → fallback → user |
| Модель выбирается по размеру контекста | Плохая дисциплина tool-use | Рубрика: tool-use > context |
| Секреты в примерах | Реальные ключи/адреса в репозитории | Плейсхолдеры + audit |
| Project-роли в глобальном конфиге | Проект зависит от `~/.config/opencode` | Project-local `.opencode/` |
| Валидация только конфига | Нарушения поведения не ловятся | Static + behavioral smoke test |

Подробнее — `references/anti-patterns.md`.

---

## 11. Критерии приёмки самого скилла

Скилл считается готовым, когда:

1. [ ] На проекте с любым стеком (сервис, frontend, serverless, инфраструктура, скрипты)
   он выдаёт `Project Profile` + `Orchestration Spec` без зашитых ролей и команд.
2. [ ] Сгенерированный оркестратор имеет **0 mutation permissions**
   (проверено `opencode debug agents`).
3. [ ] Каждый субагент имеет явные `permissions`.
4. [ ] Оркестратор имеет `steps: 4–6` и следует async-протоколу.
5. [ ] `.opencode/opencode.jsonc` проходит static audit.
6. [ ] Behavioral smoke test проходит: 0 shell/edit/write, ≥1 субагент,
   yield, fallback при ошибке.
7. [ ] В глобальном конфиге нет ролей проекта.
8. [ ] Проверен минимум на четырёх разных проектах: сервис, serverless,
   инфраструктура, набор скриптов.
9. [ ] В ядре скилла нет обязательных названий технологий; они есть только
   в `examples/`.

---

## 12. Быстрый старт

```bash
# 1. Скилл доступен автоматически в сессии OpenCode.
#    Попросите агента: «Загрузи skill subagent-topology и начни Phase 0».

# 2. Phase 0 + A — анализ проекта
#    → .opencode/project-profile.md

# 3. Phase B — дизайн
#    → .opencode/orchestration-spec.md

# 4. Phase C — генерация
#    → .opencode/agents/, .opencode/opencode.jsonc, .opencode/state/

# 5. Phase D — валидация
bash .opencode/smoke-test.sh

# 6. Запуск оркестратора
opencode run --agent <project>-orchestrator "Start"
```

---

## 13. Примеры

Примеры показывают, как один и тот же скилл выводит разные роли для разных стеков.
Это **иллюстрации**, а не шаблоны для копирования:

- `examples/infra-config.md` — инфраструктурный репозиторий;
- `examples/backend-service.md` — backend-сервис;
- `examples/serverless-bot.md` — serverless-бот;
- `examples/local-scripts.md` — набор локальных скриптов.

---

## 14. История версий

| Версия | Дата | Изменения |
|---|---|---|
| 1.0.0 | 2026-12-11 | Первый публичный релиз: технологическая нейтральность, project-analysis, role-derivation, project-local артефакты, global leak audit |

---

**Конец SKILL.md** — детали в `references/`, `templates/` и `examples/`.
