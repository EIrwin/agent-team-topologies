---
title: Composing Topologies
parent: Guides
nav_order: 3
has_toc: true
---

# Composing Topologies

Topologies are primitives, not monoliths. Quality-Gated showed composition first as an explicit overlay, and the principle is general: you can chain topologies in sequence (pipeline) or run several team shapes side by side under one lead. One platform constraint shapes all of it: **Claude Code teammates cannot spawn teammates**, so every spawn -- including each phase's team -- is made by the lead.

## The principle

The lead is the only spawner: it creates every teammate and gates work with hooks. Composition works because topologies describe **team shapes**, not rigid configurations -- but the composition is always coordinated by the lead, never by a teammate.

Two supported composition patterns:

1. **Pipelining** -- one topology's output feeds the next topology's input (Explorers → Hypotheses)
2. **Overlaying** -- a topology layers on top of another (Quality-Gated on anything)

A third shape, **side-by-side workstreams**, runs several team shapes at once under one lead (Recipe 3). What is not supported is **nesting** -- a teammate slot running its own topology internally: Claude Code teammates cannot spawn teammates.

---

## Recipe 1: Feature Pod + Review Board

**Scenario:** Ship a full-stack feature, then review each layer through specialist lenses.

**Shape:** Feature Pod runs FE/BE/QA in parallel → on completion, lead spawns a Review Board where each reviewer gets one layer's output.

```mermaid
graph LR
    subgraph build["Phase 1: Build"]
        Lead1[Lead] --> FE[Frontend]
        Lead1 --> BE[Backend]
        Lead1 --> QA[QA]
    end

    subgraph review["Phase 2: Review"]
        Lead2[Lead] --> SecRev[Security<br/>Reviewer]
        Lead2 --> PerfRev[Performance<br/>Reviewer]
        Lead2 --> TestRev[Test<br/>Reviewer]
    end

    build -->|integration complete| review
```

**Spawn prompt:**

```text
Create an agent team to implement <feature>.

Phase 1 — Feature Pod:
- Frontend teammate: UI + state + integration points
- Backend teammate: API + data model + validations
- QA teammate: tests, edge cases, verification script
First task: define the contract (API, payloads, acceptance criteria).
Parallelize implementation by layer and reconverge for integration.

Phase 2 — Review Board (after integration passes):
Spawn three reviewers:
- Security implications across all layers
- Performance impact (queries, bundle size, API latency)
- Test coverage & correctness
Synthesize into a single review with must-fix vs nice-to-have.
```

**Why compose here:** The Feature Pod gets the feature built fast, but a single reviewer would miss cross-cutting concerns. The Review Board ensures each layer gets scrutinized through distinct lenses before the work ships.

---

## Recipe 2: Parallel Explorers → Competing Hypotheses

**Scenario:** Explore an unfamiliar codebase, then debate the best architectural approach based on what you find.

**Shape:** Explorers map the system → findings feed into Hypotheses where investigators debate the approach.

```mermaid
graph LR
    subgraph discover["Phase 1: Discover"]
        Lead1[Lead] --> E1[Explorer:<br/>Data Flow]
        Lead1 --> E2[Explorer:<br/>Auth System]
        Lead1 --> E3[Explorer:<br/>Test Strategy]
    end

    subgraph debate["Phase 2: Debate"]
        Lead2[Lead] --> H1[Hypothesis A]
        Lead2 --> H2[Hypothesis B]
        Lead2 --> H3[Hypothesis C]
        H1 <-.->|debate| H2
        H2 <-.->|debate| H3
    end

    discover -->|synthesis report| debate
```

**Spawn prompt:**

```text
Phase 1 — Parallel Explorers:
Create a team to map how <system> works.
Spawn 3 explorers:
- Explorer A: trace the request flow end-to-end
- Explorer B: identify data model + persistence layer
- Explorer C: find failure modes, tests, edge cases
Each delivers: 10 bullets + 8 most important file paths. Then synthesize.

Phase 2 — Competing Hypotheses (after synthesis):
Using the exploration findings, spawn 3 investigators to debate:
"What is the best approach to <goal>?"
Each proposes an approach, argues for it, and actively disproves alternatives.
End with: consensus approach, trade-offs acknowledged, implementation outline.
```

**Why compose here:** Exploring without a goal produces maps that gather dust. Debating without understanding produces uninformed opinions. The pipeline ensures the debate is grounded in real codebase knowledge.

---

## Recipe 3: Orchestrator-Only with parallel workstreams

**Scenario:** Complex project where each workstream needs a different team shape.

