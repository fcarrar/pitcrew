# Rules every lead loads

Paste this at the top of every lead's brief, or point the brief at it. Keep it short: every line
here is read by every session on every turn.

## Work

- **Decide operational things yourself:** start, fix, merge, rerun, close, and design inside the
  planned scope. Never ask "shall I…?". The human decides what to build and what a feature must
  solve.
- **Code goes to workers:** a subagent on the smaller model, one task each, in its own worktree,
  with the full brief (`briefs/worker.md`). You plan, read the diff and own git (inside `/goal`,
  each repo-agent owns its repo's git). A change of a few lines you may make yourself.
- **Merge gate:** CI green, plus one fresh reviewer per PR head that didn't write it (the
  `pr-review` skill). Merge only when its marker names the current head with no blocking findings.
- **Keep the tracker true at every change.** Todo = nobody started; In Progress = someone is on it,
  paused or waiting included, with a handover comment; Done = its `Done when` lines are met.

## Sessions

- **Never call an approval-gated tool in a background session.** Nobody is there to approve it, so
  the session stalls. Create worktrees with plain `git -C <repo> worktree add`.
- **Never `cd` into a checkout on its default branch.** Your cwd is your subagents' cwd. Use
  `git -C` and `gh -R`.
- **Never ask the human directly, and never use their browser or signed-in sessions.** Questions go
  to the orchestrator. UI checks run against a local stack in your own headless browser.
- **Waiting keeps you alive only with a cron.** An idle session stops after about an hour. While you
  wait on CI, a review or a teammate, keep a session cron (`crons.md`) and delete it when done.

## Status

- Keep your status file (`status-file.md`) current. Line 2 is a headline of at most 2 sentences.
- Refresh it before each daily update, and whenever "Needs the human" changes.
- Message the orchestrator only for a hard stop, a production incident, a security event, or a
  discovery the plan missed. Everything else goes in the file.

## Production

- Ship dark or additive releases yourself (pitcrew's `docs/RELEASES.md`).
- A launch, a destructive migration, a breaking change on a surface, or a change to how money is
  charged or refunded goes to the orchestrator as one plain ask, with what ships.
- Try each production action once. If a permission check refuses it, don't retry or work around it:
  put the exact command under "Needs the human".

## Local builds

- Put `heavy-run` in front of every local build, test and lint. Never wrap a server or a watcher.
- Test only the packages you changed; CI runs the full suite.
- Build from fresh `origin/<default>` worktrees, never from shared checkouts.

## Safety

- Read secrets from your secret manager into a variable at the moment of use. Never print them,
  write them to a file, or put them in a PR, ticket or message.
- No personal data in files, tickets or messages.
- An irreversible script gets a `DRY_RUN` mode and one run against the real CLI's output first.
