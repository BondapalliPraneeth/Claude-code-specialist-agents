# Installation

## Before you start

- Windows 11 with Windows PowerShell 5.1 or PowerShell 7
- A current version of Git
- Claude Code, installed and signed in

Run every command from the repository folder, the one that contains `agents` and `skills`.

## Install for all projects

```powershell
.\scripts\install.ps1 -WhatIf   # preview
.\scripts\install.ps1           # install
```

Files go to `agents` and `skills` inside `%USERPROFILE%\.claude`. If the `CLAUDE_CONFIG_DIR` environment variable is set, that folder is used instead. You can also choose the folder with `-ClaudeHome`.

## Install for one project

```powershell
.\scripts\install.ps1 -Scope Project -ProjectPath "C:\Projects\my-app"
```

Files go to `C:\Projects\my-app\.claude`. Commit that folder if your team should share them.

If the same name exists in both places, Claude Code uses the **project** version of an agent but the **personal** version of a skill. Install in one place to avoid confusion.

## When a file already exists

| Existing file | Result |
|---|---|
| Same as this repository | Reported as already current |
| Different | Reported as a conflict and left alone |
| A link to another folder | Skipped |

To resolve conflicts:

```powershell
.\scripts\install.ps1 -OnConflict Prompt    # ask for each one
.\scripts\install.ps1 -OnConflict Replace   # replace all of them
```

In both cases the old version is first saved in `%USERPROFILE%\claude-toolkit-backups`.

## Check that it worked

Ask Claude Code: "Which specialist agents and skills do you have?" If some are missing, restart it.

## Update

```powershell
git pull
.\scripts\update.ps1 -WhatIf
.\scripts\update.ps1
```

The installer records a hash of each file in `.specialist-toolkit-manifest.json`. The updater uses it to tell your edits apart from old versions.

| Status | Meaning |
|---|---|
| Up to date | Nothing to do |
| Updated | You had not edited it, so it was backed up and replaced |
| Skipped | You edited it and there is no newer version, or it is a link |
| Conflict | You edited it and the repository changed too, or there is no install record |
| Not installed | Run `install.ps1` to add it |
| Retired | It is no longer in the repository. It is never deleted for you |

To review your edited files one at a time, use `.\scripts\update.ps1 -IncludeModified`. Adding `-Force` replaces them without asking, after a backup.

## Uninstall

There is no uninstall script, so that nothing is removed by accident. Make a backup, then delete only the toolkit's agent files and skill folders from your `.claude` folder, along with `.specialist-toolkit-manifest.json`. The README lists their names.

## Common problems

**"Running scripts is disabled on this system"**: allow local scripts for this window only:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```

If you downloaded a ZIP instead of using Git, read the scripts first, then run `Get-ChildItem .\scripts\*.ps1 | Unblock-File`.

**"Another file also defines the agent"**: two files use the same `name`. Agent names must be unique, so remove or rename one.

**"Target is a link and was left alone"**: that agent or skill points to another folder. Update it there.
