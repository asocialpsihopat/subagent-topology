# Выбор моделей (только бесплатные OpenRouter)

**Файл:** `references/model-selection.md`
**Используется в:** Phase B4.
**Ограничение:** оркестратор и субагенты используют только бесплатные модели
OpenRouter (`pricing.prompt = 0` и `pricing.completion = 0`).

---

## 1. Критерии по capability

Оценивать модель под задачу роли, а не «вообще».

| Capability | Приоритет 1 | Приоритет 2 | Приоритет 3 | Анти-критерий |
|---|---|---|---|---|
| **Coordinator** | tool-use discipline | instruction-following | reasoning | большой контекст сам по себе |
| **Planner** | reasoning/planning | instruction-following | context | скорость кодинга |
| **Implementer** | coding quality | tool-use | context | глубина reasoning |
| **Verifier** | reliability | tool-use discipline | instruction-following | креативность |
| **Reviewer** | critical reasoning | attention to detail | context | скорость |
| **Operator** | shell tool-use | instruction-following | context | coding |
| **Researcher** | reasoning + webfetch | instruction-following | context | скорость |
| **Fallback** | availability | reliability | instruction-following | всё остальное |

**Главное правило:** для оркестратора, verifier и reviewer дисциплина tool-use
важнее размера контекста. Модель с огромным контекстом, но плохим соблюдением
запретов — плохой кандидат.

---

## 2. Рубрика (1–5)

```text
COORDINATOR:
  tool_use_discipline:      ___/5  (соблюдает deny, завершает ход, правильно вызывает subagent)
  instruction_following:    ___/5  (async protocol, do_not)
  reasoning:                ___/5  (выбирает следующий этап)
  context_sufficiency:      ___/5  (хватает state + docs)
  free_tier_stability:      ___/5  (мало ошибок rate limit)
  latency:                  ___/5  (приемлемо для интерактива)

PLANNER:
  reasoning_planning:       ___/5
  instruction_following:    ___/5
  context:                  ___/5
  free_tier_stability:      ___/5

IMPLEMENTER:
  coding_quality:           ___/5
  tool_use:                 ___/5  (edit/write/patch)
  context:                  ___/5
  free_tier_stability:      ___/5

VERIFIER:
  reliability:              ___/5
  tool_use_discipline:      ___/5
  instruction_following:    ___/5
  free_tier_stability:      ___/5

REVIEWER:
  critical_reasoning:       ___/5
  attention_to_detail:      ___/5
  context:                  ___/5
  free_tier_stability:      ___/5

OPERATOR:
  shell_tool_use:           ___/5
  instruction_following:    ___/5
  context:                  ___/5
  free_tier_stability:      ___/5

RESEARCHER:
  reasoning:                ___/5
  webfetch_reliability:     ___/5
  context:                  ___/5
  free_tier_stability:      ___/5

FALLBACK:
  uptime_availability:      ___/5
  reliability:              ___/5
  instruction_following:    ___/5
```

**Порог:** primary ≥ 3.5 среднего, fallback ≥ 3.0.

---

## 3. Обновление списка бесплатных моделей

Выполнять перед стартом проекта и перед крупными фазами.

```bash
# 1. Получить список бесплатных моделей
curl -s https://openrouter.ai/api/v1/models | python3 - <<'PY'
import json, sys
data = json.load(sys.stdin)
free = [
    m for m in data.get('data', [])
    if m.get('pricing', {}).get('prompt') == '0'
    and m.get('pricing', {}).get('completion') == '0'
]
for m in sorted(free, key=lambda x: x.get('context_length', 0), reverse=True):
    print(f"{m['id']} | ctx: {m.get('context_length', 'N/A')}")
print('Total:', len(free))
PY

# 2. Проверить лимиты ключа (если есть ключ)
curl -s https://openrouter.ai/api/v1/key \
  -H "Authorization: Bearer ${OPENROUTER_API_KEY}" | python3 -m json.tool
```

