---
name: codex-review
description: Manually request a Codex second-opinion review or manual Claude + Codex debate from Claude Code for architecture choices, risky code changes, large refactors, migrations, security/auth/payment work, or any task where the user explicitly asks for Codex review, Codex debate, Codex + Claude consensus, debate mode, or multi-round discussion. Use only when the user explicitly invokes this skill; do not auto-enable for ordinary tasks.
---

# Codex Review

Use this skill only as a manual second-opinion workflow. Do not route normal tasks into this skill automatically.

## Preconditions

- Current agent is Claude Code.
- `claude` and `codex` are installed and available on `PATH`.
- Codex does not need to be already running interactively; the workflow calls `codex exec` non-interactively.

Run the helper first:

```bash
"${CLAUDE_HOME:-$HOME/.claude}/skills/codex-review/scripts/codex_review.sh" --check
```

## Prompt Templates

Use cheap review:

```text
Codex review
```

Use full debate:

```text
Codex debate: <topic>
```

## Execution Policy

Treat `Codex review` and `Codex debate: <topic>` as explicit user intent to run this skill. Do not ask whether to enable it.

When running inside a sandboxed Claude Code session, `codex_review.sh` and `debate.sh` may need network access because they call Claude/Codex CLIs. If a sandbox or network restriction blocks the call, immediately rerun the same script with an approval request for that script. Keep the request scoped to the script path, not broad shell access.

## Cheap Workflow

1. Build a concise Claude proposal locally. Include only necessary project context and avoid full transcripts.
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

3. Send that request to Codex:

```bash
"${CLAUDE_HOME:-$HOME/.claude}/skills/codex-review/scripts/codex_review.sh" < /tmp/review_request.md
```

Or save the output to a file:

```bash
"${CLAUDE_HOME:-$HOME/.claude}/skills/codex-review/scripts/codex_review.sh" -o /tmp/codex_findings.json < /tmp/review_request.md
```

4. Integrate Codex's JSON findings in Claude Code. Do not blindly accept them; treat them like code review comments.
5. Give the user the final recommendation, including accepted findings, rejected findings, and remaining open questions.

## Manual Debate Mode

Use debate mode only when the user explicitly asks for a real Claude + Codex discussion, debate, or multi-round consensus. It is more expensive than cheap review.

Run:

```bash
"${CLAUDE_HOME:-$HOME/.claude}/skills/codex-review/scripts/debate.sh" --rounds 2 "topic"
```

For a project-specific topic:

```bash
"${CLAUDE_HOME:-$HOME/.claude}/skills/codex-review/scripts/debate.sh" --rounds 2 --project /path/to/project "topic"
```

The script alternates Claude and Codex, saves the transcript, and asks Codex for a final synthesis. Use `--no-final` to skip synthesis.

## Codex JSON Contract

Require Codex to return JSON shaped like:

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

If Codex returns non-JSON, summarize it briefly and ask Codex once more for strict JSON.

## Token Discipline

- Prefer `cheap` flow: Claude proposal -> Codex structured review -> Claude final integration.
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

- `codex` is unavailable.
- `claude` is unavailable.
- The task would require Codex to mutate files directly. Keep Codex in review-only mode.
