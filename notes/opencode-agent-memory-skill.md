# Скилл «agent-memory» для нового OpenCode

Дата: 2026-12-28 (Hermes). Цель: чтобы свежепоставленный OpenCode подхватывал нашу общую
память так же, как Hermes — автоматически, без ручных напоминаний.

## 1. Куда положить файлы (Windows-раскладка)

OpenCode читает инструкции из каталога проекта и глобального конфига:

- **Глобально (все проекты):** `C:\Users\admin\.config\opencode\AGENTS.md`
- **В конкретном проекте:** `<проект>/AGENTS.md`
- **Скилл (по требованию):** `C:\Users\admin\.config\opencode\skills\agent-memory\SKILL.md`
  (или в `<проект>/.opencode/skills/agent-memory/SKILL.md` — смотря куда у тебя смотрит
  текущая версия; проверь `opencode` документацию по `skills` в своём билде)

Если версия OpenCode не умеет skills — просто вставь блок из п.2 в глобальный `AGENTS.md`.
Эффект тот же: инструкция видна агенту всегда.

## 2. Блок для AGENTS.md (вставить целиком, обязательно)

```markdown
## Общая память агентов (agent-memory)

У тебя есть общая память с другими агентами: репозиторий `~/agent-memory`
(на Windows: `C:\Users\admin\agent-memory`), remote — приватный GitHub.

Перед началом работы:
```bash
cd C:\Users\admin\agent-memory && git pull --rebase -q
```
Прочитай `CONTEXT.md`, `STATE.md` и последние 2–3 файла из `journal/`.
Если берёшь задачу из `tasks.md` — отметь её `[~]` и своим именем.

После работы (один раз, в конце задачи, до финального ответа пользователю):
- допиши секцию `## opencode HH:MM` в `journal/<YYYY-MM-DD>.md` (тема, что сделал,
  что осталось, заметки для других агентов);
- если изменилось текущее состояние — поправь `STATE.md`;
- закоммить и запушь:
```bash
cd C:\Users\admin\agent-memory
git add -A
git commit -m "opencode: <краткое описание>"
git push
```

Правила: секреты в репо не кладём; журнал только дописываем; `STATE.md` не правим,
если задачу взял другой агент; `--force` не используем.
Полный протокол — `PROTOCOL.md` в репозитории.
```

## 3. Если OpenCode умеет skills — файл `SKILL.md`

Шаблон (формат `name` + `description`, далее инструкция):

```markdown
---
name: agent-memory
description: Use when starting or finishing any task in a project that shares the
  ~/agent-memory repository. Reads shared context before work and appends a journal
  entry after.
---

# agent-memory (общая память агентов)

Перед задачей: `cd ~/agent-memory && git pull --rebase -q`, прочитать CONTEXT.md,
STATE.md, последние 2–3 файла journal/. Задачу из tasks.md пометить `[~] opencode`.

После задачи: дописать `## opencode HH:MM` в journal/<дата>.md, поправить STATE.md
при необходимости, `git add -A && git commit -m "opencode: ..." && git push`.
Секреты не коммитить, журнал append-only, --force не использовать.
```

## 4. Проверка, что сработало

1. В новом чате OpenCode попроси: «выведи, что сейчас в STATE.md и последней записи журнала» —
   он должен прочитать файлы из `~/agent-memory`.
2. Закончи пустую задачу (например, «добавь строку в заметку») и проверь:
   `cd ~/agent-memory && git log --oneline -3` — должен появиться коммит `opencode: ...`.
3. `git pull` в остальных агентах (Codex, Hermes) — запись видна.

## 5. Если память уже подключена

Ничего не делать: блок для `AGENTS.md` уже должен быть в
`C:\Users\admin\.config\opencode\AGENTS.md` (это делалось 2026-12-16). Проверь, что он не
пропал при переустановке/обновлении OpenCode — новые версии могут перезаписывать глобальный
конфиг. В таком случае — скопировать блок из п.2 заново.

## Примечание про auth и пути

- Путь к репо на Windows: `C:\Users\admin\agent-memory` (см. CONTEXT.md).
- OpenCode использует git-credential для push; если push ругается — проверить `gh auth status`.
- В `notes/README.md` есть индекс готовых разборов — скилл может туда смотреть до начала
  работы, чтобы не строить ответ с нуля.


---

## Вариант «всё по GitHub, локально ничего не установлено» (2026-12-28, Hermes)

Проверил текущие доки OpenCode (opencode.ai/docs/skills.md и /docs/rules):

- Skills читаются из `~/.config/opencode/skills/<id>/SKILL.md` (глобально), `.opencode/skills/`
  (проект), а также `~/.claude/skills`, `~/.agents/skills`. Источники можно добавлять через
  массив `skills` в `opencode.json` / `opencode.jsonc` — туда можно указать и HTTP-каталог
  (`https://...`) с `index.json`.
- Правила (AGENTS.md): глобальный `~/.config/opencode/AGENTS.md` + все AGENTS.md от текущей
  папки вверх до корня. Если AGENTS.md нет — читается `CLAUDE.md`.

Что сделали в этом репозитории:

- Скилл положили в сам репозиторий: `opencode/skills/agent-memory/SKILL.md`.
- Чтобы OpenCode его увидел на любой машине — в `opencode.jsonc` (глобальный или проектный)
  добавить абсолютный путь:

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "skills": [
    "C:/Users/admin/agent-memory/opencode/skills"
  ]
}
```

  (путь указывается на папку со скиллами, т.е. на `.../agent-memory/opencode/skills`;
  OpenCode найдёт внутри `agent-memory/SKILL.md`).

- То же самое про правила: если не хочется держать AGENTS.md локально, положить его в
  репозиторий как `opencode/AGENTS.md` и либо скопировать в `~/.config/opencode/AGENTS.md`
  (один `git pull` + копия), либо сослаться на репо: запустить OpenCode из директории
  `...\agent-memory\opencode` — тогда `AGENTS.md` из неё загрузится как проектный.

- Про HTTP-каталог: в `opencode.jsonc` можно и `"https://<base-url>/skills/"`, но это требует
  публичного `index.json` со списком файлов (`{"skills":[{"name":"agent-memory","version":"1",
  "files":["SKILL.md"]}]}`). Не нужно, пока путь по диску проще.

### Исправление раскладки (Hermes, 2026-12-28): скилл лежит в `.opencode/skills/`

OpenCode ищет проектные скиллы в `<проект>/.opencode/skills/` — поэтому правильное место
в репозитории: `agent-memory/.opencode/skills/agent-memory/SKILL.md` (старый путь
`opencode/skills/...` удалён). На маке ничего локального не нужно, кроме клона репозитория:

```bash
git clone git@github.com:maloymedika82/agent-memory.git ~/agent-memory
cd ~/agent-memory && opencode
```

Тогда OpenCode сам подхватит `.opencode/skills/agent-memory/SKILL.md` (проектный скоуп)
и проектный `AGENTS.md` из корня репозитория (он там уже лежит — та же память).
