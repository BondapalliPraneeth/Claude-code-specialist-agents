<#
.SYNOPSIS
    Installs the specialist agents and skills for Claude Code.
.DESCRIPTION
    Copies agents and skills into your global Claude Code folder, or into one project.
    Existing files that differ are never replaced unless you choose it, and are backed up first.
.PARAMETER Scope
    Global (default) installs for all your projects. Project installs into ProjectPath\.claude.
.PARAMETER ProjectPath
    The project folder. Required when Scope is Project.
.PARAMETER OnConflict
    What to do when a different version already exists.
    Skip (default) leaves it alone. Prompt asks for each one. Replace backs it up and replaces it.
.PARAMETER ClaudeHome
    Overrides the global folder. The default is CLAUDE_CONFIG_DIR if set, otherwise .claude in your user folder.
.PARAMETER BackupRoot
    Where replaced files are saved. The default is claude-toolkit-backups in your user folder.
.EXAMPLE
    .\scripts\install.ps1 -WhatIf
    Shows what would be installed and changes nothing.
.EXAMPLE
    .\scripts\install.ps1 -Scope Project -ProjectPath C:\Projects\my-app
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateSet('Global', 'Project')][string]$Scope = 'Global',
    [string]$ProjectPath,
    [ValidateSet('Skip', 'Prompt', 'Replace')][string]$OnConflict = 'Skip',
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

function Get-InstallState {
    # New, Current, Conflict or Linked for one agent or skill.
    param([object]$Item, [string]$RepoRoot, [string]$Root)
    $target = Join-Path $Root $Item.Path
    if (-not (Test-Path -LiteralPath $target)) { return 'New' }
    if (Test-HasLink $Root $target) { return 'Linked' }
    foreach ($relative in $Item.Files) {
        $installed = Join-Path $Root $relative
        if (-not (Test-Path -LiteralPath $installed -PathType Leaf)) { return 'Conflict' }
        if ((Get-ContentHash $installed) -ne (Get-ContentHash (Join-Path $RepoRoot $relative))) { return 'Conflict' }
    }
    return 'Current'
}

function Get-SameNameAgents {
    # Finds other agent files that declare the same name, since Claude Code needs unique names.
    param([object[]]$Items, [string]$Root)
    $folder = Join-Path $Root 'agents'
    if (-not (Test-Path -LiteralPath $folder)) { return }
    $names = @($Items | Where-Object { $_.Type -eq 'Agent' } | ForEach-Object { $_.Name })
    foreach ($file in (Get-ChildItem -LiteralPath $folder -Filter '*.md' -File -Recurse)) {
        $line = Get-Content -LiteralPath $file.FullName -TotalCount 15 | Where-Object { $_ -match '^name:\s*(\S+)' } | Select-Object -First 1
        if (-not $line) { continue }
        $name = ($line -replace '^name:\s*', '').Trim().Trim('"', "'")
        if ($name -in $names -and $file.FullName -ne (Join-Path $folder "$name.md")) {
            [pscustomobject]@{ Name = $name; File = $file.FullName }
        }
    }
}

function Backup-InstalledItem {
    # Saves an exact copy of an installed agent or skill before it is replaced.
    param([object]$Item, [string]$Root, [string]$BackupFolder)
    $target = Join-Path $Root $Item.Path
    $files = if ($Item.Type -eq 'Agent') { @(Get-Item -LiteralPath $target -Force) } else { @(Get-SafeFiles $target) }
    foreach ($file in $files) {
        $relative = $file.FullName.Substring($Root.TrimEnd('\').Length + 1)
        Copy-FileSafely -Source $file.FullName -Root $BackupFolder -Relative $relative
    }
}

function Install-ToolkitItem {
    param([object]$Item, [string]$RepoRoot, [string]$Root, [hashtable]$Manifest)
    foreach ($relative in $Item.Files) {
        Copy-FileSafely -Source (Join-Path $RepoRoot $relative) -Root $Root -Relative $relative
        $Manifest[$relative] = Get-ContentHash (Join-Path $Root $relative)
    }
}

$repoRoot = Split-Path -Parent $PSScriptRoot
$root = Get-ClaudeRoot -Scope $Scope -ProjectPath $ProjectPath -ClaudeHome $ClaudeHome
$BackupRoot = Get-FullPath $BackupRoot
Assert-BackupRoot $BackupRoot $root
$items = @(Get-ToolkitItems $repoRoot)
$manifest = Read-Manifest $root
$report = @()
$backupFolder = $null
$changed = $false

Write-Host "Source:      $repoRoot"
Write-Host "Destination: $root ($Scope)"

foreach ($item in $items) {
    $status = ''
    $detail = ''
    try {
        $state = Get-InstallState $item $repoRoot $root
        $replace = $false
        switch ($state) {
            'Current' {
                $status = 'Already current'
                foreach ($relative in $item.Files) {
                    $hash = Get-ContentHash (Join-Path $root $relative)
                    if ($manifest[$relative] -ne $hash) { $manifest[$relative] = $hash; $changed = $true }
                }
            }
            'Linked' { $status = 'Skipped'; $detail = 'Destination is a link' }
            'Conflict' {
                if ($OnConflict -eq 'Replace') { $replace = $true }
                elseif ($OnConflict -eq 'Prompt' -and -not $WhatIfPreference) {
                    $replace = $PSCmdlet.ShouldContinue("Back up and replace $($item.Path)?", 'A different version is already installed')
                }
                if (-not $replace) { $status = 'Conflict'; $detail = 'Different version kept' }
            }
        }
        if ($state -eq 'New' -or $replace) {
            $action = if ($replace) { 'Back up and replace' } else { 'Install' }
            if ($PSCmdlet.ShouldProcess((Join-Path $root $item.Path), $action)) {
                if ($replace) {
                    if (-not $backupFolder) { $backupFolder = New-BackupFolder $BackupRoot 'pre-install' $Scope }
                    Backup-InstalledItem $item $root $backupFolder
                }
                $changed = $true
                Install-ToolkitItem $item $repoRoot $root $manifest
                $status = if ($replace) { 'Replaced' } else { 'Installed' }
            }
            else { $status = 'Not changed'; $detail = "$action (preview or declined)" }
        }
    }
    catch { $status = 'Failed'; $detail = $_.Exception.Message }
    $report += [pscustomobject]@{ Type = $item.Type; Name = $item.Name; Status = $status; Detail = $detail }
}

if ($changed -and -not $WhatIfPreference -and (Test-Path -LiteralPath $root)) { Save-Manifest $root $manifest }

Write-Report 'Installation report' $report @('Type', 'Name', 'Status', 'Detail')
if ($backupFolder) { Write-Host "  Replaced files were saved in: $backupFolder" }
foreach ($clash in @(Get-SameNameAgents $items $root)) {
    Write-Warning "Another file also defines the agent '$($clash.Name)': $($clash.File)"
}
if (@($report | Where-Object { $_.Status -eq 'Conflict' }).Count) {
    Write-Host '  To review conflicts one at a time, run again with -OnConflict Prompt.'
}
if ($WhatIfPreference) { Write-Host '  Preview only. Nothing was changed.' }
else { Write-Host '  Next, ask Claude Code which specialist agents and skills it has. Restart it if any are missing.' }
if (@($report | Where-Object { $_.Status -eq 'Failed' }).Count) { exit 1 }
exit 0
