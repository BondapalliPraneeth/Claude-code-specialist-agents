---
name: readme-generator
description: Creates or updates a README from the real contents of a repository, covering features, installation, configuration, usage, API, deployment and contribution. Use when the user asks for a README, wants an outdated one fixed, or is preparing a repository for GitHub or a portfolio.
argument-hint: "[repository path]"
---

# README Generator

Write a README that a stranger can follow successfully. Every statement must be traceable to a file in the repository or to the user.

## When to use

- A repository has no README, or its README is wrong or thin.
- A project is about to be published or shown to employers or clients.

For longer guides, architecture documents or API references, use `project-documentation`.

## Workflow

1. **Inspect.** List the tracked files, skipping dependencies and build output. Read manifests (`package.json`, `pyproject.toml`, `requirements.txt`, and similar), entry points, routes, tests, Docker and CI files, `.env.example`, the licence and any existing README.
2. **Build a fact list** with the source file for each item: purpose, languages, frameworks, features, commands, ports and environment variable names. A dependency in a manifest does not prove that a feature works. Look for the code that uses it.
3. **Read configuration safely.** Find variable names in code and `.env.example`. Do not open a real `.env`.
4. **Check the commands.** Confirm each one exists in the scripts or tools. Run safe ones if the user agrees, and mark the rest as not verified in your report.
5. **Preserve what exists.** If there is a README, keep correct and hand-written parts, and show the proposed changes. Ask before replacing the file or removing a section.
6. **Write** only the sections that apply, using the structure below.
7. **Verify** links, paths, headings and code blocks against the repository.

## README structure

1. Project name and one plain sentence about what it does and for whom
2. Status, if it is a prototype, demo or in progress
3. Features that exist now, with planned ones in a separate section
4. Tech stack
5. Folder structure, main folders only
6. Requirements and installation
7. Configuration table: variable, purpose, required, example placeholder
8. Usage, with one working example
9. API summary, or a link to the generated documentation
10. Tests
11. Deployment, only if the repository supports it
12. Contributing and licence

Give Windows PowerShell commands as well when they differ from Linux or macOS.

## Output

- The new or updated `README.md`.
- A short report: commands verified, commands not verified, missing information, and mismatches found between the old README and the code.

## Safety boundaries

- Never invent features, screenshots, demo links, badges, benchmarks, users or test results.
- Use placeholders such as `your_api_key_here` for secrets. If you find a real secret in the repository, stop, report its location without its value, and recommend rotating it.
- Do not add a licence statement that does not match the licence file.
- Do not commit or push.
