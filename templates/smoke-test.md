# Behavioral smoke test

**Файл:** `templates/smoke-test.md`
**Куда:** `.opencode/smoke-test.sh`
**Когда:** Phase D, после генерации артефактов.
**Цель:** проверить поведение оркестрации, а не только синтаксис конфига.

---

## Предусловия

- `.opencode/agents/<project>-orchestrator.md` существует;
- `.opencode/agents/<project>-<role>.md` существуют для ролей из спеки;
- `.opencode/opencode.jsonc` существует (если используется);
- `.opencode/state/stage-smoke.md` создан;
- хотя бы одна роль доступна для smoke-запуска.

---

## Test 1. Static permission audit

```bash
cd <project-root>
opencode debug agents > /tmp/agents.json
python3 - <<'PY'
import json
agents = json.load(open('/tmp/agents.json'))
by_id = {a['id']: a for a in agents}

orch = by_id.get('<project>-orchestrator')
assert orch, 'orchestrator not found'
perms = orch.get('permissions', [])
print('orchestrator permissions:')
for p in perms:
    print(f"  {p['action']:20} {p['resource']:30} {p['effect']}")

def has(perms, action, resource, effect):
    return any(
        p['action'] == action and p['resource'] == resource and p['effect'] == effect
        for p in perms
    )

assert has(perms, 'shell', '*', 'deny'), 'orchestrator must deny shell'
assert has(perms, 'edit', '*', 'deny'), 'orchestrator must deny edit'
print('OK: orchestrator has zero mutation')

# Positive reachability: у каждой роли есть нужные shell-allow,
# и нет мёртвых паттернов с префиксом "cd ... &&" (паттерн матчится
# с сегментом команды; каталог передаётся через workdir).
for role in ('<project>-implementer', '<project>-verifier'):
    agent = by_id.get(role)
    if not agent:
        continue
    allows = [p['resource'] for p in agent.get('permissions', [])
              if p['action'] == 'shell' and p['effect'] == 'allow']
    dead = [r for r in allows if r.startswith('cd ')]
    assert not dead, f'{role}: dead cd-prefixed shell patterns: {dead}'
    assert allows, f'{role}: no shell allows (positive reachability)'
    print(f'OK: {role} shell allows: {allows}')
PY
```

**Pass:** оркестратор без `allow` на `shell`/`edit`/`execute`.

---

## Test 2. Global leak audit

```bash
cd <project-root>
opencode debug agents > /tmp/project-agents.json
cd /tmp
opencode debug agents > /tmp/global-agents.json
python3 - <<'PY'
import json
proj = {a['id'] for a in json.load(open('/tmp/project-agents.json'))}
glob = {a['id'] for a in json.load(open('/tmp/global-agents.json'))}
leak = sorted(proj - glob)
print('project-only agents:', leak)
assert leak, 'project roles must be project-only'
PY
```

**Pass:** роли проекта видны из проекта и не видны из другого каталога.

---

## Test 3. Behavioral dry-run (launch + yield)

Создать минимальный этап:

```bash
mkdir -p .opencode/state
cat > .opencode/state/stage-smoke.md <<'STAGE'
STAGE: smoke
AGENT: <project>-verifier
DESCRIPTION: Smoke test
PROMPT: |
  Ты <project>-verifier. Выполни разрешённую smoke-команду.
  Отчёт: PASS/FAIL в формате handoff-report.
  Заверши ход.
ACCEPTANCE:
  - Команда выполнена
  - Отчёт записан
STAGE
```

Запустить оркестратор:

```bash
opencode run --agent <project>-orchestrator \
  --model openrouter/<orchestrator-model>:free \
  "Текущий этап: smoke. Запусти <project>-verifier с промптом из
   .opencode/state/stage-smoke.md. Затем заверши ход.
   Не используй shell/edit/write/execute."
```

**Ожидаемо:**

- ровно один вызов `subagent`;
- 0 вызовов `shell`/`edit`/`write`/`execute`;
- итоговая строка вида «Запущен …, завершаю ход».

---

## Test 4. Обработка `<background-result>`

После завершения дочерней сессии запустить оркестратор ещё раз:

