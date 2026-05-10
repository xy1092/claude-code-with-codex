# Claude Code with Codex

Bidirectional review skills for Claude Code and Codex. Let either agent ask the other for a structured second opinion.

Default mode is cheap review. Full debate mode is manual-only.

## Workflows

### Codex → Claude (claude-review)

1. Codex drafts the proposal.
2. Claude reviews the proposal in strict JSON.
3. Codex integrates accepted findings and produces the final recommendation.

### Claude → Codex (codex-review)

1. Claude Code drafts the proposal.
2. Codex reviews the proposal in strict JSON.
3. Claude Code integrates accepted findings and produces the final recommendation.

Both workflows are opt-in. They do not auto-enable for ordinary tasks. Use them for architecture decisions, risky refactors, migrations, auth/security/payment work, or cases where you explicitly want dual-model consensus.

### Manual Debate

1. Claude and Codex respond in alternating rounds.
2. The full transcript is written to a Markdown file.
3. Codex synthesizes the final recommendation unless `--no-final` is used.

Use this only when you explicitly want a real multi-round discussion.

## Install

```bash
./install.sh
```

This installs both skills:

- `${CODEX_HOME:-$HOME/.codex}/skills/claude-review` — for use inside Codex
- `${CLAUDE_HOME:-$HOME/.claude}/skills/codex-review` — for use inside Claude Code

## Use

### From Codex

```text
Use Claude Review to review this plan before finalizing.
```

Full debate from Codex:

```text
Use Claude Review debate mode with 2 rounds to discuss this topic with Claude and Codex, then synthesize the final plan: <topic>
```

### From Claude Code

```text
Use Codex Review to review this plan before finalizing.
```

Full debate from Claude Code:

```text
Use Codex Review debate mode with 2 rounds to discuss this topic with Claude and Codex, then synthesize the final plan: <topic>
```

### Direct CLI

```bash
# Check prerequisites
~/.codex/skills/claude-review/scripts/claude_review.sh --check
~/.claude/skills/codex-review/scripts/codex_review.sh --check

# Run a review
echo "your proposal here" | ~/.codex/skills/claude-review/scripts/claude_review.sh
echo "your proposal here" | ~/.claude/skills/codex-review/scripts/codex_review.sh

# Run a manual debate
~/.codex/skills/claude-review/scripts/debate.sh --rounds 2 "your topic"
~/.claude/skills/codex-review/scripts/debate.sh --rounds 2 "your topic"
```

### Context reuse (Codex → Claude only)

```bash
# Continue the latest Claude conversation
~/.codex/skills/claude-review/scripts/claude_review.sh --continue-claude < /tmp/request.md

# Resume a specific Claude session
~/.codex/skills/claude-review/scripts/claude_review.sh --resume-claude SESSION_ID < /tmp/request.md
```

## Token Discipline

- Default mode is "cheap": proposal → structured review → integration (3 calls).
- Debate mode is manual-only and costs more: each round calls both models, plus one final synthesis call.
- Pass summaries between steps, not full transcripts.
- Limit review output to 800 words / strict JSON.
- Only use for high-risk tasks where a second opinion adds value.
