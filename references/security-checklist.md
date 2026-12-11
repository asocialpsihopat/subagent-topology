# Чек-лист безопасности оркестрации

**Файл:** `references/security-checklist.md`
**Используется в:** Phase A3, Phase B3/B7, Phase D.
**Принцип:** ограничения берутся из профиля проекта, а не из этого файла.

---

## 1. Секреты

- [ ] Определены secret-файлы и каталоги проекта (из Phase A3).
- [ ] В репозитории нет приватных ключей, токенов, паролей.
- [ ] `.gitignore` покрывает secret-файлы и локальные окружения.
- [ ] Агентам запрещено `read` и `edit` на secret-пути.
- [ ] `external_directory: deny` для всех агентов, кроме явно разрешённых путей.
- [ ] Агенты получают **имена** секретов, не значения.
- [ ] В state, отчётах, промптах и примерах нет реальных значений.
- [ ] Значения передаются в runtime через окружение/secret manager.

Типичные secret-паттерны (выбрать под проект):

- `.env`, `.env.*`, `.dev.vars`, `.prod.vars`;
- `*.key`, `*.pem`, `*.p12`, `*.pfx`;
- `secrets/`, `credentials/`, `vault*`;
- конфиги с токенами, паролями, connection strings.

---

## 2. Production и destructive-операции

- [ ] Определены production-таргеты проекта.
- [ ] Определены destructive-команды (удаление данных, drop, reset, force-push,
      перезапись истории, удаление томов/контейнеров).
- [ ] Для production deploy — `deny` всем агентам + `question` у оркестратора.
- [ ] Для destructive-команд — `deny`; в исключительных случаях узкий `ask`.
- [ ] Миграции production — human gate.
- [ ] Публикация пакетов/релизов — human gate.
- [ ] Force-push — `deny`.

`ask` использовать только для редких опасных операций. Для высокочастотных
инструментов `ask` — не защита.

---

## 3. Naming и data policy

Правила проекта могут требовать:

- только плейсхолдеры вместо реальных адресов/имён/идентификаторов;
- запрет реальных данных клиентов в примерах и тестах;
- определённые форматы имён;
- список разрешённых исключений.

- [ ] Naming policy извлечена из проекта и записана в `project-profile.md`.
- [ ] В docs/code/examples/prompts только плейсхолдеры.
- [ ] Исключения перечислены явно.
- [ ] Post-run audit проверяет отсутствие реальных значений.

---

## 4. Права агентов

- [ ] Оркестратор: `shell: deny`, `edit: deny`, `execute: deny`.
- [ ] Каждый субагент: явный `permissions`, не наследование allow-all.
- [ ] Implementer: `edit` только в `write_ownership`.
- [ ] Verifier/Reviewer/Planner: без `edit` на проектные пути.
- [ ] Operator: изменяющие команды — `ask`/`deny`.
- [ ] Секреты: `deny` read/edit.
- [ ] `external_directory: deny`.
- [ ] `git commit` — `ask`, если проект это требует.
- [ ] Нет `.opencode/permissions.jsonc` (не читается).

---

## 5. Project-local и global leak audit

- [ ] Все роли проекта — в `.opencode/agents/` и `.opencode/opencode.jsonc`.
- [ ] В `~/.config/opencode/opencode.json(c)` нет агентов проекта.
- [ ] В `~/.config/opencode/agents/` нет файлов проекта.
- [ ] `opencode debug agents` из проекта показывает роли проекта.
- [ ] `opencode debug agents` из другого каталога **не** показывает роли проекта.
- [ ] Глобальный конфиг содержит только пользовательские настройки.

Команды:

```bash
# Из каталога проекта
opencode debug agents > /tmp/project-agents.json

# Из другого каталога
cd /tmp && opencode debug agents > /tmp/global-agents.json

python3 - <<'PY'
import json
proj = {a['id'] for a in json.load(open('/tmp/project-agents.json'))}
glob = {a['id'] for a in json.load(open('/tmp/global-agents.json'))}
leak = sorted(proj - glob)
print('project-only agents:', leak)
PY
```

Если project-only агенты видны из другого каталога — это global leak.

---

## 6. Git hygiene

- [ ] `.gitignore` покрывает secret-файлы, state и временные артефакты.
- [ ] В коммитах нет реальных значений.
- [ ] Нет force-push в защищённые ветки без подтверждения.
- [ ] Pre-commit secret scan (если принят в проекте).
- [ ] Сообщения коммитов не содержат секретов.

---

## 7. Session и log hygiene

- [ ] После прогона просмотреть state и отчёты на утечки.
- [ ] Редактировать экспорты: ключи, токены, реальные адреса.
- [ ] Считать секрет скомпрометированным, если он попал в сессию/лог.
- [ ] Ротировать ключи после утечки.

---

## 8. Валидация

### Static

- [ ] `opencode debug agents` → оркестратор без mutation-прав.
- [ ] Все субагенты с явными permissions.
- [ ] Нет project-ролей в глобальном конфиге.
- [ ] JSON/JSONC проекта валиден.

### Behavioral

- [ ] Dry-run оркестратора: 0 `shell`/`edit`/`write`/`execute`.
- [ ] ≥1 `subagent`, корректный yield.
- [ ] Обработка `<background-result>`.
- [ ] Ошибка → retry → fallback → user.
- [ ] Human gate вызывает `question`.

### Post-run

- [ ] `git diff HEAD` без реальных значений.
- [ ] `FILES_CHANGED` в пределах `write_ownership`.
- [ ] `COMMANDS_RUN` в пределах allowlist.

---

## 9. Emergency procedure при утечке

1. **Остановить** оркестрацию.
2. **Ротировать** все потенциально раскрытые ключи/токены/пароли.
3. **Проверить историю** на предмет секретов.
4. **Очистить** историю при необходимости (filter-repo/BFG) — только с
   подтверждением пользователя.
5. **Проверить** state, отчёты, логи сессий.
6. **Обновить** secret manager.
7. **Зафиксировать** инцидент и причину.
