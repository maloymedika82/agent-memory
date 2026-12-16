# opencode (UpComputer)

Вставить в `C:\Users\admin\.config\opencode\AGENTS.md` — глобальные инструкции для всех сессий.

---

## Общая память агентов

Есть общий репозиторий памяти: `C:\Users\admin\agent-memory`.

**Перед началом работы:**

```powershell
git -C C:\Users\admin\agent-memory pull --rebase -q
```

Прочитать `CONTEXT.md`, `STATE.md` и последние 2–3 файла из `journal/`. Если задача взята из
`tasks.md` — отметить её `[~]` и своим именем.

**После работы:**

«После работы» — один раз в конце задачи, до финального ответа пользователю.
Не после каждого сообщения; вопрос-ответ без результата не пишем.

Дописать секцию `## opencode HH:MM` в `journal/<YYYY-MM-DD>.md` по формату из `PROTOCOL.md`,
при необходимости поправить `STATE.md`, затем:

```powershell
git -C C:\Users\admin\agent-memory add -A
git -C C:\Users\admin\agent-memory commit -m "opencode: <краткое описание>"
git -C C:\Users\admin\agent-memory push
```

Правила: секреты не кладём, журнал только дописываем, `STATE.md` не правим, если задачу взял
другой агент, `--force` не используем.

## Готовые заметки (`notes/`)

В репо есть папка `notes/` — разборы, которые уже обсуждали с пользователем. Перед ответом
на тему из списка сначала посмотреть, нет ли там готового файла, и опираться на него.

Индекс — `notes/README.md`. На 2026-12-17 там `vm-linux-testing.md`: тест Linux-дистрибутивов
в виртуалке на Windows (VMware, ловушка Hyper-V, параметры VM, live-сессия без установки,
список дистрибутивов, чеклист первого запуска, dual boot на одном SSD).
