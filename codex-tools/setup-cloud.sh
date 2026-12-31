#!/usr/bin/env bash
# Run in the published Volkhov Codex Cloud environment's setup step.
# Never modify sandbox, hook approval, global trust or paid settings.
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
PYTHON="$(command -v python3 || command -v python)"
if command -v codex >/dev/null 2>&1; then
  "$PYTHON" codex-tools/install.py --project "$ROOT" --apply
  codex plugin list
  codex mcp list
else
  "$PYTHON" codex-tools/install.py --project "$ROOT" --apply --skip-plugin
  printf '%s\n' 'RTK and project skill installed; Codex CLI unavailable in this container. Context Mode is NOT installed. Enable it from the real Codex profile.'
fi
if [[ -x .codex-tools/bin/rtk ]]; then
  .codex-tools/bin/rtk --version
else
  printf '%s\n' 'RTK binary missing' >&2
  exit 1
fi
test -s .agents/skills/lean-code-edits/SKILL.md
printf '%s\n' 'Project skill present. Review any plugin hooks in Codex /hooks; no hook trust changed.'
