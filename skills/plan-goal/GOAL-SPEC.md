# Goal spec — the contract between the planner and the leader

`/plan-goal` writes two files in a project folder; `/goal` reads them and builds from them. The
format exists so the leader never has to come back and ask.

## File 1 — `PLAN.md`

Decisions, rationale and contracts. The planner writes it; the leader doesn't rewrite it.

```markdown
# <project-folder> — <one-line statement of the goal>

**Project:** <tracker project, if any>
**Tickets:** EX-101, EX-102
**Status:** planned | executing | in review | done
**Repos:** example-api, example-web

## Tickets
| Ticket | Title | What it covers here |

## Done-when coverage
Every `Done when` line of every ticket, mapped to the task that meets it.
| Ticket | Done-when line | Covering task(s) | Kind: code / proof / operator |
A line this goal can't meet is written `DEFERRED — <reason>`, and the ticket won't close.

## Goal
What a user can do afterwards that they couldn't before, and on which surface. Not an
implementation summary.

## Decisions
Locked decisions, with what was rejected and why. One line each.

## Contracts
Every seam where one repo depends on another.
### C1 — <short name>
- **Producer:** <repo> — <endpoint, event or type, and file>
- **Consumers:** <repos>
- **Shape:** exact fields, types, optionality, error codes
- **Source of truth:** the spec, the client type or the migration — never the code being written

## Surfaces
The user's whole journey: every step, on the surface they take it, and what they see.
| Step | Surface | In scope? | How it's exercised, and what the user sees |
A row is `no` only with the human's words and date. Internal services are never surfaces.

## Launch toggles
The toggle, and every surface it gates (routes, tools and their descriptions, the API spec, CLI
commands, navigation, docs). Default off; on only in dev and local; absent from production config.
The PR that removes it is the launch.

## Environment coverage
A ruling for each environment. A dark feature is "dark until launch" outside dev.

## Local integration path
The services and ports the gate brings up, and for every in-scope surface row a local proof or a
named gap (why it can't run on a laptop, and where it will be proven instead).

## Documentation impact
Yes or no, with a reason, for each doc surface: internal architecture, public docs, generated
reference.

## Risks & pitfalls
## Out of scope
Never empty. If nothing is out of scope, the goal isn't bounded.
## Shipping to production
The steps, in order: migrations right before their code, dev first, then a dark production release.
```

## File 2 — `SPRINT.md`

Tasks grouped **by repo**. The repo is the unit of parallelism and ownership; each yields one PR.

```markdown
# <project-folder> — sprint
**Feature branch:** `feature/EX-101-<slug>` (example-api, example-web)   _(only for multi-PR goals)_

## example-api  [depends_on: —]
**Branch:** `ex-101-api`
- [ ] <atomic task> (implements C1)

## example-web  [depends_on: example-api]
**Branch:** `ex-101-web`
- [ ] <atomic task> (consumes C1)

## PRs
## Integration gate
```

Use `depends_on` only for an order no contract can remove, chiefly migration before code. If every
repo depends on the one before it, you wrote a sequence, not a plan.

## Readiness checklist

The planner runs this before handing off. Any failed line means the plan isn't ready.

1. Every task belongs to exactly one repo, and every repo is in `config.json`.
2. Every cross-repo dependency is a written contract or an explicit `depends_on`.
3. Every contract names producer, consumers, exact shape, and a source of truth that isn't the code
   being written.
4. `## Surfaces` is the whole user journey; every `no` carries the human's words and date.
5. `## Local integration path` has a local proof or a named gap for every in-scope surface row. An
   API call doesn't prove a page or an email.
6. `## Documentation impact` has a verdict on every row.
7. `## Done-when coverage` accounts for every `Done when` line of every ticket.
8. Nothing in `SPRINT.md` depends on a decision that isn't locked.
9. `## Out of scope` is not empty.
10. `## Environment coverage` rules on every environment.
11. `## Launch toggles` covers every surface, defaults off, and names the launch PR.
