# Agent organisation — <your project>

**Goal:** many agents, flat human load. Nothing may depend on the human reading every update.
**Rules every lead loads:** `RULES.md`.

## Levels

| Level | Session name | Owns | Status file |
|---|---|---|---|
| Orchestrator | `Orchestrator` | The human's channel: planning with them, starting leads, two updates a day | `status/orchestrator.md` |
| Bug lead | `🐛 Bug lead` | Every bug, from filing to closed; one worker per bug | `status/bug-lead.md` |
| Watch lead | `👁️ Watch lead` | Production watches, the daily test replay, liveness of the other sessions; files bugs | `status/watch-lead.md` |
| Feature lead | `<emoji> <ticket> <slug>` | One planned feature: one worker per ticket, merges, ships dark | `status/<feature>.md` |

## Machine limit

- **Cap: <N> local sessions**, both accounts together. Size it to RAM, and lower it if the machine
  swaps. Spikes come from concurrent builds and tests more than from the session count.
- Leads run one heavy local build or test at a time, through `heavy-run`.

## Accounts

| Account | Config dir | Home of |
|---|---|---|
| A | default | The orchestrator and the leads |
| B | `<second config dir>` | Workers (the worker pool) |

New work moves to the other account when its home runs low. A session can't switch accounts: it
hands over through its status file.

## The human's touchpoints

- **Two updates a day** (`daily-update.md`), at <morning time> and <afternoon time>.
- **Interrupts** only for a production incident, a security event, or an action only they can take
  that blocks work today.
- **Planning** is a conversation; after it, their input is minimal.

## Live sessions

| Session | Account | Started | Brief |
|---|---|---|---|
