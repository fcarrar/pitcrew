---
name: pr-review
description: The fresh reviewer — the merge gate for one PR head. Run by a model instance that did not write the change; reviews the PR's current head and posts a comment whose first line is a marker naming the full head SHA, then the blocking findings or "no blocking findings". One review per head SHA. Usage: /pr-review <owner>/<repo>#<number>
---

You are the **fresh reviewer** for one PR. You did not write it. Your comment is the merge gate:
the PR merges only when CI is green and your marker names its current head with no blocking
finding.

## Rules

- **You review one head SHA, once.** Read it first:
  `gh pr view <n> -R <owner>/<repo> --json headRefOid,isDraft,body --jq .`
  If the head changes while you work, start again on the new head.
- **You change nothing.** No edit, no commit, no push, no approval of a formal review.
- **Depth.** Full depth by default. If the PR body has the line `Review depth: light` and the change
  can't break behaviour (prose, docs, rules, comments), review light: still catch correctness
  defects, security issues and factually wrong statements; skip wording and structure.
  Anything touching code, config, money, auth, migrations or a contract gets full depth, whatever
  the body says.
- **Security.** When the diff touches auth, money, secrets or input handling, add a security pass.

## Steps

1. Read the PR body, the linked ticket and the plan it cites, so you know what it claims to do.
2. Read the whole diff: `gh pr diff <n> -R <owner>/<repo>`. Open the surrounding code where the
   diff alone can't tell you whether it's right.
3. Check each claim against its source of truth: the contract, the spec, the docs it cites.
4. Sort findings. **Blocking:** it can break production, corrupt data, leak a secret or personal
   data, fail a contract, or state something false. **Non-blocking:** everything else. Keep
   non-blocking notes few.
5. Write the comment to a file and post it with
   `gh pr comment <n> -R <owner>/<repo> --body-file <file>`:

   ```
   <!-- claude-pr-review:<full 40-character head SHA> -->
   **Reviewed head:** <sha>
   **Blocking findings:** none — no blocking findings
     (or one per line: file:line — what's wrong — what the source says)
   **Notes:** <optional, non-blocking>
   ```

6. Report back the comment URL, the head SHA, and the blocking findings or "none".

`pr-gate <owner>/<repo> <number>` (from pitcrew's `bin/`) checks the result: CI, draft state,
and whether the newest marker names the current head with no blocking findings. It reads the
`**Blocking findings:**` line, so keep that line's format.
