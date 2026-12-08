# Running many sessions on one machine

Every session shares one laptop and one or two subscriptions. These are the limits, and the tools
that keep them.

## Two accounts and a worker pool

Two subscriptions of the same assistant share one set of rules, skills and notes (link the shared
directories into the second config directory).

```mermaid
flowchart LR
    subgraph A["Account A (default config dir)"]
        O[Orchestrator]
        L1[Leads]
    end
    subgraph B["Account B (second config dir): the worker pool"]
        W1[Worker sessions]
        W2[Reviewers]
    end
    G{{usage governor}} -.->|"which account has room?"| A & B
    L1 -->|"briefs"| W1
    W1 -->|"status files"| L1
```

- **Each session has a home account:** the orchestrator and leads on A, workers on B. New work moves
  to the other account only when home runs low and the other has fresh usage data and room.
- **A session can't switch accounts.** It hands over through its status file.
- **Sessions on one account don't list the other's.** Message a peer by its session name on your
  own account; reach the other account through a status file or a freshly looked-up address.
  Socket paths change when the session daemon restarts, so never store one.
- **Notes are shared, but writes may not be.** If the second account can't write the shared notes
  without an approval prompt, its sessions send lessons to the orchestrator, which saves them.

## The usage governor

A hook reads each account's usage (the 5-hour window, the week, and any per-model window) and
injects a mode line at session start and whenever the mode changes. Sessions follow it.

| Mode | When | What changes |
|---|---|---|
| **Spend** | The week is behind pace and would still last to its reset | Use the stronger models freely for research and checks |
| **Normal** | Default | Smaller model for code and bulk reads, stronger for judgment, the strongest only where its depth pays |
| **Conserve** | A window would run out before it resets | Reading and code go to the other account's workers; no new subagents here |
| **Critical** | 10% or less of the 5-hour window left | Finish the step, hand the rest over, start nothing |

Manual modes sit on top, for nights and rushes: **eco** (hand everything possible to the worker
pool; the hook refuses subagents on the lead account), **burn** (use everything, capped in time),
and a **night switch** (sessions decide product questions within their plan and log them for your
morning review, but still stop at production, money, deletions and secrets).

The governor fails open: with stale usage data it gives no advice rather than wrong advice.

## The session cap

Size it to RAM, both accounts together. On a 16 GB laptop, twenty sessions forced a reboot, and the
cap became fourteen. The memory spikes came from concurrent builds and tests more than from the
session count, which is what `heavy-run` is for.

## The build-slot limiter: `heavy-run`

```
$ heavy-run go test ./internal/payment/...
heavy-run: waiting for a free slot (2 in use: 4121 npm test; 4388 go vet ./...)
heavy-run: got slot 1 after 41s
ok      example/internal/payment   3.2s
```

*(Illustrative output.)*

- Every local build, test and lint goes through it. It allows **2 at once machine-wide**, queues
  the rest, and runs them at low priority (`nice 15`, and `-p=2` for Go).
- Waiting is normal. Let it wait.
- **Never wrap a server, a watcher or a local-stack launcher:** it would hold a slot for as long as
  it runs.
- **Never delete its state directory** to "unstick" it: that frees live holders' slots and lets
  more runs start beside them. `heavy-run --status` shows who holds the slots, and dead holders are
  reclaimed automatically.
- Test only the packages you changed. CI runs the full suite.

## Keeping sessions alive

- **An idle background session stops after about an hour unattached.** A session that waits on CI,
  a review or a teammate keeps a session cron that moves its open items on
  ([`templates/crons.md`](../templates/crons.md)).
- **A "stuck" flag is often a false alarm.** Before restarting a session, check that its transcript
  hasn't been written for 45 minutes. After the machine sleeps, timestamps can look old while the
  session is running.
- **Restart fresh from the status file** when a resume doesn't move within a couple of minutes. The
  status file and the brief are enough to rebuild: that is why state lives in files.
- **Hand the orchestrator over** to a fresh session when its transcript grows very large. A huge
  transcript can take the terminal's memory with it.

## Background-session rules

- **Never call a tool that waits for approval.** Nobody is there to approve it, and the session
  stalls for hours. Create worktrees with plain `git -C <repo> worktree add`.
- **Start sessions from a trusted workspace folder,** not your home directory, or the launch
  refuses with an untrusted-workspace error.
- **Never `cd` into a checkout on its default branch.** The cwd is shared with subagents, and a
  branch-naming hook then refuses their commits. Use `git -C` and `gh -R`.
- **Build the local stack from fresh `origin/<default>` worktrees**, never from shared checkouts:
  those drift far behind, and a stale build tests months-old code.
