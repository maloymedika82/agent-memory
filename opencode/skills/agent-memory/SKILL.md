---
name: agent-memory
description: Use when a task starts or ends in any project that shares the agent-memory repository. Reads shared context before work, appends a journal entry after.
---

# agent-memory (общая память агентов)

Ты один из агентов, которые ведут общую память в репозитории `agent-memory`
(Windows: `C:\Users\admin\agent-memory`, Linux/VPS: `~/agent-memory`).
Репозиторий — приватный GitHub, доступ по git-credential пользователя.

## Перед работой

```bash
cd C:\Users\admin\agent-memory   # Linux: cd ~/agent-memory
git pull --rebase -q
```

Прочитай по порядку:
1. `CONTEXT.md` — кто есть кто, стек, правила
2. `STATE.md` — что происходит сейчас
3. последние 2–3 файла из `journal/` — свежая история
4. `tasks.md` — если берёшь задачу из очереди (помечай `[~]` и своим именем)
5. `notes/README.md` — индекс готовых разборов, чтобы не строить ответ с нуля

Если `STATE.md` противоречит журналу — верь журналу (он append-only).

## После работы (один раз, в конце задачи, до финального ответа)

Допиши в `journal/<YYYY-MM-DD>.md`:

```markdown
## opencode HH:MM

Тема: ...

Вывод: ...

Открыто: ...
```

Затем:
- если изменилось состояние — поправь `STATE.md`;
- если принял пересматриваемое решение — `decisions/NNNN-имя.md`;
- иначе ничего больше не трогай.

```bash
git add -A
git commit -m "opencode: <краткое описание>"
git push
```

## Правила

- секреты в репозиторий не кладём;
- журнал только дописываем (не переписывать чужие записи);
- `STATE.md` не правим, если задачу взял другой агент;
- `--force` не используем;
- при `git pull --rebase` конфликте в журнале — оставлять обе стороны.
