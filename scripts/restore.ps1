<#
.SYNOPSIS
    Restores Claude Code agents and skills from a backup.
.DESCRIPTION
    Shows the plan, asks for confirmation, saves the current versions, then restores.
    It never deletes files that are not in the backup. Without -BackupPath it lists the available backups.
.PARAMETER BackupPath
    A backup folder, or the name of a folder inside BackupRoot.
.PARAMETER Scope
    Global (default) or Project.
.PARAMETER ProjectPath
    The project folder. Required when Scope is Project.
.PARAMETER Force
    Skips the confirmation question. Current versions are still saved first.
.PARAMETER ClaudeHome
    Overrides the global folder. The default is CLAUDE_CONFIG_DIR if set, otherwise .claude in your user folder.
.PARAMETER BackupRoot
    Where backups are kept. The default is claude-toolkit-backups in your user folder.
.EXAMPLE
    .\scripts\restore.ps1
    Lists the available backups.
.EXAMPLE
    .\scripts\restore.ps1 -BackupPath backup-20260101-120000-000-global -WhatIf
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string]$BackupPath,
    [ValidateSet('Global', 'Project')][string]$Scope = 'Global',
    [string]$ProjectPath,
    [switch]$Force,
    [string]$ClaudeHome,
    [string]$BackupRoot = (Join-Path $env:USERPROFILE 'claude-toolkit-backups')
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

#region Shared helpers
# This block is identical in install, update, backup and restore, so each script works alone.

function Get-ClaudeRoot {
    # Returns the folder that holds the agents and skills folders for the chosen scope.
    param([string]$Scope, [string]$ProjectPath, [string]$ClaudeHome)
    if ($Scope -eq 'Project') {
        if ($ClaudeHome) { throw '-ClaudeHome applies only to the Global scope.' }
        if (-not $ProjectPath) { throw 'Use -ProjectPath to name the project folder when -Scope is Project.' }
        if (-not (Test-Path -LiteralPath $ProjectPath -PathType Container)) { throw "Project folder not found: $ProjectPath" }
        return (Join-Path (Resolve-Path -LiteralPath $ProjectPath).ProviderPath '.claude')
    }
    if ($ProjectPath) { throw '-ProjectPath needs -Scope Project.' }
    if ($ClaudeHome) { return (Get-FullPath $ClaudeHome) }
    if ($env:CLAUDE_CONFIG_DIR) { return (Get-FullPath $env:CLAUDE_CONFIG_DIR) }
    return (Join-Path $env:USERPROFILE '.claude')
}

function Get-FullPath {
    param([string]$Path)
    $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    return [System.IO.Path]::GetFullPath($full)
}

