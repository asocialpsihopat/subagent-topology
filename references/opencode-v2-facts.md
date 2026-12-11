# OpenCode v2 — факты для оркестрации

**Файл:** `references/opencode-v2-facts.md`
**Проверено на:** OpenCode v2.5.1
**Источники:** официальная документация OpenCode, `opencode debug agents`,
`opencode debug config`, `opencode --help`.

---

## 1. Модель выполнения субагентов

- Субагенты **всегда выполняются в фоне**.
- Инструмент `subagent` возвращает управление сразу и создаёт дочернюю сессию.
- Родитель получает `<background-result kind="subagent" ...>`, когда дочерняя
  сессия завершилась или снова стала idle.
- Родитель **не ждёт**: он завершает ход, а результат обрабатывает на следующем.
- Никаких `sleep`, polling, `cat`/`ls` для проверки результата.
- `experimental.subagent_depth` по умолчанию `1` — субагент не может запускать
  своих субагентов. `2` включает один уровень иерархии.
- Через `subagent` можно запускать только агентов с `mode: subagent` или `mode: all`.

---

## 2. Права (permissions)

### 2.1. Действия

| Action | Что покрывает |
|---|---|
| `shell` | Команды оболочки |
| `edit` | `edit`, `write`, `patch` |
| `subagent` | Запуск дочерних агентов (resource = agent ID) |
| `read`, `glob`, `grep` | Локальные чтение/поиск |
| `webfetch`, `websearch` | Веб-инструменты |
| `skill` | Загрузка skills |
| `question` | Вопрос пользователю |
| `execute` | Code Mode |
| `external_directory` | Пути вне рабочего каталога/worktree |

### 2.2. Сопоставление

- **Последнее совпавшее правило побеждает.**
- Порядок: глобальные правила → правила агента (добавляются после).
- `*` — любые символы, включая `/`; `?` — один символ; иначе литерал.
- `shell` resource — строка команды, которую видит сканер.
- `shell: ask` на высокочастотном инструменте — это шторм подтверждений, а не
  безопасность. Для защиты использовать `deny`.

### 2.3. Базовая политика

Каждый агент стартует с базовой политикой, которая обычно разрешает всё.
Поэтому для ограничения роли нужно начинать с явного `deny`:

```jsonc
{ "action": "*", "resource": "*", "effect": "deny" }
```

И только затем добавлять `allow` на конкретные действия/ресурсы.

### 2.4. `shell` умеет писать файлы

`cat > file`, `sed -i`, `tee`, `git commit` идут через `shell`.
Запрет `edit` **не блокирует** запись через `shell`.
Оркестратору нужен `shell: deny` (или очень узкий allowlist).

---

## 3. Конфигурация агентов

### 3.1. Где определяются агенты

| Место | Область |
|---|---|
| `~/.config/opencode/agents/<name>.md` | Глобально, все проекты |
| `.opencode/agents/<name>.md` | Project-local |
| `~/.config/opencode/opencode.json(c)` → `agents` | Глобально |
| `<project>/opencode.json(c)` → `agents` | Project-local |
| `<project>/.opencode/opencode.json(c)` → `agents` | Project-local, перекрывает direct-конфиг |

OpenCode ищет `.opencode` от текущего каталога до корня файловой системы.
Вложенный путь становится частью ID: `.opencode/agents/team/reviewer.md` →
`team/reviewer`. Поле `name` в frontmatter переопределяет ID.

**Важно:** отдельный файл `.opencode/permissions.jsonc` **не читается**.
Права должны быть в `opencode.json(c)` или во frontmatter агента.

### 3.2. Frontmatter Markdown-агента

```yaml
---
description: "Краткое описание для выбора агентом"
mode: subagent | primary | all
model: "provider/model#variant"   # опционально
steps: 8                          # опционально
hidden: false                     # видимость, не безопасность
color: "#ff6b6b"
name: "explicit-id"               # опционально, переопределяет ID из пути
permissions:
  - { action: "*", resource: "*", effect: deny }
  - { action: "read", resource: "src/**", effect: allow }
---
Тело файла = system prompt.
```

### 3.3. Слияние

