#!/usr/bin/env bash
# Exercise both session formats without relying on a parent editor's workspace.
set -euo pipefail
cd "$(dirname "$0")/.."
export CLAUDE_PROJECT_DIR="$PWD" CURSOR_PROJECT_DIR="$PWD"
for entry in AGENTS.md CLAUDE.md .cursorrules; do
  if [[ ! -f "$entry" || "$(readlink "$entry")" != .clawish/AGENTS.md ]]; then
    echo "Broken Clawish entry point $entry" >&2
    exit 1
  fi
done
for doc in index IDENTITY ARCHITECTURE CONVENTIONS TOOLS LESSONS CLAWISH README; do
  test -s ".clawish/$doc.md" || { echo "Missing $doc.md" >&2; exit 1; }
done
cmp .clawish/hooks/claude-settings.json .claude/settings.json
cmp .clawish/hooks/cursor-hooks.json .cursor/hooks.json
hook=.clawish/hooks/session-start.sh
export PLAIN="$("$hook")"
export CURSOR_JSON="$("$hook" --cursor)"
node <<'JS'
const fs = require('node:fs')
const assert = require('node:assert/strict')
const hooks = file => JSON.parse(fs.readFileSync(file, 'utf8')).hooks
const command = '.clawish/hooks/session-start.sh'
assert(hooks('.cursor/hooks.json').sessionStart.some(h => h.command === command + ' --cursor'))
const sessions = hooks('.claude/settings.json').SessionStart
assert(sessions.some(s => s.matcher === 'startup' && s.hooks.some(h => h.command === command)))
const context = JSON.parse(process.env.CURSOR_JSON).additional_context
assert.match(context, /CLAWISH MEMORY CHECK/)
assert.equal(context.trim(), process.env.PLAIN.trim())
for (const file of fs.readdirSync('.clawish/memory').filter(f => f.endsWith('.md'))) {
  assert(context.includes('.clawish/memory/' + file), file)
}
console.log('Clawish entry points, docs and session hooks passed')
JS