function Test-InsidePath {
    param([string]$Parent, [string]$Child)
    $p = [System.IO.Path]::GetFullPath($Parent).TrimEnd('\') + '\'
    $c = [System.IO.Path]::GetFullPath($Child)
    return $c.StartsWith($p, [System.StringComparison]::OrdinalIgnoreCase)
}

function Test-IsLink {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    return ((Get-Item -LiteralPath $Path -Force).LinkType -in @('SymbolicLink', 'Junction'))
}

function Test-HasLink {
    # True if the target, or any folder between it and the root, is a link to somewhere else.
    param([string]$Root, [string]$Path)
    $stop = [System.IO.Path]::GetFullPath($Root).TrimEnd('\')
    $current = [System.IO.Path]::GetFullPath($Path)
    while ($current -and $current.Length -gt $stop.Length) {
        if (Test-IsLink $current) { return $true }
        $current = Split-Path -Parent $current
    }
    return $false
}

function Get-ContentHash {
    # SHA-256 of the text with CRLF and lone CR line endings normalised to LF, so the same file
    # hashes the same on Windows, macOS and Linux whatever line endings Git or an editor wrote.
    param([string]$Path)
    $latin1 = [System.Text.Encoding]::GetEncoding(28591)
    $text = $latin1.GetString([System.IO.File]::ReadAllBytes($Path)).Replace("`r`n", "`n").Replace("`r", "`n")
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { return ([System.BitConverter]::ToString($sha.ComputeHash($latin1.GetBytes($text)))).Replace('-', '') }
    finally { $sha.Dispose() }
}

function Get-SafeFiles {
    # Lists files under a folder without entering links, hidden folders or dependency folders.
    param([string]$Folder)
    $skip = @('node_modules', 'venv', '__pycache__')
    foreach ($entry in (Get-ChildItem -LiteralPath $Folder -Force)) {
        if ($entry.LinkType -in @('SymbolicLink', 'Junction')) { continue }
        if ($entry.PSIsContainer) {
            if ($entry.Name.StartsWith('.') -or $entry.Name -in $skip) { continue }
            Get-SafeFiles $entry.FullName
        }
        else { $entry }
    }
}

function Copy-FileSafely {
    # Copies one file to root + relative path, and refuses any path that leaves the root.
    param([string]$Source, [string]$Root, [string]$Relative)
    $target = Join-Path $Root $Relative
    if (-not (Test-InsidePath $Root $target)) { throw "Unsafe path refused: $Relative" }
    if (Test-HasLink $Root $target) { throw "Target is a link and was left alone: $Relative" }
    $folder = Split-Path -Parent $target
    if (-not (Test-Path -LiteralPath $folder)) {
        New-Item -ItemType Directory -Path $folder -Force -WhatIf:$false -Confirm:$false | Out-Null
    }
    Copy-Item -LiteralPath $Source -Destination $target -Force -WhatIf:$false -Confirm:$false
    if ((Get-ContentHash $Source) -ne (Get-ContentHash $target)) { throw "Copy check failed: $Relative" }
}

function New-BackupFolder {
    param([string]$BackupRoot, [string]$Prefix, [string]$Scope)
    $name = '{0}-{1}-{2}' -f $Prefix, (Get-Date -Format 'yyyyMMdd-HHmmss-fff'), $Scope.ToLowerInvariant()
    $path = Join-Path $BackupRoot $name
    if (Test-Path -LiteralPath $path) { throw "Backup folder already exists: $path" }
    New-Item -ItemType Directory -Path $path -Force -WhatIf:$false -Confirm:$false | Out-Null
    return $path
}

function Assert-BackupRoot {
    # A backup inside the agents or skills folder would be loaded by Claude Code as a duplicate.
    param([string]$BackupRoot, [string]$Root)
    foreach ($kind in @('agents', 'skills')) {
        $folder = Join-Path $Root $kind
        if ($BackupRoot -eq $folder -or (Test-InsidePath $folder $BackupRoot)) {
            throw "The backup folder must not be inside $folder"
        }
    }
}

function Get-ToolkitItems {
    # One entry per agent file and per skill folder in the repository.
    param([string]$RepoRoot)
    $agents = Join-Path $RepoRoot 'agents'
    $skills = Join-Path $RepoRoot 'skills'
    foreach ($folder in @($agents, $skills)) {
        if (-not (Test-Path -LiteralPath $folder -PathType Container)) { throw "Repository folder not found: $folder" }
    }
    foreach ($file in (Get-ChildItem -LiteralPath $agents -Filter '*.md' -File)) {
        [pscustomobject]@{ Type = 'Agent'; Name = $file.BaseName; Path = "agents\$($file.Name)"; Files = @("agents\$($file.Name)") }
    }
    foreach ($folder in (Get-ChildItem -LiteralPath $skills -Directory)) {
        if (-not (Test-Path -LiteralPath (Join-Path $folder.FullName 'SKILL.md'))) { continue }
        $files = @(Get-SafeFiles $folder.FullName | ForEach-Object { $_.FullName.Substring($RepoRoot.TrimEnd('\').Length + 1) })
        [pscustomobject]@{ Type = 'Skill'; Name = $folder.Name; Path = "skills\$($folder.Name)"; Files = $files }
    }
}

function Read-Manifest {
    # The manifest stores the hash of each file as it was installed, to detect later edits.
    param([string]$Root)
    $result = @{}
    $path = Join-Path $Root '.specialist-toolkit-manifest.json'
    if (Test-Path -LiteralPath $path) {
        try {
            $data = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json
            foreach ($entry in $data.files.PSObject.Properties) { $result[$entry.Name] = [string]$entry.Value }
        }
        catch {
            Write-Warning 'The install manifest cannot be read. Changed files will be treated as local modifications.'
            $result = @{}
        }
    }
    return $result
}

function Save-Manifest {
    param([string]$Root, [hashtable]$Files)
    $ordered = [ordered]@{}
    foreach ($key in ($Files.Keys | Sort-Object)) { $ordered[$key] = $Files[$key] }
    $json = [ordered]@{ toolkit = 'claude-code-specialist-agents'; updated = (Get-Date -Format 's'); files = $ordered } | ConvertTo-Json -Depth 4
    [System.IO.File]::WriteAllText((Join-Path $Root '.specialist-toolkit-manifest.json'), $json)
}

function Write-Report {
    param([string]$Title, [object[]]$Rows, [string[]]$Columns)
    Write-Host ''
    Write-Host $Title -ForegroundColor Cyan
    if (@($Rows).Count -eq 0) { Write-Host '  Nothing to report.'; return }
    $Rows | Format-Table -Property $Columns -AutoSize | Out-String -Width 200 | Write-Host
    foreach ($group in ($Rows | Group-Object Status | Sort-Object Name)) {
        Write-Host ('  {0}: {1}' -f $group.Name, $group.Count)
    }
}
#endregion Shared helpers

function Resolve-BackupFolder {
    # Accepts a full path or a folder name inside the backup root, and checks its contents.
    param([string]$BackupPath, [string]$BackupRoot, [string]$Root)
    $named = Join-Path $BackupRoot (Split-Path -Leaf $BackupPath)
    $folder = if ($BackupPath -notmatch '[\\/]' -and (Test-Path -LiteralPath $named -PathType Container)) { $named } else { Get-FullPath $BackupPath }
    if (-not (Test-Path -LiteralPath $folder -PathType Container)) { throw "Backup folder not found: $folder" }
    if ($folder.TrimEnd('\') -eq $Root.TrimEnd('\')) { throw 'The backup and the destination are the same folder.' }
    $parts = @('agents', 'skills' | Where-Object { Test-Path -LiteralPath (Join-Path $folder $_) -PathType Container })
    if ($parts.Count -eq 0) { throw "This is not a toolkit backup, because it has no agents or skills folder: $folder" }
    return $folder
}

function Get-RestorePlan {
    # New, Overwrite, Same or Linked for each file in the backup. Other folders are ignored.
    param([string]$BackupFolder, [string]$Root)
    foreach ($kind in @('agents', 'skills')) {
        $folder = Join-Path $BackupFolder $kind
        if (-not (Test-Path -LiteralPath $folder -PathType Container)) { continue }
        foreach ($file in @(Get-SafeFiles $folder)) {
            $relative = $file.FullName.Substring($BackupFolder.TrimEnd('\').Length + 1)
            $target = Join-Path $Root $relative
            $status = 'New'
            if (Test-HasLink $Root $target) { $status = 'Linked' }
            elseif (Test-Path -LiteralPath $target -PathType Leaf) {
                $status = if ((Get-ContentHash $file.FullName) -eq (Get-ContentHash $target)) { 'Same' } else { 'Overwrite' }
            }
            [pscustomobject]@{ File = $relative; Status = $status; Detail = '' }
        }
    }
}

function Restore-PlannedFiles {
    # Saves every current version before changing anything, then restores.
    param([object[]]$Work, [string]$BackupFolder, [string]$Root, [string]$BackupRoot, [string]$Scope)
    $replace = @($Work | Where-Object { $_.Status -eq 'Overwrite' })
    if ($replace.Count) {
        $safety = New-BackupFolder $BackupRoot 'pre-restore' $Scope
        foreach ($entry in $replace) { Copy-FileSafely -Source (Join-Path $Root $entry.File) -Root $safety -Relative $entry.File }
        Write-Host "  Current versions were saved in: $safety"
    }
    foreach ($entry in $Work) {
        try {
            Copy-FileSafely -Source (Join-Path $BackupFolder $entry.File) -Root $Root -Relative $entry.File
            $entry.Status = 'Restored'
        }
        catch { $entry.Status = 'Failed'; $entry.Detail = $_.Exception.Message }
    }
}

$root = Get-ClaudeRoot -Scope $Scope -ProjectPath $ProjectPath -ClaudeHome $ClaudeHome
$BackupRoot = Get-FullPath $BackupRoot
Assert-BackupRoot $BackupRoot $root

if (-not $BackupPath) {
    Write-Host "Backups in $BackupRoot" -ForegroundColor Cyan
    $found = @()
    if (Test-Path -LiteralPath $BackupRoot) { $found = @(Get-ChildItem -LiteralPath $BackupRoot -Directory | Sort-Object LastWriteTime -Descending) }
    if ($found.Count -eq 0) { Write-Host '  None found.' }
    $found | ForEach-Object { Write-Host "  $($_.Name)" }
    Write-Host 'Choose one with -BackupPath NAME. Add -WhatIf to preview it.'
    exit 0
}

$backupFolder = Resolve-BackupFolder $BackupPath $BackupRoot $root
$plan = @(Get-RestorePlan $backupFolder $root)
Write-Host "Backup:      $backupFolder"
Write-Host "Destination: $root ($Scope)"
Write-Report 'Restore plan' $plan @('File', 'Status')

$work = @($plan | Where-Object { $_.Status -in @('New', 'Overwrite') })
if ($work.Count -eq 0) { Write-Host '  There is nothing to restore.'; exit 0 }
if ($WhatIfPreference) { Write-Host '  Preview only. Nothing was changed.'; exit 0 }

$count = @($work | Where-Object { $_.Status -eq 'Overwrite' }).Count
if (-not $Force) {
    $question = "Restore $($work.Count) files to ${root}? This replaces $count current files, which are saved first."
    if (-not $PSCmdlet.ShouldContinue($question, 'Confirm restore')) { Write-Host '  Cancelled. Nothing was changed.'; exit 0 }
}

Restore-PlannedFiles $work $backupFolder $root $BackupRoot $Scope
Write-Report 'Restoration report' $plan @('File', 'Status', 'Detail')
Write-Host '  Files that are not in the backup were left in place.'
if (@($plan | Where-Object { $_.Status -eq 'Failed' }).Count) { exit 1 }
exit 0
