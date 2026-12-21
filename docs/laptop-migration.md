# Moving to another laptop

GitHub carries the toolkit. Everything personal has to be moved or set up separately.

| Item | How to move it |
|---|---|
| Agents, skills and scripts in this repository | `git clone` |
| Edits you made only in the installed copies | Backup and restore, or commit them here first |
| Your other personal agents and skills | Backup and restore |
| Claude Code and its login | Install it and sign in again |
| API keys | Password manager, or create new ones |
| Databases, Docker volumes, virtual environments | Export or recreate them for each project |
| Resume, job tracker, client files | Private encrypted storage |

## On the old laptop

1. Check for work that is not on GitHub:

   ```powershell
   git status
   .\scripts\update.ps1 -WhatIf
   ```

   The update report shows installed files that you edited.
2. Commit and push the changes that are suitable for a public repository.
3. Run `.\scripts\backup.ps1`, then copy the backup folder to a private drive.

## On the new laptop

1. Install a current version of Git, and Claude Code. Sign in to both.
2. Clone and install:

   ```powershell
   git clone https://github.com/BondapalliPraneeth/Claude-code-specialist-agents.git
   cd Claude-code-specialist-agents
   .\scripts\install.ps1 -WhatIf
   .\scripts\install.ps1
   ```

3. If you need your personal agents and skills, restore the backup:

   ```powershell
   .\scripts\restore.ps1 -BackupPath "D:\Backups\BACKUP-NAME" -WhatIf
   .\scripts\restore.ps1 -BackupPath "D:\Backups\BACKUP-NAME"
   ```

4. Ask Claude Code which specialist agents and skills it has.
5. Create new API keys where needed, and revoke the old laptop's keys before you sell or return it.

If cloning fails with a message about the object format or SHA-256, update Git. This repository uses the newer SHA-256 format, which old versions cannot read.

## Using GitHub every day

Make changes in the repository and not in the installed copies:

1. Edit a file in `agents` or `skills`.
2. Run `.\scripts\update.ps1` and try it.
3. Add a line to `CHANGELOG.md`, commit and push.
4. On your other computers, run `git pull` and `.\scripts\update.ps1`.