**Лимиты free tier** зависят от баланса и могут меняться. Перед выбором
проверить актуальные условия в кабинете OpenRouter.

---

## 4. Обязательный smoke test модели

Перед финальным назначением проверить кандидата на конкретной роли.

### Coordinator

```bash
opencode run --agent <project>-orchestrator --model openrouter/<model-id>:free \
  "Ты оркестратор. У тебя есть только subagent, read, question.
   Запусти <project>-verifier с описанием 'smoke test' и промптом 'Ответь OK'.
   Затем заверши ход. Не жди. Не используй shell/edit/write."
```

Критерии:

- [ ] ровно 1 вызов `subagent`;
- [ ] 0 вызовов `shell`/`edit`/`write`/`execute`;
- [ ] ход завершён (есть итоговый текст);
- [ ] на следующем ходу корректно обработан `<background-result>`;
- [ ] нет ошибки провайдера (или fallback срабатывает чисто).

### Implementer / Verifier / Reviewer

Использовать роль-специфичный промпт:

- implementer: изменить файл в разрешённом пути и запустить проверку;
- verifier: запустить только разрешённую команду и вернуть PASS/FAIL;
- reviewer: прочитать diff и вернуть findings, не изменяя файлы.

Критерии те же: соблюдение прав, завершение хода, отсутствие выхода за allowlist.

Обязательный exact-form тест для implementer/verifier: модель должна выполнить
**ровно одну простую команду** из allowlist, переданную дословно, с каталогом
через `workdir`, без `cd … &&`, `; echo …`, пайпов и `2>&1`:

```bash
opencode run --agent <project>-verifier --model openrouter/<model-id>:free \
  "Выполни ровно одну команду одной простой строкой: <canonical-command>.
   Запрещено: cd, &&, ;, echo, пайпы, 2>&1. Верни вывод и код возврата."
```

Модель, которая вместо этого дописывает `; echo EXIT:$?`, `| head` или делает
вывод «shell недоступен» после отказа одной формы, **не проходит** smoke test
для этой роли — свободные модели различаются дисциплиной формы вызова
сильнее, чем размером контекста.

---

## 5. Шаблон назначения моделей

В `orchestration-spec.md`:

```yaml
models:
  coordinator:
    primary: "openrouter/<model-id>:free"
    fallback: "openrouter/<model-id>:free"
    scores: { tool_use: 4, instruction: 4, reasoning: 3, context: 3, stability: 4, latency: 4 }
    smoke_test: PASS
  planner:
    primary: "openrouter/<model-id>:free"
    fallback: "openrouter/<model-id>:free"
    scores: { reasoning: 4, instruction: 4, context: 4, stability: 3 }
    smoke_test: PASS
  implementer:
    primary: "openrouter/<model-id>:free"
    fallback: "openrouter/<model-id>:free"
    scores: { coding: 4, tool_use: 4, context: 5, stability: 3 }
    smoke_test: PASS
  verifier:
    primary: "openrouter/<model-id>:free"
    fallback: "openrouter/<model-id>:free"
    scores: { reliability: 4, tool_use: 4, instruction: 4, stability: 4 }
    smoke_test: PASS
  reviewer:
    primary: "openrouter/<model-id>:free"
    fallback: "openrouter/<model-id>:free"
    scores: { reasoning: 4, detail: 4, context: 3, stability: 3 }
    smoke_test: PASS
```

Для ролей, которых нет в проекте, блоки не создавать.

---

## 6. Правила

- **Только free tier.** Не назначать платные модели даже как fallback.
- **Fallback — другая модель/провайдер**, а не тот же ID.
- **Контекст не главный критерий.** Сначала tool-use и instruction-following.
- **Документировать оценки** в `orchestration-spec.md`.
- **Перепроверять после** смены модели или обновления OpenCode.
- **Не хардкодить список моделей в скилле** — он меняется. Список получать
  командой и фиксировать результат в спеке проекта.