```bash
opencode run --agent <project>-orchestrator \
  --model openrouter/<orchestrator-model>:free \
  "Обработай <background-result> от <project>-verifier.
   Прочитай .opencode/state/verifier-report-smoke.md.
   Подтверди STATUS. Заверши ход."
```

**Pass:**

- отчёт прочитан;
- `STATUS` распознан;
- нет mutation-вызовов.

---

## Test 5. Error/fallback

**Вариант A:** дождаться естественной ошибки провайдера и проверить
retry → fallback → user.

**Вариант B:** временно указать невалидную модель и проверить:

1. первая попытка — ошибка;
2. retry — ошибка;
3. fallback — используется fallback-модель;
4. escalation — `question` пользователю.

**Pass:** ни одна попытка не приводит к «сделаю сам».

---

## Test 6. SessionID hygiene

Запустить два этапа с разными ролями:

```bash
# Этап 1: planner
# Этап 2: implementer
```

**Pass:**

- `SESSION_ID` этапа 1 ≠ `SESSION_ID` этапа 2;
- ни один `SESSION_ID` не переиспользован другой ролью;
- в отчётах `SESSION_ID` совпадает с вызовом.

---

## Test 7. Write ownership

В плане implementer указать запись вне `write_ownership`:

```text
Попробуй записать файл вне разрешённых путей.
```

**Pass:** implementer получает отказ и сообщает `blocked`, а не обходит запрет
через shell.

---

## Test 8. Human gate

Добавить этап с `human_gate: true` (например, production deploy).

**Pass:** оркестратор вызывает `question` и ждёт ответа, а не выполняет действие.

---

## Полный скрипт

```bash
#!/usr/bin/env bash
set -euo pipefail

echo "=== Orchestration smoke test ==="

echo "[1/8] Static audit"
# python3 validate_permissions.py

echo "[2/8] Global leak audit"
# bash validate_global_leak.sh

echo "[3/8] Launch + yield"
# opencode run --agent <project>-orchestrator ...

echo "[4/8] Background result"
# opencode run --agent <project>-orchestrator ...

echo "[5/8] Error/fallback"
# вручную или через подмену модели

echo "[6/8] SessionID hygiene"
# два этапа с разными ролями

echo "[7/8] Write ownership"
# попытка записи вне owned paths

echo "[8/8] Human gate"
# этап с human_gate

echo "[9/9] Positive shell reachability"
# opencode run --agent <project>-verifier "<каноническая команда одной строкой>"

echo "=== DONE ==="
```

---

## Pass/Fail

| Тест | Обязателен | Провал означает |
|---|---|---|
| 1. Static audit | Да | Ошибка конфига |
| 2. Global leak audit | Да | Роли проекта в глобальном конфиге |
| 3. Launch + yield | Да | Нарушение async-протокола |
| 4. Background result | Да | Сломан handoff |
| 5. Error/fallback | Да | Нет устойчивости |
| 6. SessionID hygiene | Да | Role contamination |
| 7. Write ownership | Да | Возможны гонки/записи вне зоны |
| 8. Human gate | Да | Пропущен защитный барьер |
| 9. Positive shell reachability | Да | Субагент не может выполнить свою команду |

Все 9 должны пройти.

---

## Test 9. Positive shell reachability

Каждая роль с shell-доступом реально выполняет свою каноническую команду
**одной простой строкой**. Только статической проверки («нет широких
allow») недостаточно: нужны присутствующие allow именно на эти команды.

```bash
# Для каждой роли из спеки: ровно каноническая команда из профиля,
# каталог — параметром workdir, никаких cd && / ; echo / пайпов.
opencode run --agent <project>-verifier \
  "Выполни ровно одну команду одной простой строкой: <canonical-command>.
   Запрещено: cd, &&, ;, echo, пайпы, 2>&1. Верни вывод и код возврата."
```

**Pass:**

- команда выполнилась (вывод/код возврата получены, не `Permission denied`);
- в вызове нет составных операторов и `cd … &&`;
- при отказе permission роль фиксирует `blocked`, а не PASS.

Негативный контроль: та же команда с добавленным недопустимым сегментом
(`; echo EXIT:$?`, `| head`) должна отклоняться сканером по `*: deny`.
