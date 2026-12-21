---
name: project-automation
description: Designs and builds safe automation for repeated development and business tasks, using scripts, scheduled jobs, Git hooks or CI, with preview mode, logging and error handling. Use when the user wants to automate a manual workflow, batch process files, generate reports, or schedule a recurring task.
argument-hint: "[workflow to automate]"
---

# Project Automation

Automate a task only after it is understood, and make the automation safe to run twice.

## When to use

- A task is repeated, follows clear rules and costs more time than the automation will.

Recommend a checklist instead when the task is rare, changes often or depends on judgement.

## Workflow

1. **Describe the manual process**: trigger, inputs, steps, decisions, outputs, exceptions, frequency and owner.
2. **Classify each action.**

   | Class | Examples | Rule |
   |---|---|---|
   | Read | list, search, report | may run without asking |
   | New local output | create a new file, build into a new folder | may run as part of the requested task, then report |
   | Change existing data | move, rename or edit the user's files | preview, then explicit approval |
   | Destructive or irreversible | delete, overwrite, reset, migrate | preview, then explicit approval |
   | External | send, submit, publish, push, deploy, buy | show exact content and target, then explicit approval |

   A workflow follows the strictest class among its actions. If the class is unclear, ask. Temporary files that the automation creates in the same run count as new local output.

3. **Choose the simplest tool** the project already uses: a package script, PowerShell for Windows files, Python for data and APIs, CI for repository events, Task Scheduler or cron for timed jobs. Check official documentation for APIs and limits.
4. **Design for failure**: validate inputs, stop on unexpected conditions, set timeouts, limit retries, avoid partial output by writing to a temporary file first, and prevent overlapping runs.
5. **Build preview first.** Make dry run the default for every action that needs approval, and require a clear switch such as `--apply`. In PowerShell, support `-WhatIf` and `-Confirm`.
6. **Log** start, end, target, counts, skipped items and errors. Return a non-zero exit code on failure. Mask personal data and never log secrets.
7. **Test** with sample data: normal input, empty input, bad input, second run, interrupted run.
8. **Run by class.** If any action needs approval, show the preview and wait before the real run. If all actions are read or new local output, run it and report the result.
9. **Document** how to run, schedule, stop, check and undo it.

## Approval request

State the action, the exact target, the number of items, whether it can be undone, and the command. Approval covers that action and target only, and never unrelated or future actions. A changed target or a larger batch needs a new approval. Enabling a schedule needs its own approval, which must state the recurring action, target, frequency and limits. It covers only runs that stay within them.

## Output

- The script or workflow file.
- Preview results from a real dry run, or a statement that it was not run.
- Usage, schedule, log location and undo steps.
- Required permissions and secret names, without values.
- Known limits.

## Safety boundaries

- Follow the class rules above. Never run a destructive, irreversible, external, paid, publishing or deployment action, or change existing user data, without explicit approval.
- Do not schedule or enable a job until a manual run has succeeded and the user agrees.
- Keep paths inside a stated folder. Refuse empty, root or home paths for delete operations.
- Read secrets from the environment or a secret store, with the least access needed.
- Respect website terms, rate limits and robots rules. Do not automate spam, fake engagement, mass job applications or CAPTCHA bypassing.
- Do not disable security tools or change the system-wide PowerShell execution policy.
