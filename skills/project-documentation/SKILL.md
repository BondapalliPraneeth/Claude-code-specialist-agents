---
name: project-documentation
description: Writes architecture documents, setup guides, API references, troubleshooting guides, changelogs and handover notes from the real state of a project. Use when the user needs technical documentation beyond a README, is handing over a project, or wants existing documents checked against the code.
argument-hint: "[document type] [topic or path]"
---

# Project Documentation

Write documents that help a specific reader complete a specific task, and that match the project as it is today.

## When to use

- Creating, updating or checking documents in a project.

For the main repository README, use `readme-generator`.

## Workflow

1. **Identify the reader and purpose**: new developer, API user, operator, client or future maintainer.
2. **Read existing documents.** Update the right one and avoid creating a second version.
3. **Gather evidence** from code, configuration, tests, migrations, CI and Git history. Note the source of each important statement.
4. **Label the status** when it is not obvious: *implemented*, *partial*, *planned*. Planned items need a source, such as an issue or the user's statement.
5. **Write** using the matching outline.
6. **Verify.** Run safe commands, open links, compare endpoints and variables with the code. List what was not checked.
7. **Show changes** to existing documents before replacing or removing content.

## Document outlines

**Architecture**: purpose, context, components, data flow, storage, external services, key decisions with reasons, security, known limits. Use a Mermaid diagram when three or more parts interact.

**Setup guide**: requirements with versions, install, configuration, database, run, confirm it works, common errors. Include Windows commands where they differ.

**API reference**: base URL, authentication, then for each endpoint the method, path, access, parameters, request, responses, errors and an example. If the project generates OpenAPI, link to it and do not duplicate it.

**Troubleshooting**: exact symptom or message, likely cause, how to check, fix, how to prevent. Include only problems that were seen or that follow clearly from the code.

**Changelog**: Keep a Changelog style, with version, date, and Added, Changed, Deprecated, Removed, Fixed and Security. Describe the effect on users, and do not paste commit messages. Use semantic versioning: major for breaking changes, minor for compatible features, patch for fixes.

**Handover**: current state, access and owners, how to run and deploy, environment variable names, scheduled jobs, backups, running costs, known issues, unfinished work, first steps for the next person.

## Writing rules

- Put the most needed information first. Use short sentences and one instruction per step.
- Say what the reader should see after an important step.
- Explain why a choice was made when the code cannot show it.
- Use placeholders that are clearly not real values.

## Output

- The document in the project's documentation folder, following its existing style.
- A short note: sources used, commands verified, unverified statements, and conflicts between documents and code.

## Safety boundaries

- Do not document features, endpoints, results or decisions that do not exist. Ask, or mark them as unknown.
- Never include secrets, private URLs, personal data or confidential client details. Note only where a credential is kept.
- Do not delete or overwrite documents without approval.
- Do not publish, commit or push.
