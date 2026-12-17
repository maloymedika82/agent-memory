---
tags: [проект, rust, axiom]
status: active
---

# Axiom

Кастомизированная сборка браузера. Локальная ветка `feat/privacy-defaults`
(worktree), собрана через Rust GNU + LLVM-MinGW (MSVC не нужен: Build Tools падают
с кодом 5008).

## Состояние
- Установлен **Axiom 0.8.2** (локальная сборка), SHA-256
  `e95f17bc60bcc3f0d45f353795fa202375feee41e0f9566296a8fee5c12bf8c8`.
- Официальная 0.8.1 сохранена в `%LOCALAPPDATA%\Axiom\backup\official-0.8.1`
  (хеш сверен), возврат возможен.
- `usage_stats` и `crash_reports` = false (в сборке по умолчанию и в живом settings.json).
- Тесты: 596 passed, 8 ignored.
- Тема Sparkle Corner применена (бэкап `settings.json.bak-theme-20261216-234727`).

## Находки
- `src/system/refresh.rs` при тестовом запуске сам заменил установленный 0.8.1 на локальный 0.8.2.
- Обновление upstream может затереть локальную сборку — патч придётся переносить.
- Аудит переноса: закладки/история из `places.sqlite`, куки не переносятся, пароли
  только через CSV; хранилище — Argon2id + AES-256-GCM, SmartScreen в WebView2 отключён.
- Визуальная проверка темы по скриншоту не сделана: CUA упал (sandbox helper), GDI+ тоже.

Связано: [[loom]], [[local-models]]
