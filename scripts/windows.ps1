# Copy-based sync for the Windows 11 settings (no symlinks, no admin rights).
#   status : compare this machine with the repository
#   apply  : repository -> machine (existing files are backed up first)
#   backup : machine -> repository (refused when a file looks sensitive)
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateSet('status', 'apply', 'backup')]
    [string]$Action,
    [switch]$DryRun,
    [string]$RepoRoot,
    [string]$HomeDir = $HOME,
    [string]$AppData = $env:APPDATA,
    [string]$LocalAppData = $env:LOCALAPPDATA,
    [string]$BackupRoot,
    [string]$DocumentsDir = [Environment]::GetFolderPath('MyDocuments'),
    [string]$StartupDir = [Environment]::GetFolderPath('Startup')
)

$ErrorActionPreference = 'Stop'
if (-not $RepoRoot) { $RepoRoot = Split-Path -Parent $PSScriptRoot }
if (-not $BackupRoot) { $BackupRoot = Join-Path $HomeDir '.dotfiles-backup' }
$source = Join-Path $RepoRoot 'platform-configs\windows11'
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

$items = @(
    @{ Name = 'vscode\settings.json'; Target = Join-Path $AppData 'Code\User\settings.json' }
    @{ Name = 'git\.gitconfig'; Target = Join-Path $HomeDir '.gitconfig' }
    @{ Name = 'git\.gitignore'; Target = Join-Path $HomeDir '.gitignore' }
    @{ Name = 'autohotkey\win2mac.ahk'; Target = Join-Path $DocumentsDir 'AutoHotkey\win2mac.ahk' }
    @{ Name = 'wezterm\.wezterm.lua'; Target = Join-Path $HomeDir '.wezterm.lua' }
    @{ Name = 'windows-terminal\settings.json'; App = $true
       Target = Join-Path $LocalAppData 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json' }
    @{ Name = 'powertoys\settings.json'; App = $true
       Target = Join-Path $LocalAppData 'Microsoft\PowerToys\settings.json' }
    @{ Name = 'powertoys\FindMyMouse\settings.json'; App = $true
       Target = Join-Path $LocalAppData 'Microsoft\PowerToys\FindMyMouse\settings.json' }
    @{ Name = 'powertoys\MouseHighlighter\settings.json'; App = $true
       Target = Join-Path $LocalAppData 'Microsoft\PowerToys\MouseHighlighter\settings.json' }
    @{ Name = 'powertoys\Shortcut Guide\settings.json'; App = $true
       Target = Join-Path $LocalAppData 'Microsoft\PowerToys\Shortcut Guide\settings.json' }
)

# Patterns that must never reach this (public) repository.
$sensitive = @(
    'gh[pousr]_[A-Za-z0-9]{20,}|github_pat_\w{20,}|\bsk-[A-Za-z0-9_-]{20,}|AKIA[0-9A-Z]{16}'
    '-----BEGIN [A-Z ]*PRIVATE KEY-----'
    '://[^/\s"]+:[^/\s"]+@'                                           # password in URL
    '(?i)"[^"\r\n]*(token|secret|password|api_?key)[^"\r\n]*"\s*:\s*"[^"]+"'
    '(?i)[a-z]:(\\|\\\\|/)+Users(\\|\\\\|/)+'                         # user profile path
    '(?m)^\s*\[credential'                                            # private hosts
)

function Get-Text([string]$Path) {
    return ([IO.File]::ReadAllText($Path) -replace "`r`n", "`n")
}

function Get-State($Item) {
    $repoFile = Join-Path $source $Item.Name
    if (-not (Test-Path -LiteralPath $Item.Target)) { return 'missing' }
    if ((Get-Text $repoFile) -ceq (Get-Text $Item.Target)) { return 'same' }
    return 'differs'
}

function Get-GitEntries([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return }
    $lines = & git config --file $Path --list
    if ($LASTEXITCODE -ne 0) { throw "git config could not read $Path" }
    foreach ($line in $lines) {
        $key, $value = $line -split '=', 2
        [pscustomobject]@{ Key = $key; Value = $value }
    }
}

# Keep account, credential and other machine-only values in ~/.gitconfig.local.
function Save-LocalGitValues($Item) {
    $local = Join-Path $HomeDir '.gitconfig.local'
    $known = @(Get-GitEntries (Join-Path $source $Item.Name)) + @(Get-GitEntries $local)
    $keys = @($known | ForEach-Object { $_.Key })
    # A different account on this machine wins over the one in the repository.
    $move = @(Get-GitEntries $Item.Target | Where-Object {
        $entry = $_
        $keys -notcontains $entry.Key -or ($entry.Key -like 'user.*' -and
            -not ($known | Where-Object { $_.Key -eq $entry.Key -and $_.Value -ceq $entry.Value }))
    })
    if ($move.Count -eq 0) { return }
    $names = ($move | ForEach-Object { $_.Key -replace '://.*\.', '://<host>.' } | Select-Object -Unique) -join ', '
    Write-Host "keep in ~/.gitconfig.local: $names"
    if ($DryRun) { return }
    foreach ($entry in $move) {
        & git config --file $local --add $entry.Key $entry.Value
        if ($LASTEXITCODE -ne 0) { throw "git config could not write $local" }
    }
}

function Backup-Target($Item) {
    $copy = Join-Path $BackupRoot (Join-Path $stamp $Item.Name)
    New-Item -ItemType Directory -Force (Split-Path -Parent $copy) | Out-Null
    Copy-Item -LiteralPath $Item.Target -Destination $copy
    Write-Host "backed up: $copy"
}

$blocked = 0
foreach ($item in $items) {
    $repoFile = Join-Path $source $item.Name
    $state = Get-State $item
    Write-Host ('{0,-8} {1} <-> {2}' -f $state, $item.Name, $item.Target)
    if ($Action -eq 'status' -or $state -eq 'same') { continue }
    # Do not create folders for an app that has not been installed and started yet.
    if ($Action -eq 'apply' -and $item.App -and -not (Test-Path -LiteralPath (Split-Path -Parent $item.Target))) {
        Write-Host "skipped (start the app once first): $($item.Name)"
        continue
    }

    if ($Action -eq 'apply') {
        if ($item.Name -eq 'git\.gitconfig') { Save-LocalGitValues $item }
        if ($DryRun) { Write-Host "would apply: $($item.Name)"; continue }
        if ($state -eq 'differs') { Backup-Target $item }
        New-Item -ItemType Directory -Force (Split-Path -Parent $item.Target) | Out-Null
        Copy-Item -LiteralPath $repoFile -Destination $item.Target -Force
        Write-Host "applied: $($item.Name)"
    }
    else {
        if ($state -eq 'missing') { continue }
        $text = Get-Text $item.Target
        if ($sensitive | Where-Object { $text -match $_ }) {
            Write-Host "blocked: $($item.Name) looks sensitive; edit the repository file by hand"
            $blocked++
            continue
        }
        if ($DryRun) { Write-Host "would back up: $($item.Name)"; continue }
        [IO.File]::WriteAllText($repoFile, $text, (New-Object Text.UTF8Encoding $false))
        Write-Host "saved to repository: $($item.Name)"
    }
}
# Start win2mac at sign-in. An existing shortcut (for example to a compiled exe) is kept.
function Update-Startup {
    $script = Join-Path $DocumentsDir 'AutoHotkey\win2mac.ahk'
    $existing = @(Get-ChildItem -Path $StartupDir -Filter 'win2mac*.lnk' -ErrorAction SilentlyContinue)
    if ($existing.Count -gt 0) {
        $target = (New-Object -ComObject WScript.Shell).CreateShortcut($existing[0].FullName).TargetPath
        if ($target -like '*.exe') { Write-Host "note: startup runs $(Split-Path -Leaf $target); recompile it with Ahk2Exe after script changes" }
        return
    }
    if ($DryRun) { Write-Host 'would create startup shortcut: win2mac.lnk'; return }
    New-Item -ItemType Directory -Force $StartupDir | Out-Null
    $link = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $StartupDir 'win2mac.lnk'))
    $link.TargetPath = $script
    $link.Save()
    Write-Host 'created startup shortcut: win2mac.lnk'
}

if ($Action -eq 'apply') { Update-Startup }
if ($blocked) { exit 2 }
