#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  debate.sh --check
  debate.sh [--rounds N] [--output FILE] [--project DIR] [--no-final] "topic"
  debate.sh [--rounds N] [--output FILE] [--project DIR] [--no-final] < topic.md

Manually run a Claude + Codex debate. This is opt-in and more expensive than review mode.
USAGE
}

rounds=2
output_file=""
project_dir=""
finalize=1
check_only=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --check)
      check_only=1
      shift
      ;;
    --rounds|-r)
      if [[ -z "${2:-}" || ! "$2" =~ ^[1-9][0-9]*$ ]]; then
        echo "error: --rounds requires a positive integer" >&2
        exit 2
      fi
      rounds="$2"
      shift 2
      ;;
    --output|-o)
      if [[ -z "${2:-}" ]]; then
        echo "error: --output requires a file path" >&2
        exit 2
      fi
      output_file="$2"
      shift 2
      ;;
    --project|-C)
      if [[ -z "${2:-}" ]]; then
        echo "error: --project requires a directory" >&2
        exit 2
      fi
      project_dir="$2"
      shift 2
      ;;
    --no-final)
      finalize=0
      shift
      ;;
    --)
      shift
      break
      ;;
    -*)
      echo "error: unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
    *)
      break
      ;;
  esac
done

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

  return "$missing"
}

if [[ "$check_only" == "1" ]]; then
  check_tools
  echo "ok: debate prerequisites satisfied"
  exit 0
fi

check_tools

if [[ -n "$project_dir" && ! -d "$project_dir" ]]; then
  echo "error: project directory does not exist: $project_dir" >&2
  exit 2
fi

if [[ $# -gt 0 ]]; then
  topic="$*"
else
  topic="$(cat)"
fi

if [[ -z "${topic//[[:space:]]/}" ]]; then
  echo "error: empty debate topic" >&2
  exit 2
fi

if [[ -z "$output_file" ]]; then
  output_file="/tmp/claude_codex_debate_$(date +%Y%m%d_%H%M%S).md"
fi

mkdir -p "$(dirname "$output_file")"

cat > "$output_file" <<EOF
# Claude + Codex Debate

## Topic
${topic}

EOF

run_claude() {
  local prompt="$1"
  printf '%s\n' "$prompt" | claude -p --tools ""
}

run_codex() {
  local prompt="$1"
  local codex_args=(exec --ephemeral --sandbox read-only --ask-for-approval never)

  if [[ -n "$project_dir" ]]; then
    codex_args+=(-C "$project_dir")
  fi

  printf '%s\n' "$prompt" | codex "${codex_args[@]}"
}

for ((i = 1; i <= rounds; i++)); do
  history="$(tail -c 12000 "$output_file")"

  claude_prompt="$(cat <<EOF
Manual debate mode. Do not edit files. Keep under 500 words.

Topic:
${topic}

Debate so far:
${history}

Claude: state your view, challenge Codex's latest points if any, and refine the solution.
EOF
)"

  echo "=== Round ${i}: Claude ===" >&2
  claude_response="$(run_claude "$claude_prompt")"
  cat >> "$output_file" <<EOF

## Claude Round ${i}
${claude_response}

EOF

  history="$(tail -c 12000 "$output_file")"

  codex_prompt="$(cat <<EOF
Manual debate mode. Do not edit files. Keep under 500 words.

Topic:
${topic}

Debate so far:
${history}

Codex: state your view, challenge Claude's latest points, and refine the solution.
EOF
)"

  echo "=== Round ${i}: Codex ===" >&2
  codex_response="$(run_codex "$codex_prompt")"
  cat >> "$output_file" <<EOF

## Codex Round ${i}
${codex_response}

EOF
done

if [[ "$finalize" == "1" ]]; then
  history="$(cat "$output_file")"
  final_prompt="$(cat <<EOF
Synthesize this Claude + Codex debate into a final engineering recommendation.
Be concise. Include: final plan, accepted points, rejected points, risks, next steps.

Debate:
${history}
EOF
)"

  echo "=== Final synthesis: Codex ===" >&2
  final_response="$(run_codex "$final_prompt")"
  cat >> "$output_file" <<EOF

## Final Synthesis
${final_response}

EOF
  printf '%s\n' "$final_response"
fi

echo "Debate transcript saved to: $output_file" >&2
