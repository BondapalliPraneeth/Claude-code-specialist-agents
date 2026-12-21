# Skills guide

Start a skill with a slash and its name, or describe the task and let Claude pick it. You can add details after the name:

```text
/job-description-analysis job.txt
```

## The skills

| Skill | Give it | You get |
|---|---|---|
| `readme-generator` | A repository | README, plus a list of verified and unverified commands |
| `resume-tailoring` | Your resume and one job description | Tailored resume, match table, change log |
| `job-description-analysis` | A job posting and your profile | Decision, eligibility, match and gaps |
| `job-application-tracking` | A job, a status change or "review" | Updated private CSV, deadlines, follow-ups |
| `freelance-proposal-writer` | A client brief | Proposal, facts to confirm, risks |
| `freelance-project-planner` | Client requirements or a change request | Milestones, tasks, criteria, estimates |
| `ecommerce-development` | A store feature or stage | Design, code or specification, checklists |
| `project-documentation` | A document type and project | Document and a note on what was checked |
| `project-automation` | A repeated task | Script with preview, logging and undo steps |
| `video-production-workflow` | An idea, platform and length | Script, scene table, asset plan, export checklist |

## Useful sequences

**Job application**: `job-description-analysis`, then `resume-tailoring`, then `job-application-tracking`.

**Freelance project**: `freelance-proposal-writer`, then `freelance-project-planner`, then `project-documentation` for the handover.

**Publishing a repository**: `project-documentation`, then `readme-generator`.

## Your profile

The career skills compare a job with facts about you. Copy [candidate-profile.example.md](../examples/candidate-profile.example.md) to a private folder, fill it in, and tell Claude where it is. Do not commit it to a public repository.

## What the skills will not do

They do not invent experience, clients, results or features. They do not submit applications, send proposals or publish anything without your approval. Missing facts appear as `[confirm: ...]`, which you should resolve before using the document.
