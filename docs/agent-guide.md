# Agent guide

Claude often picks an agent from its description. To be certain, name it: "Use the test-engineer agent to ...".

A subagent does not see your whole conversation. Include the goal, the files or folder, and any limits.

## Choosing an agent

| You want to | Agent | It returns |
|---|---|---|
| Plan a project or large feature | `project-architect` | Architecture, decisions, risks and phases |
| Build or fix a page | `frontend-developer` | Working interface, checks run, open issues |
| Add a 3D scene | `3d-web-specialist` | Scene, asset table, performance budget |
| Build or fix an API | `backend-developer` | Endpoints, changed files, test results |
| Add an LLM, RAG or voice feature | `ai-integration-specialist` | Pipeline, evaluation, latency and cost |
| Design a schema or speed up a query | `database-specialist` | Schema, migration, rollback, evidence |
| Test a feature or reproduce a bug | `test-engineer` | Tests, real results, defects |
| Check for vulnerabilities | `security-reviewer` | Ranked findings and fixes |
| Prepare a release | `devops-deployment` | Docker, pipeline, deployment and rollback steps |
| Apply for an AI, software or data job | `ai-career-resume-specialist` | Fit verdict, tailored documents, gaps |
| Find or prepare for a motorsport role | `f1-career-specialist` | Checked openings, eligibility, portfolio plan |
| Work on AgriFero | `agri-commerce-specialist` | Explained implementation steps |
| Price, propose or manage client work | `freelance-business-specialist` | Recommendation, pricing, client documents |

## Similar agents

- **Architect or developer?** The architect decides the design and writes no code. Developers implement it.
- **Backend or AI integration?** Ordinary endpoints go to backend. Anything where model quality, prompts or retrieval matters goes to AI integration.
- **Backend or database?** Using an existing schema is backend work. Changing the schema, or fixing a slow query, is database work.
- **Tests or security?** `test-engineer` checks that it works. `security-reviewer` checks how it could be abused.
- **AI career or F1 career?** Use the F1 agent for motorsport, simulation and race data employers, and the other one for everything else.
- **AgriFero or general e-commerce?** The agent knows the AgriFero context. The `ecommerce-development` skill fits any store.

## Combining agents

For a full feature, ask for the steps in order and review each result:

1. `project-architect` for the plan
2. `database-specialist` for the schema
3. `backend-developer`, then `frontend-developer`
4. `test-engineer`
5. `security-reviewer`
6. `devops-deployment`

A small fix usually needs only one agent, or none.

## Approvals

Agents are instructed to stop before deployments, destructive database work, spending, sending and publishing. They describe the action and wait. Read the command before you approve it.
