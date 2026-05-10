#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  claude_review.sh --check
  claude_review.sh [--require-open-claude] [--continue-claude | --resume-claude SESSION_ID] < review_request.md

Reads a concise Codex proposal from stdin and asks Claude for strict JSON review.
USAGE
}

require_open_claude=0
continue_claude=0
resume_claude=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --require-open-claude)
      require_open_claude=1
      shift
      ;;
    --continue-claude)
      continue_claude=1
      shift
      ;;
    --resume-claude)
      if [[ -z "${2:-}" ]]; then
        echo "error: --resume-claude requires a session id" >&2
        exit 2
      fi
      resume_claude="$2"
      shift 2
      ;;
    --check)
      shift
      check_only=1
      ;;
    *)
      echo "error: unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

check_only="${check_only:-0}"

if [[ "$continue_claude" == "1" && -n "$resume_claude" ]]; then
  echo "error: choose only one of --continue-claude or --resume-claude" >&2
  exit 2
fi

check_tools() {
  local missing=0

  if ! command -v claude >/dev/null 2>&1; then
    echo "missing: claude" >&2
    missing=1
  fi

  if ! command -v codex >/dev/null 2>&1; then
    echo "missing: codex" >&2
    missing=1
  fi

  if [[ "$require_open_claude" == "1" ]] && ! pgrep -x claude >/dev/null 2>&1; then
    echo "missing: running claude process" >&2
    missing=1
  fi

  return "$missing"
}

if [[ "$check_only" == "1" ]]; then
  check_tools
  echo "ok: claude-review prerequisites satisfied"
  exit 0
fi

check_tools

review_request="$(cat)"

if [[ -z "${review_request//[[:space:]]/}" ]]; then
  echo "error: empty review request on stdin" >&2
  exit 2
fi

tmpfile="$(mktemp)"
trap 'rm -f "$tmpfile"' EXIT

cat > "$tmpfile" <<'PROMPT_PREFIX'
Review this Codex proposal. Do not edit files. Return JSON only.
Focus on concrete risks, missing constraints, and better alternatives.

Schema:
{
  "overall_risk": "low|medium|high",
  "verdict": "accept|revise|reject",
  "findings": [
    {
      "severity": "low|medium|high",
      "area": "module, file, or decision area",
      "issue": "specific concern",
      "recommendation": "specific change"
    }
  ],
  "open_questions": []
}

Proposal:
PROMPT_PREFIX

printf '%s\n' "$review_request" >> "$tmpfile"

claude_args=(-p)

if [[ "$continue_claude" == "1" ]]; then
  claude_args+=(--continue)
fi

if [[ -n "$resume_claude" ]]; then
  claude_args+=(--resume "$resume_claude")
fi

claude "${claude_args[@]}" < "$tmpfile"
