# Claude Code with Codex

Manual Codex skill for asking Claude Code to review a Codex plan before finalizing it.

The default workflow is intentionally opt-in:

1. Codex drafts the proposal.
2. Claude reviews the proposal in strict JSON.
3. Codex integrates accepted findings and produces the final recommendation.

This is meant for architecture decisions, risky refactors, migrations, auth/security/payment work, or cases where you explicitly want Claude + Codex consensus. It does not auto-enable for ordinary tasks.

## Install

```bash
./install.sh
```

This installs the skill to:

```bash
${CODEX_HOME:-$HOME/.codex}/skills/claude-review
```

## Use

In Codex, explicitly ask for the skill:

```text
Use Claude Review to review this plan before finalizing.
```

The helper can be checked directly:

```bash
"${CODEX_HOME:-$HOME/.codex}/skills/claude-review/scripts/claude_review.sh" --check
```

Claude does not need to be open interactively. The skill calls `claude -p` non-interactively.

To reuse Claude context:

```bash
"${CODEX_HOME:-$HOME/.codex}/skills/claude-review/scripts/claude_review.sh" --continue-claude < /tmp/review_request.md
"${CODEX_HOME:-$HOME/.codex}/skills/claude-review/scripts/claude_review.sh" --resume-claude SESSION_ID < /tmp/review_request.md
```

If you specifically want to require an already-running Claude process, use the helper with `--require-open-claude`.
