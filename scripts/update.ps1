<#
.SYNOPSIS
    Updates installed agents and skills from this repository.
.DESCRIPTION
    Replaces only files that you have not edited since they were installed. Files are backed up first.
    Edited files are reported as conflicts and left alone unless you use -IncludeModified.
    It does not run Git. Run git pull first to get the latest version.
.PARAMETER Scope
    Global (default) or Project.
.PARAMETER ProjectPath
    The project folder. Required when Scope is Project.
.PARAMETER IncludeModified
    Also offers to replace locally modified files, asking for each one.
.PARAMETER Force
    With -IncludeModified, replaces modified files without asking. They are still backed up.
.PARAMETER ClaudeHome
    Overrides the global folder. The default is CLAUDE_CONFIG_DIR if set, otherwise .claude in your user folder.
.PARAMETER BackupRoot
    Where replaced files are saved. The default is claude-toolkit-backups in your user folder.
.EXAMPLE
    .\scripts\update.ps1 -WhatIf
    Shows what would be updated and changes nothing.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateSet('Global', 'Project')][string]$Scope = 'Global',
    [string]$ProjectPath,
    [switch]$IncludeModified,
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

function Get-UpdateState {
    # Compares three versions of one file: repository, installed, and as originally installed.
    param([string]$Relative, [string]$RepoRoot, [string]$Root, [hashtable]$Manifest)
    $installed = Join-Path $Root $Relative
    if (Test-HasLink $Root $installed) { return 'Linked' }
    if (-not (Test-Path -LiteralPath $installed -PathType Leaf)) { return 'Added' }
    $repoHash = Get-ContentHash (Join-Path $RepoRoot $Relative)
    $installedHash = Get-ContentHash $installed
    if ($installedHash -eq $repoHash) { return 'Current' }
    if (-not $Manifest.ContainsKey($Relative)) { return 'Untracked' }
    if ($installedHash -eq $Manifest[$Relative]) { return 'Outdated' }
    if ($Manifest[$Relative] -eq $repoHash) { return 'LocalEdit' }
    return 'Conflict'
}

$repoRoot = Split-Path -Parent $PSScriptRoot
$root = Get-ClaudeRoot -Scope $Scope -ProjectPath $ProjectPath -ClaudeHome $ClaudeHome
$BackupRoot = Get-FullPath $BackupRoot
Assert-BackupRoot $BackupRoot $root
if (-not (Test-Path -LiteralPath $root)) { throw "Nothing is installed at $root. Run install.ps1 first." }
$items = @(Get-ToolkitItems $repoRoot)
$manifest = Read-Manifest $root
$report = @()
$backupFolder = $null
$changed = $false
$why = @{
    LocalEdit = 'You edited it, and the repository has no newer version'
    Conflict  = 'You edited it, and the repository also changed'
    Untracked = 'Differs, and no install record exists'
}

Write-Host "Source:    $repoRoot"
Write-Host "Installed: $root ($Scope)"

foreach ($item in $items) {
    if (-not (Test-Path -LiteralPath (Join-Path $root $item.Path))) {
        $report += [pscustomobject]@{ File = $item.Path; Status = 'Not installed'; Detail = 'Run install.ps1 to add it' }
        continue
    }
    foreach ($relative in $item.Files) {
        $status = ''
        $detail = ''
        try {
            $state = Get-UpdateState $relative $repoRoot $root $manifest
            $write = $state -in @('Outdated', 'Added')
            if ($state -eq 'Current') {
                $status = 'Up to date'
                $hash = Get-ContentHash (Join-Path $root $relative)
                if ($manifest[$relative] -ne $hash) { $manifest[$relative] = $hash; $changed = $true }
            }
            elseif ($state -eq 'Linked') { $status = 'Skipped'; $detail = 'Installed file is a link' }
            elseif (-not $write) {
                $status = if ($state -eq 'LocalEdit') { 'Skipped' } else { 'Conflict' }
                $detail = $why[$state]
                if ($IncludeModified) {
                    $write = $Force -or $WhatIfPreference -or
                        $PSCmdlet.ShouldContinue("Back up and replace ${relative}?", $why[$state])
                }
            }
            if ($write) {
                if ($PSCmdlet.ShouldProcess((Join-Path $root $relative), 'Back up and update')) {
                    if ($state -ne 'Added') {
                        if (-not $backupFolder) { $backupFolder = New-BackupFolder $BackupRoot 'pre-update' $Scope }
                        Copy-FileSafely -Source (Join-Path $root $relative) -Root $backupFolder -Relative $relative
                    }
                    Copy-FileSafely -Source (Join-Path $repoRoot $relative) -Root $root -Relative $relative
                    $manifest[$relative] = Get-ContentHash (Join-Path $root $relative)
                    $changed = $true
                    $status = 'Updated'
                    $detail = if ($state -eq 'Added') { 'New file' } else { '' }
                }
                else { $status = 'Would update'; $detail = 'Preview or declined' }
            }
        }
        catch { $status = 'Failed'; $detail = $_.Exception.Message }
        $report += [pscustomobject]@{ File = $relative; Status = $status; Detail = $detail }
    }
}

# Files that were installed before but are no longer in the repository. They are never deleted.
$known = @($items | ForEach-Object { $_.Files })
foreach ($relative in @($manifest.Keys | Sort-Object)) {
    if ($relative -notin $known -and (Test-Path -LiteralPath (Join-Path $root $relative))) {
        $report += [pscustomobject]@{ File = $relative; Status = 'Retired'; Detail = 'No longer in the repository. Delete it yourself if unwanted' }
    }
}

if ($changed -and -not $WhatIfPreference) { Save-Manifest $root $manifest }

Write-Report 'Update report' $report @('File', 'Status', 'Detail')
if ($backupFolder) { Write-Host "  Previous versions were saved in: $backupFolder" }
if (@($report | Where-Object { $_.Status -eq 'Conflict' }).Count -and -not $IncludeModified) {
    Write-Host '  To review conflicts one at a time, run again with -IncludeModified.'
}
if ($WhatIfPreference) { Write-Host '  Preview only. Nothing was changed.' }
if (@($report | Where-Object { $_.Status -eq 'Failed' }).Count) { exit 1 }
exit 0
