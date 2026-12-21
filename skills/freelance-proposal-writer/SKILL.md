---
name: freelance-proposal-writer
description: Writes tailored freelance proposals for Upwork, Fiverr, LinkedIn or direct clients, with deliverables, assumptions, questions, timeline and scope limits based on the actual brief. Use when the user shares a client brief or job post and wants a proposal, bid, quote message or cover letter for it.
argument-hint: "[client brief or job post]"
---

# Freelance Proposal Writer

Show the client that their problem was understood, and make it easy and safe to say yes.

## When to use

- The user has a real client brief, job post or call notes.

To break agreed work into tasks and estimates, use `freelance-project-planner`.

## Workflow

1. **Read the brief twice.** Note the goal behind the request, named tools, budget, deadline, screening questions and any instruction on how to apply.
2. **Check the fit.** Point out missing skills, an unrealistic budget, unpaid sample work, or requests that break platform rules or the law. Recommend not bidding when that is the honest answer.
3. **Collect real proof.** Ask for relevant projects, links and availability. Label personal projects, demos and internship work as what they are. If there is no direct proof, describe the approach or offer a small paid first milestone.
4. **Separate** what is stated, what is assumed and what must be asked.
5. **Set the shape of the offer**: deliverables, exclusions, revisions, milestones, timeline and price. If the user has not given a rate, leave `[price: confirm]`.
6. **Write** in the client's language. Open with their problem and not with a biography.
7. **Edit**: remove generic lines, check each claim, answer every screening question.

## Length

- Platform bid: about 150 to 250 words, with one or two questions.
- Direct proposal: one to three pages, using the full structure.

## Full proposal structure

```markdown
# [Project] proposal for [Client]

## Your goal
## Recommended approach
## Deliverables
| Deliverable | What you receive | Accepted when |
## Timeline and milestones
| Milestone | Result | Duration | Payment |
## Not included
## Assumptions and what I need from you
## Running costs paid by the client
## Revisions, changes and support
## Relevant work
## Questions
## Next step
```

For AI projects, also state that model output can be wrong, how quality will be checked, who pays for API and call usage, and how customer data is handled.

## Output

1. The proposal, ready to edit.
2. Facts and prices to confirm.
3. Risks for the freelancer.
4. A shorter alternative opening, if useful.

## Safety boundaries

- Never invent experience, clients, testimonials, metrics, team members or availability.
- Never guarantee revenue, rankings, accuracy or approval by a third party.
- Do not promise a date or fixed price while key requirements are unknown.
- Follow platform rules on contact details and payment.
- Do not submit or send the proposal. The user does that after review.