- Скалярные значения: позднее заменяет раннее.
- `request`: map-ключи сливаются.
- `permissions`: правила **добавляются** (глобальные первыми, затем агентские).
- Project `.opencode` перекрывает direct-конфиг проекта, который перекрывает глобальный.
- `agents.<id>` в `opencode.json(c)` сливается с `.opencode/agents/<id>.md` при
  совпадении ID.

### 3.4. `steps`

`steps` ограничивает число шагов модели. На последнем шаге инструменты убираются,
и модель просят подвести итог. Для оркестратора `steps: 4–6` помогает соблюдать
async-протокол.

---

## 4. Сессии и контекст

- Модель сессии и агент — разные сущности. Смена агента не меняет модель сессии.
- Каждый агент использует свою `model`, если она задана.
- Субагенты работают в отдельных дочерних сессиях с чистым контекстом.
- Передача контекста между сессиями — только через файлы (например,
  `.opencode/state/`) и текстовые отчёты.
- `sessionID` в вызове `subagent` продолжает **ту же** дочернюю сессию.
  Переиспользование `sessionID` для другой роли смешивает роли.
- Новая роль = новый вызов `subagent` = новая сессия.

---

## 5. Приоритет конфигурации

1. Системный конфиг (`/etc/opencode/opencode.json`).
2. Глобальный (`~/.config/opencode/opencode.json(c)`).
3. Direct-конфиг проекта (`<project>/opencode.json(c)`).
4. Project `.opencode` (`<project>/.opencode/opencode.json(c)`).

`.opencode`-конфиги перекрывают direct-конфиги. Агенты в `.opencode/agents/`
сливаются по тем же правилам.

**Следствие:** глобальный конфиг должен содержать только пользовательские
настройки (провайдеры, модели, плагины, общие предпочтения). Роли конкретного
проекта — только в проекте.

---

## 6. Перезагрузка конфига

- Изменения конфига применяются без перезапуска.
- `opencode reload` перезагружает конфигурацию.
- `opencode debug agents` показывает эффективные агенты и их права.
- `opencode debug config` показывает источники конфигурации.
- `opencode debug paths` показывает глобальные пути.

---

## 7. Инструменты и их permission actions

| Инструмент | Action | Resource |
|---|---|---|
| read | `read` | нормализованный путь |
| glob | `glob` | паттерн |
| grep | `grep` | регулярное выражение |
| edit/write/patch | `edit` | целевой путь |
| shell | `shell` | строка команды |
| subagent | `subagent` | ID агента |
| skill | `skill` | ID skill |
| question | `question` | `"*"` |
| webfetch | `webfetch` | URL |
| websearch | `websearch` | запрос |
| generate_image | `generate_image` | `provider/model#variant` |
| execute | `execute` | `"*"` |
| mcp_* | `<server>_<tool>` | `"*"` |

---

## 8. Команды проверки

```bash
opencode --version                 # версия
opencode models                    # доступные модели
opencode debug agents              # эффективные агенты + permissions (JSON)
opencode debug config              # источники конфигурации
opencode debug paths               # глобальные пути
opencode run --agent <agent> "..." # запуск конкретного агента
opencode reload                    # перезагрузить конфиг
```

Проверка JSON-конфига проекта:

```bash
python3 -c "import json; json.load(open('.opencode/opencode.json')); print('OK')"
```

Для `.jsonc` с комментариями использовать JSONC-парсер или `opencode debug config`.

---

## 9. Частые ошибки (не повторять)

| Ошибка | Причина | Исправление |
|---|---|---|
| `edit: deny`, но `shell: ask` → запись через shell | `shell` обходит `edit` | `shell: deny` для оркестратора |
| Субагент считается синхронным → polling | Неверная модель | launch → end turn → `<background-result>` |
| `sessionID` переиспользуется между ролями | `sessionID` продолжает ту же сессию | новая роль = новый вызов |
| Оркестратор пишет файлы | Нет mutation deny и write ownership | `edit/shell: deny`, правила `do_not` |
| Ошибка провайдера → ступор | Нет failure policy | retry 1× → fallback → user |
| Права лежат в `.opencode/permissions.jsonc` | Файл не читается | `opencode.jsonc` или frontmatter |
| Project-роли в глобальном конфиге | Настройка «на все проекты» | перенести в `.opencode/` проекта |
| Валидация только по конфигу | Поведение не проверено | behavioral smoke test |
