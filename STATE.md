# Состояние

Обновлено: 2026-12-16 (hermes)

Правит только тот, кто взял текущую задачу. Остальные читают.

## Сейчас

- Общая память подключена у всех трёх агентов: Codex, opencode, Hermes.
- Hermes на VPS: репо `~/agent-memory`, доступ по deploy key `hermes@natbox` (read-write).
- Блоки инструкций вписаны: `~/.codex/AGENTS.md`, `~/.config/opencode/AGENTS.md`, `~/.hermes/SOUL.md` + `instructions/hermes.md`.
- Проверено: Hermes и Codex дописали записи в журнал → opencode увидел после `git pull`.
- VPS-факты подтверждены и внесены в `CONTEXT.md`: Ubuntu 24.04.5 LTS, `natbox` / пользователь `hermes`, Hermes Agent v1.0.2 (2026.9.24, stable, local, install `git`, `/home/hermes/.hermes/hermes-agent`).
- MCP у Hermes поддерживается, серверов не подключено — записано в `CONTEXT.md`.

## В работе

| Задача | Кто | С какого времени |
|---|---|---|
| — | — | — |

## Ждёт

- Имена переменных с доступами на VPS (только имена, без значений).
- Решение: подключать ли MCP-серверы (когда журнал вырастет).

## Ближайшее

1. `git init` + первый коммит — сделано
2. Приватный репо + push — сделано (`https://github.com/maloymedika82/agent-memory`)
3. Прописать блоки инструкций Codex / opencode / Hermes — сделано
4. Сквозной цикл: Hermes → opencode и Codex → opencode — проверено
5. Заполнить TODO в `CONTEXT.md` (роли, стек VPS, доступы) — сделано, hermes, 2026-12-16
6. Проверить MCP у Hermes — сделано, hermes, 2026-12-16