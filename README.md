# 🏎️ pitcrew

**Run dozens of coding agents without reading dozens of updates.**

pitcrew is a working pattern for [Claude Code](https://claude.com/claude-code): an organisation of
long-lived agent sessions (an orchestrator, a few leads, short-lived workers), three skills that
build a feature across several repos, a merge gate run by a fresh reviewer, and the small tools
that keep many sessions alive on one laptop.

The limit on how many agents you can run is not tokens. It's your attention. pitcrew is built so
that nothing depends on you reading every update.

```mermaid
flowchart TB
    H([You]) <-->|"planning · 2 updates a day"| O[Orchestrator]
    O <-->|"hard stops only"| B["🐛 Bug lead"] & W["👁️ Watch lead"] & F["🚀 Feature leads"]
    F --> P["/plan-goal → /goal → /review-goal"]
    P --> R["fresh reviewer per PR head"]
    R --> D([merge · dev · dark to prod])
    W -.->|"files bugs"| B
```

## What's in it

| Piece | What it does |
|---|---|
| [**The organisation**](docs/ORGANISATION.md) | Orchestrator → leads → workers. Leads own an area end to end and write a status file; the orchestrator reads the headlines and sends you two updates a day, decisions first. |
| **`/plan-goal`** (planner) | Turns tickets or a topic into `PLAN.md` + `SPRINT.md`: the contracts between repos, the user's whole journey, launch toggles, and what "done" means. Asks; never writes code. |
| **`/goal`** (leader) | Runs the plan: one agent per repo in its own worktree, a local integration gate on the assembled feature, one PR per repo opened at once. |
| **`/review-goal`** (inspector) | Reviews the PR set as one unit: does it deliver the feature on every surface a user touches? |
| **`/pr-review`** + [**the merge gate**](docs/MERGE-GATE.md) | CI green plus one fresh reviewer per PR head, which posts a marker naming the SHA. `bin/pr-gate` checks it. |
| [**Dark releases**](docs/RELEASES.md) | Features ship behind a switch on every surface. Agents ship dark releases to production themselves; launches, destructive migrations, breaking changes and money changes wait for you. |
| [**Many sessions, one machine**](docs/MANY-SESSIONS.md) | A worker pool on a second account, a usage governor, a session cap, keep-alive crons, and `bin/heavy-run`, a machine-wide build-slot limiter. |
| [**Templates**](templates/) | The rules every lead loads, lead and worker briefs, the status file, the daily update, the cron prompts, an example config. |

## Install

Requirements: Claude Code, `gh` (authenticated), `jq`, `git`.

**As a plugin:**

```
/plugin marketplace add fcarrar/pitcrew
/plugin install pitcrew@pitcrew
```

**Or from a clone** (skills linked into `~/.claude/skills/`, scripts into `~/.local/bin/`):

```bash
git clone https://github.com/fcarrar/pitcrew.git
cd pitcrew && ./bin/install.sh
```

The plugin installs the skills only. For `heavy-run` and `pr-gate`, run `bin/install.sh` from a
clone, or copy them onto your `PATH`. The plugin install is untested so far.

Then:
- copy `templates/config.example.json` to `~/.config/pitcrew/config.json` (or set
  `PITCREW_CONFIG`) and fill in your repos and folders: the skills read it. Put the GitHub logins
  whose review verdicts `pr-gate` trusts in `reviewers`; left empty, only the repo owner's count;
- copy the other templates into a folder your sessions can read (for example `~/work/agent-org/`),
  fill in `ORG.md`, and point each lead's brief at `RULES.md`.

## Start small

You don't need the whole organisation on day one.

1. **Just the gate:** put `heavy-run` in front of local builds, and merge only through
   `/pr-review` and `bin/pr-gate`.
2. **One feature:** `/plan-goal` a multi-repo feature, then `/goal` it in a background session.
3. **One lead:** start a feature lead from `templates/briefs/lead.md` with a status file and a
   keep-alive cron. Read its headline instead of its transcript.
4. **The organisation:** add a bug lead and a watch lead, and let an orchestrator write your two
   daily updates.

## Principles

- **State lives in files, not messages.** Every session can die; its status file and brief rebuild
  it.
- **Decide operational things; ask about product.** Agents start, fix, merge and close on their
  own. You decide what to build, launches, and money rules.
- **Prove it the way a user meets it.** The whole journey, on every surface, before a PR opens.
- **Ship dark, launch on purpose.** Production changes nobody can see are routine; visible ones
  are your call.
- **Keep a lesson, drop the war story.** Rules carry the rule and the reason.

## Repo layout

```
pitcrew/
├── README.md
├── LICENSE                         # MIT
├── CONTRIBUTING.md
├── .claude-plugin/
│   ├── plugin.json                 # plugin manifest
│   └── marketplace.json            # lets `/plugin marketplace add` find it
├── skills/
│   ├── plan-goal/SKILL.md          # planner
│   ├── plan-goal/GOAL-SPEC.md      # PLAN.md + SPRINT.md format, readiness checklist
│   ├── goal/SKILL.md               # leader
│   ├── review-goal/SKILL.md        # inspector
│   └── pr-review/SKILL.md          # fresh reviewer (the merge gate)
├── bin/
│   ├── install.sh                  # link skills and scripts from a clone
│   ├── heavy-run                   # machine-wide build-slot limiter
│   └── pr-gate                     # may this PR merge?
├── templates/
│   ├── RULES.md                    # the rules every lead loads
│   ├── ORG.md                      # your organisation: levels, accounts, cap
│   ├── briefs/lead.md
│   ├── briefs/worker.md
│   ├── status-file.md
│   ├── daily-update.md
│   ├── crons.md                    # keep-alive and update prompts
│   └── config.example.json         # repos and folders the skills read
├── docs/
│   ├── ORGANISATION.md
│   ├── MERGE-GATE.md
│   ├── RELEASES.md
│   └── MANY-SESSIONS.md
└── tests/
    └── test_heavy_run.sh
```

## History

pitcrew began in mid-2026 as thirteen loop skills sharing one issue board. They worked, but every
loop reported to one person, so adding agents added load. That design is in the git history.

## License

MIT — see [LICENSE](LICENSE).
