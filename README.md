# Subagent Topology

Скилл для **OpenCode**, который проектирует оркестрацию субагентов под
конкретный проект: анализирует стек и риски, выводит роли из типов работ,
назначает минимальные права и бесплатные модели, описывает handoff и проверяет
поведение.

Это не готовый набор агентов и не runtime-паттерн. Это **генератор топологии**:
он создаёт project-local агентов, их права и спецификацию этапов.

---

## Зачем

Большинство наборов субагентов фиксированы: одни и те же роли и права для всех
проектов. Но инфраструктурный репозиторий, backend-сервис и набор локальных
скриптов требуют разных ролей, разных проверок и разных human gates.

Subagent Topology:

1. Собирает факты о проекте по доказательствам, а не по догадкам.
2. Выводит роли из инвентаризации работ.
3. Строит топологию: `single`, `pipeline`, `parallel` или `hierarchical`.
4. Назначает права по принципу `deny-all → allow-minimum`.
5. Подбирает бесплатные модели OpenRouter по рубрике, а не по размеру контекста.
6. Генерирует только project-local артефакты в `.opencode/`.
7. Проверяет поведение, а не только синтаксис конфига.

---

## Требования

- OpenCode **v2.5+**.
- Python 3.10+ для вспомогательных проверок в шаблонах.
- Модели — только бесплатные OpenRouter (`:free`).

Скилл не требует конкретного языка, фреймворка или облака.

---

## Установка

Глобально:

```bash
git clone https://github.com/asocialpsihopat/subagent-topology.git \
  ~/.config/opencode/skills/subagent-topology
```

В проект:

```bash
git clone https://github.com/asocialpsihopat/subagent-topology.git \
  .opencode/skills/subagent-topology
```

OpenCode сам находит `SKILL.md` в стандартном каталоге скиллов. Дополнительная
регистрация не нужна.

---

## Новый проект без ТЗ (greenfield)

Скилл работает по доказательствам в файлах существующего проекта. Если проекта
ещё нет, перед ним обязательны два подготовительных этапа обычным агентом
(не оркестратором):

1. **Формирование ТЗ в диалоге** — цель, пользователи и non-goals, ключевые
   сценарии, ограничения, проверяемые критерии приёмки, решение по стеку
   (ADR). Результат — файл ТЗ, утверждённый человеком.
2. **Scaffold** — минимальный каркас: манифесты, task runner, структура,
   lint/test-заглушки, `AGENTS.md`.

После этого запуск обычный: Phase 0/A/B/C/D, где источниками профиля являются
ТЗ и scaffold, а отсутствующие команды помечаются `unknown`. Подробнее —
`SKILL.md` §3.1.

---

## Быстрый старт

В сессии OpenCode:

```text
Загрузи skill subagent-topology и начни Phase 0.
```

Дальше скилл проходит четыре фазы:

| Фаза | Результат |
|---|---|
| **0. Контекст** | Проверка окружения и глобального конфига на утечки |
| **A. Анализ** | `.opencode/project-profile.md` |
| **B. Дизайн** | `.opencode/orchestration-spec.md` |
| **C. Генерация** | `.opencode/agents/`, `.opencode/opencode.jsonc`, `.opencode/state/` |
| **D. Валидация** | Static audit + behavioral smoke test |

Запуск сгенерированного оркестратора:

```bash
opencode run --agent <project>-orchestrator "Start"
```

---

## Что генерируется

```text
<project>/
└── .opencode/
    ├── project-profile.md
    ├── orchestration-spec.md
    ├── opencode.jsonc
    ├── smoke-test.sh
    ├── agents/
    │   ├── <project>-orchestrator.md
    │   └── <project>-<role>.md
    └── state/
        ├── stage-<id>.md
        └── <role>-report-<id>.md
```

---

## Ключевые инварианты

- **Оркестратор не мутирует**: `shell: deny`, `edit: deny`, `execute: deny`.
- **Async-протокол**: запустить субагента → завершить ход → обработать
  `<background-result>` на следующем ходу.
- **Один писатель на путь**: `write_ownership` в спецификации.
- **Новая роль = новая сессия**: `sessionID` не переиспользуется между ролями.
- **Failure policy**: retry 1× → fallback-модель → эскалация пользователю.
- **Human gates** для production, секретов и destructive-операций.
- **Project-local**: роли проекта не попадают в глобальный конфиг.
- **Проверка поведением**: без smoke test оркестрация не считается готовой.

---

## Политика моделей

- Только бесплатные модели OpenRouter.
- Оценка по tool-use, instruction-following, coding, reasoning, context,
  latency и stability.
- Tool-use и instruction-following важнее размера контекста.
- Перед назначением — smoke test: модель должна соблюдать запрет и корректно
  завершать ход.
- Для каждой роли — primary и fallback.

---

## Структура репозитория

```text
subagent-topology/
├── SKILL.md
├── README.md
├── LICENSE
├── CHANGELOG.md
├── .gitignore
├── .github/workflows/validate.yml
├── scripts/validate.sh
├── references/
│   ├── project-analysis.md
│   ├── role-derivation.md
│   ├── opencode-v2-facts.md
│   ├── permission-model.md
│   ├── model-selection.md
│   ├── handoff-and-state.md
│   ├── security-checklist.md
│   └── anti-patterns.md
├── templates/
│   ├── project-profile.md
│   ├── orchestration-spec.md
│   ├── agent-orchestrator.md
│   ├── agent-subagent.md
│   ├── project-opencode.md
│   ├── handoff-report.md
│   └── smoke-test.md
└── examples/
    ├── README.md
    ├── infra-config.md
    ├── backend-service.md
    ├── serverless-bot.md
    └── local-scripts.md
```

---

## Валидация

Локально:

```bash
bash scripts/validate.sh
```

Проверяется:

- frontmatter `SKILL.md`;
- существование всех внутренних ссылок;
- баланс code fences в Markdown;
- отсутствие реальных названий проектов и персональных данных;
- валидность JSONC-шаблона;
- отсутствие устаревших имён файлов.

CI запускает тот же скрипт на каждый push и pull request.

---

## Примеры

Проекты в `examples/` вымышлены. Они показывают, что один и тот же скилл даёт
разные роли и разные human gates для разных типов проектов:

- инфраструктурный репозиторий;
- backend-сервис;
- serverless-бот;
- набор локальных скриптов.

Это иллюстрации, а не шаблоны для копирования.

---

## Ограничения

- Скилл написан на русском языке с английскими техническими терминами.
- Он проектирует конфигурацию, но не заменяет ручную проверку безопасности
  проекта.
- Поведенческий smoke test требует запуска OpenCode и доступа к моделям.
- Human gates остаются ответственностью пользователя.

---

## Лицензия

MIT. См. [LICENSE](LICENSE).
