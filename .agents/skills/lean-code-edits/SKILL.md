---
name: lean-code-edits
description: Make targeted code changes in an existing repository, avoid redundant reads and full-file rewrites, and preserve progress across long Codex tasks. Use for bug fixes, incremental features, regression tests and token-budget optimization.
---
# Lean code edits

- Start with the requested acceptance criteria, `git status --short`, and narrow symbol/path searches. Read only the surrounding code and relevant tests needed to make a correct edit. Read authoritative content again if it changed, a conflict appears, or evidence is stale; do not rely on stale summaries.
- Prefer minimal diffs using existing helpers and architecture. Do not regenerate, reformat or restructure unrelated files, change dependencies, or duplicate code unless the actual task requires it. Preserve user edits. Don't print entire changed files; show a concise diff summary.
- For verbose shell output use project `.codex-tools/bin/rtk` (`rtk.exe` on Windows), if available; keep raw diagnostics in a local log. Use raw output for exact errors, patches, hashes, binary data and anything compression might hide. Never put secrets into summaries or indexes. For large stable docs use context-mode `ctx_index` once and `ctx_search` for targeted sections if available; refresh index when source changes. Do not index generated binary assets, dependencies, caches or secret files.
- At a meaningful milestone maintain a short `WORK_PROGRESS.md`: current objective, files/symbols changed, tests passed/failed, outstanding issues, exact next step. Keep it current, not a growing transcript; confirm against git diff if recovering after compaction/new chat.
- Test the changed behavior first; run the appropriate wider suite at milestones. Never defer essential checks merely to save tokens. If blocked, record observed blocker once and use a different viable route. Report changed files, actual verification, remaining limitations in a few lines.
