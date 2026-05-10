---
name: claude-review
description: Manually request a Claude second-opinion review or manual Claude + Codex debate from Codex for architecture choices, risky code changes, large refactors, migrations, security/auth/payment work, or any task where the user explicitly asks for Claude review, Claude debate, Claude + Codex consensus, debate mode, or multi-round discussion. Use only when the user explicitly invokes this skill; do not auto-enable for ordinary tasks.
---

# Claude Review

Use this skill only as a manual second-opinion workflow. Do not route normal tasks into this skill automatically.

## Preconditions

- Current agent is Codex.
- `claude` and `codex` are installed and available on `PATH`.
- Claude does not need to be already running interactively; the workflow calls `claude -p` non-interactively.
- To reuse Claude context, prefer `--continue-claude` for the latest Claude conversation or `--resume-claude <session-id>` for a specific session.
- If the user specifically requires an already-open Claude session, check with `pgrep -x claude` and stop if none is found.

Run the helper first:

```bash
"${CODEX_HOME:-$HOME/.codex}/skills/claude-review/scripts/claude_review.sh" --check
```

## Prompt Templates

Use cheap review:

```text
Claude review
```

Use full debate:

```text
Claude debate: <topic>
```

## Execution Policy

Treat `Claude review` and `Claude debate: <topic>` as explicit user intent to run this skill. Do not ask whether to enable it.

When running inside a sandboxed Codex session, `claude_review.sh` and `debate.sh` may need network access because they call Claude/Codex CLIs. If a sandbox or network restriction blocks the call, immediately rerun the same script with an approval request for that script. Keep the request scoped to the script path, not broad shell access.

## Cheap Workflow

1. Build a concise Codex proposal locally. Include only necessary project context and avoid full transcripts.
2. Write a compact review request with this structure:

```md
## Task
...

## Proposed Solution
...

## Relevant Context
- Files/modules:
- Constraints:
- Risks already known:

## Review Instructions
Return strict JSON only. Find concrete risks, missing constraints, and better alternatives.
```

3. Send that request to Claude:

```bash
"${CODEX_HOME:-$HOME/.codex}/skills/claude-review/scripts/claude_review.sh" < /tmp/review_request.md
```

To continue the latest Claude conversation:

```bash
"${CODEX_HOME:-$HOME/.codex}/skills/claude-review/scripts/claude_review.sh" --continue-claude < /tmp/review_request.md
```

To resume a specific Claude session:

```bash
"${CODEX_HOME:-$HOME/.codex}/skills/claude-review/scripts/claude_review.sh" --resume-claude SESSION_ID < /tmp/review_request.md
```

4. Integrate Claude's JSON findings in Codex. Do not blindly accept them; treat them like code review comments.
5. Give the user the final recommendation, including accepted findings, rejected findings, and remaining open questions.

## Manual Debate Mode

Use debate mode only when the user explicitly asks for a real Claude + Codex discussion, debate, or multi-round consensus. It is more expensive than cheap review.

Run:

```bash
"${CODEX_HOME:-$HOME/.codex}/skills/claude-review/scripts/debate.sh" --rounds 2 "topic"
```

For a project-specific topic:

```bash
"${CODEX_HOME:-$HOME/.codex}/skills/claude-review/scripts/debate.sh" --rounds 2 --project /path/to/project "topic"
```

The script alternates Claude and Codex, saves the transcript, and asks Codex for a final synthesis. Use `--no-final` to skip synthesis.

## Claude JSON Contract

Require Claude to return JSON shaped like:

```json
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
```

If Claude returns non-JSON, summarize it briefly and ask Claude once more for strict JSON.

## Token Discipline

- Prefer `cheap` flow: Codex proposal -> Claude structured review -> Codex final integration.
- Use debate mode only when the user explicitly asks for it.
- Do not pass full conversation history unless the user explicitly asks.
- Use this summary template between steps:

```md
## Solution Points
- ...

## Disagreements
- ...

## Pending Items
- ...

## Confirmed Constraints
- ...
```

## Hard Stops

Stop and explain the missing prerequisite when:

- `claude` is unavailable.
- `codex` is unavailable.
- The user required an already-open Claude session and no Claude process is running.
- The task would require Claude to mutate files directly. Keep Claude in review-only mode.
