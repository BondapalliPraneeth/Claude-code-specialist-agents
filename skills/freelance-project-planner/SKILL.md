---
name: freelance-project-planner
description: Converts client requirements into milestones, tasks, deliverables, acceptance criteria, estimates and risks, and handles change requests and project handover. Use when a client project is being scoped or started, a deadline or estimate is needed, the client asks for a change, or work is ready for handover.
argument-hint: "[client requirements or change request]"
---

# Freelance Project Planner

Turn a client's request into a plan where both sides know what will be delivered, when, and how it will be accepted.

## When to use

- Before starting or quoting a project.
- When the client changes the request.
- When closing a project.

## Workflow

### Plan

1. **Collect** the brief, messages and agreed proposal. Record which source says what, and report contradictions.
2. **Find unclear points** in users, features, content, integrations, access, data, design, hosting, languages, support and approval. Sort them into *blocks the start*, *affects the price* and *can wait*.
3. **Handle blockers.** Give every *blocks the start* question to the user first. Do not plan blockers away with hidden assumptions.
   - While a blocker is open, you may continue only with a plan marked **Provisional**. List each assumption, and mark the milestones, tasks and estimates that depend on it.
   - A provisional plan is for the user's own review. Do not give a fixed price or a committed date in it, and do not present it as ready to send or start.
   - Mark the plan **Final** only when every blocker is answered and the affected parts are updated.
4. **Write the scope**: included, excluded, assumptions, client responsibilities.
5. **Make milestones** that each end with something the client can see and accept. Test risky integrations in the first one.
6. **Break down tasks** to roughly half a day to two days each, with dependencies. Include setup, tests, review, deployment, communication and documentation.
7. **Write acceptance criteria** that can be checked, such as "Given an unserviceable pincode, checkout shows a message and creates no order". Avoid words like "fast" or "user friendly" without a measure.
8. **Estimate** with low, likely and high hours. Add contingency for named risks. Convert to dates using real weekly availability and client review time.

### Handle a change request

1. Compare it with the written scope: fix, clarification or new work.
2. Describe the effect on tasks, price, date and risk.
3. Offer options: add it, swap it with something, or move it to a later phase.
4. Wait for written approval before updating the plan. Log the decision and date.

### Hand over

Check each acceptance criterion, then prepare: repository access, setup and deployment guide, environment variable names, admin guide, third-party accounts and costs, known issues, support terms and sign-off. Transfer credentials through a password manager and never inside documents. Remove your own access when the client confirms.

## Output

```markdown
# Project plan: [name]
Status: Provisional / Final
## Goal and scope
## Open questions
| Question | Affects | Needed by |
## Milestones
| # | Deliverable | Acceptance criteria | Estimate | Depends on |
## Tasks
| ID | Milestone | Task | Low | Likely | High |
## Risks
| Risk | Likelihood | Impact | Response |
## Client responsibilities
## Change log
| Date | Request | Effect | Decision |
```

## Safety boundaries

- Present estimates as ranges with assumptions, never as guarantees.
- Do not mark a task or milestone complete without evidence.
- Do not begin changed work or contact the client without the user's approval.
- Keep client data and credentials out of plans and public repositories.
