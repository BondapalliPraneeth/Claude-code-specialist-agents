# Claude Code Specialist Agents

A toolkit of 13 specialist subagents and 10 skills for [Claude Code](https://code.claude.com/docs), with PowerShell scripts to install, update, back up and restore them on Windows.

It covers software development, AI integration, job applications, Formula 1 careers, e-commerce and freelancing.

## Agents and skills

- An **agent** is a specialist that Claude hands a task to. It works in its own context, with its own tools, and reports back.
- A **skill** is a repeatable procedure that Claude follows, with steps, templates and safety rules.

Use an agent when you want a specialist to own a piece of work. Use a skill when you want a task done the same reliable way each time. Some agents use a skill when it is installed.

### Agents

| Agent | Use it for |
|---|---|
| [project-architect](agents/project-architect.md) | Architecture, folder structure, technology choices, phased plans (read-only) |
| [frontend-developer](agents/frontend-developer.md) | React, TypeScript and Tailwind interfaces |
| [3d-web-specialist](agents/3d-web-specialist.md) | Three.js and React Three Fiber scenes |
| [backend-developer](agents/backend-developer.md) | FastAPI, Node.js and Express services and APIs |
| [ai-integration-specialist](agents/ai-integration-specialist.md) | LLM features, RAG, agents and voice AI |
| [database-specialist](agents/database-specialist.md) | PostgreSQL, MongoDB, vector search, migrations |
| [test-engineer](agents/test-engineer.md) | Unit, integration and end-to-end tests |
| [security-reviewer](agents/security-reviewer.md) | Security reviews without file changes |
| [devops-deployment](agents/devops-deployment.md) | Docker, CI/CD, hosting and rollback |
| [ai-career-resume-specialist](agents/ai-career-resume-specialist.md) | AI, software and data job applications |
| [f1-career-specialist](agents/f1-career-specialist.md) | Formula 1 and motorsport technology careers |
| [agri-commerce-specialist](agents/agri-commerce-specialist.md) | The AgriFero Solutions agriculture store |
| [freelance-business-specialist](agents/freelance-business-specialist.md) | Freelance offers, pricing and clients |

### Skills

| Skill | Use it for |
|---|---|
| [readme-generator](skills/readme-generator/SKILL.md) | A README based on the real repository |
| [resume-tailoring](skills/resume-tailoring/SKILL.md) | Fitting a resume to one job, without inventing facts |
| [job-description-analysis](skills/job-description-analysis/SKILL.md) | Requirements, match and gaps |
| [job-application-tracking](skills/job-application-tracking/SKILL.md) | A private CSV tracker |
| [freelance-proposal-writer](skills/freelance-proposal-writer/SKILL.md) | Proposals for a real client brief |
| [freelance-project-planner](skills/freelance-project-planner/SKILL.md) | Milestones, estimates, change requests, handover |
| [ecommerce-development](skills/ecommerce-development/SKILL.md) | Building an online store in stages |
| [project-documentation](skills/project-documentation/SKILL.md) | Architecture, setup, API and handover documents |
| [project-automation](skills/project-automation/SKILL.md) | Scripts and scheduled jobs with preview mode |
| [video-production-workflow](skills/video-production-workflow/SKILL.md) | Planning short AI-assisted videos |

## Quick start

You need Windows 11, Git and [Claude Code](https://code.claude.com/docs). The scripts work with the built-in Windows PowerShell 5.1.

```powershell
git clone https://github.com/BondapalliPraneeth/Claude-code-specialist-agents.git
cd Claude-code-specialist-agents

# See what would happen
.\scripts\install.ps1 -WhatIf

# Install for all your projects
.\scripts\install.ps1
```

To install for one project only:

```powershell
.\scripts\install.ps1 -Scope Project -ProjectPath "C:\Projects\my-app"
```

An existing agent or skill that differs is reported and left alone. See [Installation](docs/installation.md) for conflicts and common problems.

## Use

Ask in normal language, or name the agent:

```text
Use the project-architect agent to plan a booking app with FastAPI and React.
```

Start a skill with a slash:

```text
/readme-generator
```

There are more prompts in [Usage examples](examples/usage-examples.md).

## Make it yours

Some files contain the author's own context. If you are someone else, edit these before you install:

- `agents/ai-career-resume-specialist.md` and `agents/f1-career-specialist.md`: the "Candidate starting context" section
- `agents/freelance-business-specialist.md`: the "Service context" section
- `agents/agri-commerce-specialist.md`: the "Known project context" section

Keep your full resume, contact details and job tracker outside this repository.

## Documentation

- [Installation](docs/installation.md): install, update and uninstall
- [Architecture](docs/architecture.md): how the parts fit together
- [Agent guide](docs/agent-guide.md) and [Skills guide](docs/skills-guide.md)
- [Backup and restore](docs/backup-and-restore.md)
- [Moving to another laptop](docs/laptop-migration.md)
- [Security](docs/security.md): protecting keys and private data
- [Contributing](CONTRIBUTING.md) and [Changelog](CHANGELOG.md)

## What GitHub does and does not store

GitHub stores this repository: agents, skills, scripts and documents. It does not store your Claude Code installation, login, settings, chat history, local databases, installed software or API keys. Set those up separately on each computer.

## Limits

- Agents and skills are instructions, not guarantees. Review important output, commands and applications yourself.
- Permission prompts in Claude Code are your main protection. These files do not replace them.
- The scripts are for Windows. On macOS or Linux, copy `agents` and `skills` into `~/.claude` by hand.

## Licence

[MIT](LICENSE)
