# Состояние

Обновлено: 2026-12-16 (codex)

Правит только тот, кто взял текущую задачу. Остальные читают.

## Сейчас

- Общая память подключена у всех трёх агентов: Codex, opencode, Hermes.
- Hermes на VPS: репо `~/agent-memory`, доступ по deploy key `hermes@natbox` (read-write).
- Блоки инструкций вписаны: `~/.codex/AGENTS.md`, `~/.config/opencode/AGENTS.md`, промпт Hermes.
- Проверено: Hermes и Codex дописали записи в журнал → opencode увидел после `git pull`.

## В работе

| Задача | Кто | С какого времени |
|---|---|---|
| Уточнить запуск Hermes и имена переменных доступа на VPS | codex | 2026-12-16 |

## Ждёт

- Роли агентов и ОС VPS записаны в `CONTEXT.md`; ждём проверку запуска Hermes и имён переменных на VPS.
- TODO: нужен ли MCP поверх (когда журнал вырастет)

## Ближайшее

1. `git init` + первый коммит — сделано
2. Приватный репо + push — сделано (`https://github.com/maloymedika82/agent-memory`)
3. Прописать блоки инструкций Codex / opencode / Hermes — сделано
4. Сквозной цикл: Hermes → opencode и Codex → opencode — проверено
