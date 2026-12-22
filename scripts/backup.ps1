<#
.SYNOPSIS
    Backs up the installed Claude Code agents and skills.
.DESCRIPTION
    Copies only the agents and skills folders into a new folder with a timestamp in its name.
    Settings, chat history and login data are never read. Files that look like they hold secrets are skipped and listed.
.PARAMETER Scope
    Global (default) or Project.
.PARAMETER ProjectPath
    The project folder. Required when Scope is Project.
.PARAMETER ClaudeHome
    Overrides the global folder. The default is CLAUDE_CONFIG_DIR if set, otherwise .claude in your user folder.
.PARAMETER BackupRoot
    Where backups are saved. The default is claude-toolkit-backups in your user folder.
.EXAMPLE
    .\scripts\backup.ps1
.EXAMPLE
    .\scripts\backup.ps1 -BackupRoot D:\Backups -WhatIf
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateSet('Global', 'Project')][string]$Scope = 'Global',
    [string]$ProjectPath,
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

function Get-SecretReason {
    # Returns why a file should be left out, or nothing. It never returns the matching text.
    param([System.IO.FileInfo]$File)
    $names = @('.env', '.env.*', '*.pem', '*.key', '*.pfx', '*.p12', 'id_rsa*', 'id_ed25519*', '*credentials*.json', '*token*.json', 'secrets.*')
    foreach ($pattern in $names) {
        if ($File.Name -like $pattern -and $File.Name -notin @('.env.example', '.env.sample')) { return 'Secret-like file name' }
    }
    if ($File.Length -gt 5MB) { return 'Larger than 5 MB, so it was not checked' }
    $patterns = @(
        '-----BEGIN [A-Z ]*PRIVATE KEY-----',
        '\bsk-[A-Za-z0-9_-]{20,}',
        '\bAIza[A-Za-z0-9_-]{30,}',
        '\bgh[pousr]_[A-Za-z0-9]{30,}',
        '\bgithub_pat_[A-Za-z0-9_]{30,}',
        '\bAKIA[A-Z0-9]{16}\b',
        '\bxox[abprs]-[A-Za-z0-9-]{10,}',
        '(?i)(api[_-]?key|secret|token|password)["'']?\s*[:=]\s*["''][A-Za-z0-9_\-/+=.]{16,}["'']'
    )
    $text = [System.IO.File]::ReadAllText($File.FullName)
    foreach ($pattern in $patterns) {
        if ($text -match $pattern) { return 'Secret-like content' }
    }
}

$root = Get-ClaudeRoot -Scope $Scope -ProjectPath $ProjectPath -ClaudeHome $ClaudeHome
$BackupRoot = Get-FullPath $BackupRoot
Assert-BackupRoot $BackupRoot $root

$copy = @()
$left = @()
foreach ($kind in @('agents', 'skills')) {
    $folder = Join-Path $root $kind
    if (-not (Test-Path -LiteralPath $folder)) { Write-Warning "Folder not found, so it was skipped: $folder"; continue }
    foreach ($file in @(Get-SafeFiles $folder)) {
        $relative = $file.FullName.Substring($root.TrimEnd('\').Length + 1)
        # Claude manages skills\synced itself and downloads it again from the account.
        if ($relative -like 'skills\synced\*') { continue }
        $reason = Get-SecretReason $file
        if ($reason) { $left += [pscustomobject]@{ File = $relative; Status = 'Left out'; Detail = $reason } }
        else { $copy += [pscustomobject]@{ Source = $file.FullName; Relative = $relative } }
    }
}

Write-Host "Source: $root ($Scope)"
if ($copy.Count -eq 0) {
    Write-Report 'Files left out' $left @('File', 'Detail')
    Write-Host 'There are no files to back up.'
    exit 0
}

$failed = 0
if ($PSCmdlet.ShouldProcess($BackupRoot, "Back up $($copy.Count) files")) {
    $backupFolder = New-BackupFolder $BackupRoot 'backup' $Scope
    foreach ($entry in $copy) {
        try { Copy-FileSafely -Source $entry.Source -Root $backupFolder -Relative $entry.Relative }
        catch { $failed++; Write-Warning "$($entry.Relative): $($_.Exception.Message)" }
    }
    Write-Host ''
    Write-Host 'Backup report' -ForegroundColor Cyan
    Write-Host "  Folder: $backupFolder"
    Write-Host "  Copied: $($copy.Count - $failed)"
    Write-Host "  Failed: $failed"
}
else {
    $copy | ForEach-Object { Write-Host "  $($_.Relative)" }
    Write-Host '  Preview only. No backup was created.'
}
if ($left.Count) { Write-Report 'Files left out' $left @('File', 'Detail') }
Write-Host '  Linked folders, hidden folders, dependency folders and account-synced skills are not included.'
if ($failed) { exit 1 }
exit 0