**Shape:** Orchestrator lead assigns workstreams → the lead applies each workstream's team shape itself: a dashboard pod (FE/BE/QA teammates), a config queue (self-claiming workers), and a single docs teammate, all in one team.

```mermaid
graph TD
    Lead[Orchestrator Lead<br/>Delegate Mode]

    subgraph wsA["Workstream A: dashboard (pod shape)"]
        FE_A[Frontend]
        BE_A[Backend]
        QA_A[QA]
    end

    subgraph wsB["Workstream B: config migration (queue shape)"]
        W1[Worker 1]
        W2[Worker 2]
        W3[Worker 3]
    end

    subgraph wsC["Workstream C: docs"]
        WC[Single Worker]
    end

    Lead --> FE_A
    Lead --> BE_A
    Lead --> QA_A
    Lead --> W1
    Lead --> W2
    Lead --> W3
    Lead --> WC
```

**Spawn prompt:**

```text
Create an agent team for <project>. Lead coordinates only (delegate mode).

Workstream A — new dashboard feature (Feature Pod shape):
- Frontend teammate: dashboard UI components
- Backend teammate: dashboard API endpoints
- QA teammate: dashboard tests
First task of the workstream: define the contract, then parallelize by layer.

Workstream B — migrate 30 config files (Task Queue shape):
- Workers who self-claim one config file at a time from the task list.

Workstream C — update documentation:
- One teammate; no coordination needed.

Lead decomposes every workstream into one shared task graph, keeps each
workstream's tasks independent, and synthesizes across workstreams.
```

**Why compose here:** The orchestrator keeps the big picture while each workstream still gets the team shape that fits its work. Workstream A needs layered parallelism (Feature Pod), Workstream B needs throughput on independent items (Task Queue), and Workstream C is simple enough for a single agent. All teammates are spawned by the one lead over one shared task list -- teammates never spawn other teammates.

---

## Recipe 4: Competing Hypotheses → Risky Refactor

**Scenario:** Production bug with unclear root cause. Once identified, the fix touches core systems and must be safe.

**Shape:** Hypotheses team debates root cause → winning hypothesis flows into Risky Refactor (architect plans fix, implementer executes under review).

```mermaid
graph LR
    subgraph investigate["Phase 1: Investigate"]
        Judge[Lead<br/>Judge] --> H1[Hypothesis 1]
        Judge --> H2[Hypothesis 2]
        Judge --> H3[Hypothesis 3]
        H1 <-.->|debate| H2
        H2 <-.->|debate| H3
    end

    subgraph fix["Phase 2: Fix Safely"]
        Approver[Lead<br/>Approver]
        Arch[Architect]
        Impl[Implementer]
        Rev[Reviewer]
        Approver -.-> Arch
        Arch -->|plan approved| Impl
        Impl -->|done| Rev
    end

    investigate -->|root cause + fix plan| fix
```

**Spawn prompt:**

```text
Phase 1 — Competing Hypotheses:
Users report: "<symptom>".
Spawn 3 investigators to debate root cause.
Each proposes a hypothesis, gathers evidence, and tries to disprove alternatives.
End with: consensus root cause, reproducer, and fix outline.

Phase 2 — Risky Refactor (after root cause confirmed):
Spawn an architect to produce a detailed fix plan.
Approval criteria: tests included, rollback plan, risk analysis.
After approval, spawn an implementer + reviewer.
Implementer executes the plan; reviewer validates against it.
```

**Why compose here:** Jumping straight to a fix for an ambiguous bug risks fixing the wrong thing. Jumping straight to debate without structure risks an untested fix in a critical system. The pipeline ensures you understand the problem (Hypotheses) before you carefully fix it (Risky Refactor).

---

## When NOT to compose

{: .warning }
> Composition adds coordination overhead. Keep it simple unless complexity is justified.

- **If a phase's topology would only have 1 teammate**, use a subagent instead of a full topology. A "Review Board" with one reviewer is just a reviewer.
- **If phases don't genuinely need different team shapes**, run one topology end-to-end. Don't pipeline just because you can.
- **Watch cost**: composition multiplies token burn. A Feature Pod (4 agents) followed by a Review Board (4 agents) is 8 agents over the session, and side-by-side workstreams run concurrently. Make sure the quality gain justifies the spend.
- **No nested teams**: teammates cannot spawn teammates, so a topology cannot run inside a teammate slot. If a phase needs its own team, end the current phase and let the lead spawn the next one; if it needs a genuinely separate team, run it as its own Claude Code session and coordinate across sessions.
