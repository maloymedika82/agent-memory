# Общий контекст

Обновлено: 2026-12-16. Правит человек. Агенты читают.

## О пользователе

- Общается с агентами по-русски.
- Использует общий приватный репозиторий памяти для Codex, opencode и Hermes.
- Рабочая среда включает Windows и VPS.
- Общаться по-русски. Не обращаться к пользователю «друг» в каждом ответе: повторяющееся обращение кажется ему неестественным.
- Сейчас активно занимается кастомизацией софта, переносом своего сетапа на Rust, обучением локальных моделей и пишет посты для Telegram-канала.
- Просит выполнять задачи в текущем чате без запуска дополнительных агентов и фиксировать итоги в журнале.

## Кто есть кто

| Агент | Где живёт | Чем занимается |
|---|---|---|
| **Codex** | Windows, `C:\Users\admin`, конфиг `~/.codex/` | Агент в Codex; выполняет задачи пользователя в текущем чате и ведёт общий журнал. |
| **opencode** | Windows, `C:\Users\admin`, конфиг `~/.config/opencode/`, оболочка UpComputer | Агент в UpComputer; выполняет задачи пользователя и ведёт общий журнал. |
| **Hermes** | VPS `natbox` (пользователь `hermes`), репозиторий `~/agent-memory` | Агент на VPS; **не разработчик** — с ним пользователь обсуждает свои проекты (мозговой штурм, идеи, решения). В журнал пишет темы обсуждений, выводы и открытые вопросы, а созревшие решения — в `decisions/`. Подключение к VPS: `ssh root@s4.natbox.io -p 10750`. Запуск: Hermes Agent v1.0.2 (2026.9.24), канал stable, сборка local `750c82d8c6ea`, способ установки `git`, каталог `/home/hermes/.hermes/hermes-agent`. |

## Стек

- ОС на машине: Windows (PowerShell 5.1)
- ОС на VPS: Ubuntu 24.04.5 LTS, хост `natbox`
- Git: `C:\Users\admin\agent-memory` на Windows, `~/agent-memory` на VPS; общий remote — приватный `https://github.com/maloymedika82/agent-memory`

## Доступы

Только имена, не значения. Секреты — в переменных окружения / менеджере секретов.

- GitHub: на Windows push по HTTPS через `gh`; имя переменной с токеном не подтверждено.
- VPS: Hermes использует deploy key с меткой `hermes@natbox` для read-write доступа к этому репозиторию; ключ — `~/.ssh/agent-memory`, remote `origin git@github.com:maloymedika82/agent-memory.git`, в `~/.ssh/config` прописан `Host github.com → IdentityFile ~/.ssh/agent-memory, IdentitiesOnly yes`.
- Другие сервисы и имена переменных пока не подтверждены.

## MCP

- Hermes поддерживает MCP: `hermes mcp` (`add`, `remove`, `list`, `get`, `test`, `configure`, `login`, `logout`, `enable`, `disable`), плюс MCP-инструменты видны в `hermes tools` в нотации `server:tool`.
- Проверено на VPS 2026-12-16: `hermes mcp list` → `No MCP servers configured`, в `~/.hermes/config.yaml` секции `mcp` нет. Механизм есть, серверов не подключено.
- Подключение: `hermes mcp add <name> --url <endpoint>` (HTTP/OAuth) или `hermes mcp add <name> --command <cmd> --args <args...>` (stdio).

## Соглашения

- Язык общения: русский
- Даты: ISO (`2026-12-16`)
- Секреты в репо не попадают никогда
- Один агент = одна задача; параллельно не правим `STATE.md`

## Открытые вопросы

- Имена переменных с доступами на VPS не подтверждены (значения не смотрим).
- Поддерживает ли Hermes MCP — проверено 2026-12-16: да, механизм есть, серверов не подключено (см. раздел «MCP»).
