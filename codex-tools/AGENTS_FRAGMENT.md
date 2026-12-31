<!-- lean-code-edits:start -->
## Token-aware development
- Follow `$lean-code-edits` for incremental fixes. Scope searches to the relevant files/symbols, read only needed regions, use minimal patches and preserve existing behavior. Re-read changed or stale source when necessary.
- Use RTK for verbose non-mutating command output; keep raw diagnostics available. Use context-mode indexing/search for stable large documentation if available. Never compress away exact errors or secrets.
- Keep `WORK_PROGRESS.md` short and current at milestones; resume from it and git diff. Run focused tests plus appropriate regression tests; never skip correctness for token savings.
<!-- lean-code-edits:end -->
