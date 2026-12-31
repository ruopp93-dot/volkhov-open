# Через Волхов — инструкции работы Codex

Этот репозиторий содержит материалы разработки и демонстрационную карту V3. При подключении актуальных исходников не заменяй ими рабочую игру; следуй плану `update/01_plan_and_QA/Volkhov_FIX_PLAN.md`.

<!-- lean-code-edits:start -->
## Token-aware development
- Follow `$lean-code-edits` for incremental fixes. Scope searches to the relevant files/symbols, read only needed regions, use minimal patches and preserve existing behavior. Re-read changed or stale source when necessary.
- Use RTK for verbose non-mutating command output; keep raw diagnostics available. Use context-mode indexing/search for stable large documentation if available. Never compress away exact errors or secrets.
- Keep `WORK_PROGRESS.md` short and current at milestones; resume from it and git diff. Run focused tests plus appropriate regression tests; never skip correctness for token savings.
<!-- lean-code-edits:end -->


## Инструменты
В целевой рабочей папке проекта установи RTK и Context Mode командой `bash codex-tools/setup-cloud.sh` (Linux/Codex Cloud; универсальный вариант: `python codex-tools/install.py --project . --apply`), если они ещё не установлены, и проверь вывод и разрешения установки. При ограничениях среды зафиксируй блокер, не меняй режим разрешений и продолжай с доступными инструментами. Не устанавливай повторно без необходимости. Не включай в git ключи, данные подписи и сгенерированные бинарные кеши.
