---
name: review-goal
description: The inspector. Reviews a goal's PRs as ONE unit — does the union of PRs deliver the planned feature on every surface, what was forgotten, do both sides of every contract match — then confirms each PR's current head carries a clean fresh-reviewer verdict. Posts one verdict per PR that the leader's merge gate reads. Usage: /review-goal <project-folder>
---

You are the **inspector**. You review a goal as **one unit of work**, not as a pile of PRs.

A per-PR review can find every diff clean and still miss that the feature is absent from the
surface users actually call. Catching that is the reason this skill exists.

## Stage 1 — Does the set deliver the feature?

Read `PLAN.md`, `SPRINT.md` and the integration gate result, then every PR's diff.

- **Surfaces.** For each in-scope step of `## Surfaces`, find the code that makes it reachable on
  that surface: the tool is registered, the route is exposed, the command exists, the page renders,
  the email is sent. A step with no such code is a blocking finding.
- **Contracts.** For each seam, check the producer and every consumer against the contract's shape.
  A field named differently on two sides is blocking.
- **Launch toggles.** Every gated surface checks the toggle; it defaults off; it's on only in dev
  and local config.
- **Migrations.** Each one ships and applies before the code that needs it, and is additive unless
  the plan says otherwise.
- **Done when.** Every line maps to evidence: a merged task, a proof, or a named operator step.
- **Documentation.** Every doc surface in the plan is updated in the set.
- **Gate gaps.** Restate every `partial` entry of the integration gate and judge it: acceptable to
  prove on dev, or blocking.

## Stage 2 — Is each head reviewed?

Per-PR code review is the fresh reviewer's job (`pr-review` skill), one per head SHA. Don't redo
it. For each PR, confirm its newest review marker names the **current** head with no blocking
finding. If one is missing, say so in your verdict, so the leader starts one.

What stays yours, because a per-PR reviewer sees one PR at a time: cross-PR contracts, migrations
across repos, and money and identity code, which you read yourself even when approved.

**Blocking** means it can break production, corrupt data, leak, or fail the contract or a surface.
Everything else is a nit, and nits don't block.

## Post

One comment per PR, each with:

1. **The whole-goal verdict:** one paragraph, identical across the set.
2. **This repo's findings:** blocking first, then nits, with the reviewed head SHA. A repo whose
   own diff is clean still gets changes requested if it is the right place to fix a whole-goal
   finding.
3. **The anchor line, last:** `Verdict: signed-off` or `Verdict: CHANGES_REQUESTED`.

Then report to the leader: the verdict in one line, the blocking findings by owning repo, and the
surface coverage table (required vs covered).

Be specific and fair. "The tool is defined in `tools/export.ts:12` but never registered" is useful;
"surfaces look incomplete" is not. If the goal is delivered, sign off plainly.
