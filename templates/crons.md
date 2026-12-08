# Session crons

Session crons are how long-lived sessions stay alive and move things on without anyone typing.
They live inside the session: recreate them after a restart, and check the session's cron list
first so you don't duplicate them.

## Lead keep-alive (every 30–45 minutes)

```
Keep-alive for <lead>. Keep output tiny.
1) Re-read status/<lead>.md. For each item under "In flight": check its PR (CI, review marker on
   the current head) or its worker, and take the next step if one is ready.
2) Update the status file: headline (line 2), Needs the human, In flight, Blocked.
3) Message the Orchestrator only for a hard stop, a production incident, a security event, or a
   discovery the plan missed. Otherwise end the turn silently.
4) If every item is done, write the final status and delete this cron.
```

## Orchestrator keep-alive (hourly)

```
Orchestrator keep-alive. Keep output tiny.
1) Machine: check memory pressure and the session count against the cap in ORG.md. Over it: start
   no new sessions, and note it in today's log.
2) Sessions: list live sessions on every account. A session counts as stuck only when it shows an
   approval or setup prompt AND its transcript hasn't been written for 45 minutes. Restart a stuck
   one with a fresh session told to rebuild from its status file and brief.
3) A lead that stopped with open work in its status file: restart it the same way.
4) Message the human only for a production incident or a security event. Otherwise end silently.
```

## Daily updates (morning and afternoon, weekdays)

```
<Morning|Afternoon> update for the human.
1) Read every headline: head -2 status/*.md. Read each "Needs the human" section.
2) Decide yourself anything operational a lead raised. Only product scope, money rules, launches
   and refused production actions go to the human.
3) Flow check from the tracker: In Progress, closed and started since the last update; every item
   In Progress for more than 3 days, with what it waits on. Fix any status file that disagrees with
   the tracker.
4) Write the update in daily-update.md's format: numbered decisions first, then flow, shipped,
   ready to launch, blocked. Short.
5) Append one line to today's log.
```

Schedule the updates a few minutes before the target time: crons fire with some jitter.
