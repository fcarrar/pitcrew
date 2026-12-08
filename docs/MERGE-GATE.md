# The merge gate: a fresh reviewer per head

A PR merges when **CI is green** and a **fresh reviewer** has reviewed its **current head** with no
blocking findings. Your hold, and the production rules in [RELEASES.md](RELEASES.md), still apply.

```mermaid
stateDiagram-v2
    [*] --> Open: PR opened
    Open --> Reviewing: whoever merges starts a fresh reviewer on the head SHA
    Reviewing --> Blocked: marker lists blocking findings
    Reviewing --> Clean: marker says "no blocking findings"
    Blocked --> Open: fix pushed (new head)
    Clean --> Open: any new push (new head)
    Clean --> Merged: CI green, not a draft, no hold
    Merged --> [*]
```

## The rules

- **Fresh** means a model instance that didn't write the change: a new subagent on the stronger
  model, running the [`pr-review`](../skills/pr-review/SKILL.md) skill.
- **Nothing polls.** Whoever merges starts the reviewer, then reads its verdict.
- **The verdict is a PR comment** whose first line names the full head SHA:

  ```
  <!-- claude-pr-review:0123456789abcdef0123456789abcdef01234567 -->
  **Reviewed head:** 0123456…
  **Blocking findings:** none — no blocking findings
  ```

- **One reviewer per head SHA.** A new push needs a new review. No review fan-out, and no second
  round on the same head: it repeats work and invites a reviewer to manufacture findings.
- **Light reviews** are allowed when the PR body carries `Review depth: light` and the change can't
  break behaviour (prose, docs, rules, comments). A light review still catches correctness,
  security and factual errors. Anything touching code, config, money, auth, migrations or a
  contract gets full depth: a timeout or a flag value changes behaviour without changing code.
- **Security.** Auth, money, secrets or input handling get an added security pass.
- **Read the diff yourself** before you merge. A verdict doesn't replace having looked.

## Checking it

```
$ bin/pr-gate your-org/example-api 42
pr-gate: NOT YET — no claude-pr-review verdict on the current head 0123456… (start a fresh reviewer)
```

`pr-gate` passes only when the PR is open and not a draft, CI is green (or absent, which it says),
and the newest marker for the current head clears it: its `**Blocking findings:**` line reads
"none" or "no blocking findings" and nothing else (a phrase elsewhere in the comment doesn't count). Only comments from an allowed reviewer count: `PITCREW_REVIEWERS` (logins, comma separated), else the `reviewers` array in the config, else the repo owner. It reads every page of
comments: on a busy PR the newest verdict is often past the first page.

The verdict is a comment, not a formal GitHub review, so the reviews API stays empty. Look at the
comments.

## Why not a review loop?

A loop that polls every few minutes and reviews each new head works too, and needs nobody to start
it. It costs a standing process, and when its budget stops, every merge waits on a reviewer that
never comes. Starting the reviewer at merge time ties the cost to the work and fails loudly.
