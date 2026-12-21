# Backup and restore

## Create a backup

```powershell
.\scripts\backup.ps1 -WhatIf   # list what would be saved
.\scripts\backup.ps1
```

This saves all your installed agents and skills, not only the ones from this toolkit. The new folder has a name such as `backup-20260101-120000-000-global` and is placed in `%USERPROFILE%\claude-toolkit-backups`.

Use `-BackupRoot "D:\Backups"` for another location, and `-Scope Project -ProjectPath "C:\Projects\my-app"` for a project.

### What is left out

- Settings, login data and chat history, which are never read
- Files whose name or content looks like a secret, and files over 5 MB. These are listed in the report
- Linked folders, hidden folders and dependency folders such as `node_modules`
- `skills\synced`, which Claude manages through your account

The secret check finds common patterns only. Look through a backup before you share it.

## Restore

```powershell
.\scripts\restore.ps1                                      # list backups
.\scripts\restore.ps1 -BackupPath BACKUP-NAME -WhatIf      # preview
.\scripts\restore.ps1 -BackupPath BACKUP-NAME              # restore, after you confirm
```

`-BackupPath` accepts a name from the list or a full path. If you used another `-BackupRoot`, give the same one here. For a project, add `-Scope Project -ProjectPath`.

Restoring replaces files that differ, adds missing ones and leaves everything else in place. Current versions are saved in a `pre-restore-...` folder first. `-Force` skips the question but not that safety copy.

After you restore an older version, `update.ps1` may report it as a local modification. That is expected. Use `-IncludeModified` if you want the repository version again.

## Automatic safety copies

| Folder name | Created by |
|---|---|
| `pre-install-...` | `install.ps1`, before it replaces a conflict |
| `pre-update-...` | `update.ps1`, before it updates files |
| `pre-restore-...` | `restore.ps1`, before it overwrites files |

These are exact copies and are **not** checked for secrets, because leaving a file out would lose your work. To undo an operation, restore the matching folder.

Backups are never deleted automatically. Remove old ones yourself when you no longer need them.
