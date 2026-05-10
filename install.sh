#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
target_root="${CODEX_HOME:-$HOME/.codex}/skills"
target_dir="$target_root/claude-review"

mkdir -p "$target_root"
rm -rf "$target_dir"
cp -a "$repo_dir/skills/claude-review" "$target_dir"
chmod +x "$target_dir/scripts/claude_review.sh"

echo "Installed claude-review skill to $target_dir"
echo "Run: \"$target_dir/scripts/claude_review.sh\" --check"
