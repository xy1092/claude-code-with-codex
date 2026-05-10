#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Install claude-review skill for Codex
codex_target="${CODEX_HOME:-$HOME/.codex}/skills/claude-review"
mkdir -p "$(dirname "$codex_target")"
rm -rf "$codex_target"
cp -a "$repo_dir/skills/claude-review" "$codex_target"
chmod +x "$codex_target/scripts/claude_review.sh"
chmod +x "$codex_target/scripts/debate.sh"
echo "Installed claude-review skill to $codex_target"

# Install codex-review skill for Claude Code
claude_target="${CLAUDE_HOME:-$HOME/.claude}/skills/codex-review"
mkdir -p "$(dirname "$claude_target")"
rm -rf "$claude_target"
cp -a "$repo_dir/skills/codex-review" "$claude_target"
chmod +x "$claude_target/scripts/codex_review.sh"
chmod +x "$claude_target/scripts/debate.sh"
echo "Installed codex-review skill to $claude_target"

echo ""
echo "Done. Both directions are now available:"
echo "  Codex -> Claude:  claude_review.sh --check"
echo "  Claude -> Codex:  codex_review.sh --check"
echo "  Manual debate:    debate.sh --check"
