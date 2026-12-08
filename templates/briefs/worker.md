<!-- A worker is a subagent on the smaller model (model: "sonnet", isolation: "worktree"), or a
     worker session on the second account for longer tasks. One task per worker. The brief is its
     entire context: it hasn't seen your conversation. -->

## Goal
<One sentence: the change, and why.>

## Where
- Repo and worktree: <path> on branch <branch> (from origin/<default>).
- Files you will likely touch: <paths>.
- The contract you implement, if any: <copied in full, not referenced>.

## Prove it
1. First write the test that fails today: <test name and location>.
2. Make it pass.
3. Run, through the slot limiter: `heavy-run <exact test command for the changed packages>`.

## Out of scope
<What not to change, even if it looks wrong. Note it in your report instead.>

## Rules
- Don't commit, push or open a PR: the lead reads your diff and does the git work. (A `/goal`
  repo-agent is the exception: its brief says it owns its repo's git.)
- Never call an approval-gated tool; never `cd` into a default-branch checkout.
- No secrets or personal data in code, tests or output.

## Report
Files changed, the test command and its result, and anything you noticed but left alone.
