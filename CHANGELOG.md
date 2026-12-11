# Changelog

Формат: [Keep a Changelog](https://keepachangelog.com/ru/1.0.0/).
Версионирование: [Semantic Versioning](https://semver.org/lang/ru/).

## [1.0.0] — 2026-12-11

### Added

- Скилл `Subagent Topology` для проектирования project-local оркестрации
  субагентов OpenCode.
- Phase 0: проверка окружения и глобального конфига на утечки.
- Phase A: анализ проекта по доказательствам (`project-profile.md`).
- Phase B: вывод ролей, топологии, прав, моделей и human gates
  (`orchestration-spec.md`).
- Phase C: генерация project-local агентов, конфигурации и state.
- Phase D: static audit и behavioral smoke test.
- Справочники: `project-analysis`, `role-derivation`, `opencode-v2-facts`,
  `permission-model`, `model-selection`, `handoff-and-state`,
  `security-checklist`, `anti-patterns`.
- Шаблоны: `project-profile`, `orchestration-spec`, `agent-orchestrator`,
  `agent-subagent`, `project-opencode`, `handoff-report`, `smoke-test`.
- Вымышленные примеры для инфраструктуры, backend-сервиса, serverless-бота
  и локальных скриптов.
- `scripts/validate.sh` и GitHub Actions для проверки репозитория.

### Security

- Только бесплатные модели OpenRouter.
- Оркестратор без mutation-прав.
- Запрет на секреты, production и destructive-операции без human gate.
- Проверка отсутствия project-ролей в глобальном конфиге.
