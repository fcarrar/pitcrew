# Dark releases, and who runs what in production

Agents ship to production themselves when nothing a user can see changes. Everything visible waits
for you.

## Ship dark

A feature that spans several PRs, or could reach production before it's ready, goes behind a switch
from its **first PR**, on **every** surface:

- backend routes, and the tools an assistant can call, with their descriptions;
- the public API route and its spec;
- CLI commands and SDK methods;
- dashboard navigation and docs navigation.

A backend flag alone is not enough. A feature switched off in the backend but still advertised in
the docs, the spec and the CLI is half-shipped.

**Toggle lifecycle:**
- Default **off**. On only in dev and local config.
- Never in production or production-like config (a staging environment that others test against counts).
- **Launching means removing the toggle:** a cleanup PR makes each gated path unconditional, and the
  normal dev → production promotion ships it.

## What agents ship themselves

A release whose changes are all **proven on dev** and either stay dark in production (behind a
switch that is off there) or change nothing a user can see (a bug fix, hardening, internal config).
The agent merges the deploy, runs additive migrations right before it, watches the rollout, and
lists what shipped in its report.

**It asks you first for:**
- a **launch** (a switch turned on or removed, a feature becoming visible);
- a **destructive migration** (a drop, rename, type change or data rewrite);
- a **breaking change** on a surface (a removed or renamed field, route, tool, command or webhook);
- a change to **how money is charged or refunded**.

One ask, in plain words, with the list of what ships.

| Action | Agents run it | Stays with you |
|---|---|---|
| Deploys | Dark or additive releases | A breaking change on a surface |
| Migrations | Additive ones, right before their deploy | Destructive ones |
| Infrastructure | Apply, after a fresh plan from the merged default branch | A plan that destroys or replaces something stateful |
| Cluster | Reads, restarts, rolling back a bad release | Deletes, patches, anything touching secrets |
| Secrets and env vars | — | All of them |

## Before any production release, list what ships

Every PR between the version live in production and the one you'll promote: number, title, author,
ticket. Flag each PR you didn't make, each that adds or changes a launch toggle, each whose ticket
isn't done, and each that adds a secret reference not yet seeded in production. A release otherwise
carries whatever reached the default branch.

## Order

- Dev first, verified, then production. Never production first, even under time pressure.
- A change across several repos: deploy and verify each on dev before any production promotion.
- **Migrations right before their code.** A service that refuses to boot when the database holds a
  migration its image lacks can't start older pods or roll back once a migration runs early.
- **Config that only a newer binary accepts** ships after that binary is deployed, in a second PR.
- A triggered deploy isn't deployed until it has landed. Check.

## Two rules that keep it safe

- **Dev is test data.** A dev feature processes all dev data. Put the guard at the production
  boundary: the switch off outside dev, a test target, and a test that production config can't
  write. Tenant or email allowlists on dev only make the feature harder to test.
- **An irreversible script gets a dry run against real output.** A script that deletes, destroys or
  drops gets a `DRY_RUN` mode and runs once in it against the real CLI's output before anyone runs
  it for real. Normalise enums from CLI output (a tool may print `enabled` where you expected
  `ENABLED`), act only on an explicit state, and never touch the latest or current object.
