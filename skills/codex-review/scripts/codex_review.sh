#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  codex_review.sh --check
  codex_review.sh [--output FILE] < review_request.md

Reads a concise Claude proposal from stdin and asks Codex for strict JSON review.
USAGE
}

output_file=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --check)
      shift
      check_only=1
      ;;
    --output|-o)
      if [[ -z "${2:-}" ]]; then
        echo "error: --output requires a file path" >&2
        exit 2
      fi
      output_file="$2"
      shift 2
      ;;
    *)
      echo "error: unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

check_only="${check_only:-0}"

check_tools() {
  local missing=0

  if ! command -v codex >/dev/null 2>&1; then
    echo "missing: codex" >&2
    missing=1
  fi

  if ! command -v claude >/dev/null 2>&1; then
    echo "missing: claude" >&2
    missing=1
  fi

  return "$missing"
}

if [[ "$check_only" == "1" ]]; then
  check_tools
  echo "ok: codex-review prerequisites satisfied"
  exit 0
fi

check_tools

review_request="$(cat)"

if [[ -z "${review_request//[[:space:]]/}" ]]; then
  echo "error: empty review request on stdin" >&2
  exit 2
fi

prompt="Review this Claude Code proposal. Do not edit files. Return JSON only.
Focus on concrete risks, missing constraints, and better alternatives.

Schema:
{
  \"overall_risk\": \"low|medium|high\",
  \"verdict\": \"accept|revise|reject\",
  \"findings\": [
    {
      \"severity\": \"low|medium|high\",
      \"area\": \"module, file, or decision area\",
      \"issue\": \"specific concern\",
      \"recommendation\": \"specific change\"
    }
  ],
  \"open_questions\": []
}

Proposal:
${review_request}"

codex_args=(exec --ephemeral)

if [[ -n "$output_file" ]]; then
  codex_args+=(-o "$output_file")
fi

printf '%s\n' "$prompt" | codex "${codex_args[@]}"
