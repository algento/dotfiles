# Install the agent CLIs on Windows and add their shared settings. Safe to run again.
#   - Claude Code, Codex CLI and Antigravity CLI: official installers, only when missing
#   - jq (needed by the Claude status line)
#   - user PATH entry for ~/.local/bin
#   - ~/.claude: status line script and the settings keys that are not set yet
[CmdletBinding()]
param(
    [switch]$DryRun,
    [string]$RepoRoot,
    [string]$HomeDir = $HOME,
    [string]$LocalAppData = $env:LOCALAPPDATA,
    # Leave the user PATH alone (used by the tests).
    [switch]$SkipPath
)

$ErrorActionPreference = 'Stop'
if (-not $RepoRoot) { $RepoRoot = Split-Path -Parent $PSScriptRoot }
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$utf8 = New-Object Text.UTF8Encoding $false
# A shell opened before an install still has the old PATH; append the saved one.
$env:Path = @($env:Path, [Environment]::GetEnvironmentVariable('Path', 'Machine'), [Environment]::GetEnvironmentVariable('Path', 'User')) -join ';'

$tools = @(
    @{ Name = 'claude'; Exe = Join-Path $HomeDir '.local\bin\claude.exe'; Url = 'https://claude.ai/install.ps1' }
    @{ Name = 'codex'; Exe = Join-Path $LocalAppData 'Programs\OpenAI\Codex\bin\codex.exe'; Url = 'https://chatgpt.com/codex/install.ps1' }
    @{ Name = 'agy'; Exe = Join-Path $LocalAppData 'agy\bin\agy.exe'; Url = 'https://antigravity.google/cli/install.ps1' }
)

foreach ($tool in $tools) {
    if ((Test-Path -LiteralPath $tool.Exe) -or (Get-Command $tool.Name -ErrorAction SilentlyContinue)) {
        Write-Host "installed: $($tool.Name)"
        continue
    }
    if ($DryRun) { Write-Host "would install: $($tool.Name) from $($tool.Url)"; continue }
    Write-Host "installing: $($tool.Name)"
    # A child process, so that an installer calling exit does not stop this script.
    & powershell -NoProfile -ExecutionPolicy Bypass -Command "irm '$($tool.Url)' | iex"
    if ($LASTEXITCODE -ne 0) { throw "$($tool.Name) installer failed ($LASTEXITCODE)" }
}

if (Get-Command jq -ErrorAction SilentlyContinue) { Write-Host 'installed: jq' }
elseif ($DryRun) { Write-Host 'would install: jq (winget jqlang.jq)' }
else {
    & winget install --id jqlang.jq --exact --source winget
    if ($LASTEXITCODE -ne 0) { throw "jq install failed ($LASTEXITCODE)" }
}

if (-not $SkipPath) {
    $bin = Join-Path $HomeDir '.local\bin'
    $key = Get-Item 'HKCU:\Environment'
    # Keep %VARIABLES% in the stored value as they are.
    $path = [string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
    $entries = @($path -split ';' | Where-Object { $_ })
    $expanded = @($entries | ForEach-Object { [Environment]::ExpandEnvironmentVariables($_).TrimEnd('\') })
    if ($expanded -contains $bin) { Write-Host 'PATH has ~/.local/bin' }
    elseif ($DryRun) { Write-Host "would add to user PATH: $bin" }
    else {
        Set-ItemProperty 'HKCU:\Environment' -Name Path -Value (($entries + $bin) -join ';') -Type ExpandString
        # Tell running programs that the environment changed.
        [Environment]::SetEnvironmentVariable('DOTFILES_REFRESH', $null, 'User')
        Write-Host "added to user PATH: $bin (open a new terminal)"
    }
}

function Backup-File([string]$File) {
    $folder = Join-Path $HomeDir ".dotfiles-backup\$stamp\claude"
    New-Item -ItemType Directory -Force $folder | Out-Null
    Copy-Item -LiteralPath $File -Destination $folder
    Write-Host "backed up: $(Split-Path -Leaf $File)"
}

$claudeDir = Join-Path $HomeDir '.claude'
$source = Join-Path $RepoRoot 'platform-configs\macos\agents\.claude\statusline-command.sh'
$target = Join-Path $claudeDir 'statusline-command.sh'
# Bash needs LF line endings even when the checkout uses CRLF.
$text = [IO.File]::ReadAllText($source) -replace "`r`n", "`n"
if ((Test-Path -LiteralPath $target) -and ([IO.File]::ReadAllText($target) -ceq $text)) {
    Write-Host 'same: statusline-command.sh'
}
elseif ($DryRun) { Write-Host 'would copy: statusline-command.sh' }
else {
    New-Item -ItemType Directory -Force $claudeDir | Out-Null
    if (Test-Path -LiteralPath $target) { Backup-File $target }
    [IO.File]::WriteAllText($target, $text, $utf8)
    Write-Host 'copied: statusline-command.sh'
}

# Add only missing keys. Permission settings are deliberately not managed here.
$settingsFile = Join-Path $claudeDir 'settings.json'
$exists = Test-Path -LiteralPath $settingsFile
$settings = if ($exists) { [IO.File]::ReadAllText($settingsFile) | ConvertFrom-Json } else { [pscustomobject]@{} }
$wanted = [ordered]@{
    theme      = 'auto'
    statusLine = [pscustomobject]@{ type = 'command'; command = 'bash ~/.claude/statusline-command.sh' }
}
$added = @($wanted.Keys | Where-Object { -not $settings.PSObject.Properties[$_] })
if ($added.Count -eq 0) { Write-Host 'settings.json: nothing to add' }
elseif ($DryRun) { Write-Host "would add to settings.json: $($added -join ', ')" }
else {
    foreach ($name in $added) { $settings | Add-Member -NotePropertyName $name -NotePropertyValue $wanted[$name] }
    New-Item -ItemType Directory -Force $claudeDir | Out-Null
    if ($exists) { Backup-File $settingsFile }
    [IO.File]::WriteAllText($settingsFile, ((ConvertTo-Json $settings -Depth 32) + "`n"), $utf8)
    Write-Host "added to settings.json: $($added -join ', ')"
}
