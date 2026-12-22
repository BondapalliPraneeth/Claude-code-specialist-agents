# Architecture

## Overview

```mermaid
flowchart LR
    GH[GitHub repository] -->|git clone or pull| Repo[Local repository]
    Repo -->|install.ps1, update.ps1| Global[Global .claude folder]
    Repo -->|"install.ps1 for one project"| Project[Project .claude folder]
    Global -->|backup.ps1| Backup[Backup folder]
    Backup -->|restore.ps1| Global
    Global --> CC[Claude Code]
    Project --> CC
```

The repository is the source of truth. Claude Code reads only the installed copies, so an edit in the repository has no effect until you run `update.ps1`.

## Parts

| Folder | Content |
|---|---|
| `agents/` | One Markdown file for each agent |
| `skills/` | One folder for each skill, containing `SKILL.md` |
| `scripts/` | Install, update, backup and restore |
| `docs/` | Guides |
| `examples/` | Prompts and templates to copy |

## Agent files

The block between the `---` lines holds `name`, `description`, `tools` and `color`. Claude reads the description to decide when to use the agent, and the rest of the file is the agent's instructions.

Every agent has the same sections: Role, Responsibilities, Workflow, Boundaries and Output.

Design choices:

- **Limited tools.** `project-architect` and `security-reviewer` can only read and search files and the web. They have no shell and no file editing tools. An agent's `tools` list allows or removes whole tools and cannot limit a shell to read-only commands, so `security-reviewer` lists the audit commands for you to run instead. The career and freelance agents have no shell. No agent is given email or job application tools.
- **No direct questions.** Claude Code does not let a subagent ask the user something. Each agent returns its questions and approval requests in its report, and the main conversation asks you.
- **No fixed model.** Agents use your normal Claude Code model settings.
- **Independent.** Every agent works without the others. The business agents use a related skill only if it is installed.

## Skill files

Each `SKILL.md` has `name`, `description` and `argument-hint`, followed by When to use, Workflow, Output and Safety boundaries. No skill uses `allowed-tools`, so none of them bypasses your permission prompts.

## Scripts

All four scripts start with the same block of helper functions, so each one works alone. The main safeguards are:

- `-WhatIf` previews every operation.
- Different files are not replaced by default, and are backed up before any replacement.
- Paths that leave the destination, and links, are refused.
- Copies are checked by hash. Line endings are normalised to LF first (CRLF and lone CR become LF), so hashes match across Windows, macOS and Linux.
- Nothing is ever deleted.
