# Changelog

Формат: [Keep a Changelog](https://keepachangelog.com/ru/1.0.0/).
Версионирование: [Semantic Versioning](https://semver.org/lang/ru/).

## [1.1.0] — 2026-12-11

### Added

- Greenfield workflow (`SKILL.md` §3.1): before the skill runs on a project
  that does not exist yet, a spec is formed in dialogue with a regular agent
  (stage −1: goal/users/non-goals, scenarios, constraints, acceptance
  criteria, stack ADR), followed by a minimal scaffold (stage −0.5:
  manifests, task runner, stubs). Phase A then uses the spec and scaffold
  as sources and marks missing commands `unknown`.
- `project-analysis.md`: greenfield source rules for stack, commands, and
  work types.
- New anti-pattern: running the skill before a spec exists, or forming the
  spec inside a generated orchestration.

## [1.0.2] — 2026-12-11

### Fixed

- Running server/TUI caches agent definitions; file edits are invisible until
  `opencode reload` and never apply to an already-started session. Documented
  in `opencode-v2-facts.md` §6; generation flow now mandates reload + a fresh
  orchestrator session.
- Subagent recovery rule: one denied command form does not mean "no shell";
  retry the same check in bare allowlisted form before reporting `blocked`.
  Contract restated at the top of the subagent prompt template.
- Model smoke test gains an exact-form test: the candidate must execute one
  verbatim simple command with `workdir`, no compounds; models that add
  `; echo`/`| head` idioms fail the smoke test for the role.
- New anti-pattern: agent edits not visible to a live session (stale cache).

## [1.0.1] — 2026-12-11

### Fixed

- Shell permission semantics documented: scanner checks every segment of a
  compound command; patterns match segments, not the whole string. Dead
  `cd … && …` prefixed patterns are now explicitly forbidden; use segment
  patterns plus the `workdir` tool parameter.
- Canonical project commands (e.g. task-runner targets) must either be
  allowed with exact targets or replaced literally in role prompts; silent
  substitution is forbidden.
- Subagent prompts now fix the invocation form: one simple command per shell
  call, no `cd &&`, `; echo EXIT`, pipes or redirections; a permission denial
  means `blocked`, never a fabricated PASS.
- Orchestrator prompt: pass commands verbatim, never dictate report
  conclusions or session IDs, and only run in a fresh session created with
  the orchestrator agent (no mid-session agent switch).
- Smoke tests gain a mandatory positive shell reachability test; static audit
  checks for dead `cd`-prefixed patterns and required allows.
- Two new anti-patterns: shell deny-all without a command-form contract, and
  starting the orchestrator by switching agents in an old session.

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
