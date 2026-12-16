# Codex

Вставить в `C:\Users\admin\.codex\AGENTS.md` (глобально) и/или в `AGENTS.md` корня рабочих репо.

---

## Общая память агентов

Есть общий репозиторий памяти: `C:\Users\admin\agent-memory`.

**Перед началом работы:**

```bash
cd C:\Users\admin\agent-memory
git pull --rebase -q
```

Прочитать `CONTEXT.md`, `STATE.md` и последние 2–3 файла из `journal/`. Если задача взята из
`tasks.md` — отметить её `[~]` и своим именем.

**После работы:**

Дописать секцию `## codex HH:MM` в `journal/<YYYY-MM-DD>.md` по формату из `PROTOCOL.md`,
при необходимости поправить `STATE.md`, затем:

```bash
git add -A
git commit -m "codex: <краткое описание>"
git push
```

Правила: секреты не кладём, журнал только дописываем, `STATE.md` не правим, если задачу взял
другой агент, `--force` не используем.
