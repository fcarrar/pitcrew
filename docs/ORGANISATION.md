# The organisation: orchestrator, leads, workers

The limit on how many agents you can run is not tokens. It's the human's attention. If every agent
reports to you, each new agent adds load. This organisation keeps your load flat: nothing depends on
you reading every update.

## Three levels

```mermaid
flowchart TB
    H([You])
    O["Orchestrator<br/><i>your one channel</i>"]
    subgraph Leads
        B["🐛 Bug lead<br/><i>every bug, filing to closed</i>"]
        W["👁️ Watch lead<br/><i>prod watches, daily test replay</i>"]
        F1["🚀 Feature lead<br/><i>one per planned feature</i>"]
        F2["🚀 Feature lead"]
    end
    subgraph Workers
        w1[worker]:::w
        w2[worker]:::w
        w3[worker]:::w
        w4[reviewer]:::w
    end
    H <-->|"planning, 2 updates a day"| O
    O <-->|"hard stops only"| B & W & F1 & F2
    B --> w1
    F1 --> w2 & w3
    F1 --> w4
    W -.->|"files bugs in the tracker"| B
    classDef w fill:#f4f4f4,stroke:#999,color:#333
```

| Level | What it is | Talks to |
|---|---|---|
| **Orchestrator** | One long-lived session. It plans with you, starts leads, decides operational questions they raise, and writes two updates a day. | You, and the leads |
| **Leads** | Named background sessions, one per area: bugs, production watches, and one per planned feature. Each owns its area end to end, merges, and ships dark. | The orchestrator, only for a hard stop or a discovery the plan missed |
| **Workers** | Short-lived: a subagent on the smaller model for one coding task, a fresh reviewer for one PR head, or a worker session for a longer task. | Their lead |

**Who decides what.** Leads decide operational things themselves: start, fix, merge, rerun, close,
and design inside the planned scope. You decide what to build, what a feature must solve, launches,
money rules, and anything a permission check refused.

**Bugs and watches hand off through the tracker.** The watch lead files a bug; the bug lead picks it
up from the board. No message is needed.

## Status files instead of messages

State lives in files and the tracker. Each lead keeps one status file
([`templates/status-file.md`](../templates/status-file.md)). Line 2 is a headline of at most two
sentences, so a status check is one command:

```
$ head -2 status/*.md
==> status/bug-lead.md <==
**Headline:** 3 bugs open, 1 fix waiting on review; next: ship the date-parsing fix dark.
==> status/feature-checkout.md <==
**Headline:** All 3 PRs reviewed clean; waiting for your go to merge (decision 1 below).
```

*(Illustrative output, not a real project.)*

```mermaid
sequenceDiagram
    participant L as Lead
    participant S as status/lead.md
    participant O as Orchestrator
    participant H as You
    L->>S: updates headline, In flight, Needs the human
    Note over L,S: at every change, and before each update
    O->>S: head -2 status/*.md (morning, afternoon)
    O->>O: decides what's operational
    O->>H: update: numbered decisions first
    H->>O: "1 yes, 2 go"
    O->>L: passes the answer on
```

## What reaches you

- **Two updates a day** ([`templates/daily-update.md`](../templates/daily-update.md)). Each opens
  with the decisions you must take, numbered and self-contained, then what shipped, what's ready to
  launch and what's blocked. You answer by number.
- **Between updates,** only a production incident, a security event, or an action only you can take
  that blocks work today.
- **Planning is a conversation.** Back and forth is wanted while deciding what to build. Once a
  build is decided, your input is minimal.

## Building a feature: planner, leader, inspector

A feature lead builds through three skills:

```mermaid
flowchart LR
    T[Tickets or a topic] --> P["/plan-goal<br/><b>planner</b>"]
    P -->|"PLAN.md + SPRINT.md<br/>contracts between repos"| G["/goal<br/><b>leader</b>"]
    G -->|"one agent per repo"| R1[repo A] & R2[repo B] & R3[repo C]
    R1 & R2 & R3 --> I{{"integration gate<br/>assembled feature, every surface"}}
    I --> PR["one PR per repo,<br/>opened at once"]
    PR --> FR["/pr-review<br/>fresh reviewer per head"]
    PR --> RG["/review-goal<br/><b>inspector</b><br/>the set as one unit"]
    FR & RG --> GO([your go]) --> M[merge, dev, dark to prod]
```

- **The planner** writes the contracts between repos before any code exists, so parallel agents
  don't guess different shapes.
- **The leader** proves the assembled feature, on every surface a user touches, before it opens
  any PR.
- **The inspector** asks whether the union of PRs delivers the feature, which no per-PR review can.
