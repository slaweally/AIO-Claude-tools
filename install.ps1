# AIO-Claude-tools installer for Windows (PowerShell 5.1 or 7).
# One command: installs Ponytail, Graphify, Playwright CLI, TokenEconomizer, Humanizer and Headroom
# for Claude Code, registers them in the project's .claude\settings.json and adds working rules to CLAUDE.md.
#
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/Slaweally/AIO-Claude-tools/main/install.ps1))) -Yes
#
# Options: -Yes  -DryRun  -Uninstall  -Share  -Without a,b  -Dir PATH

param(
  [switch]$Yes,
  [switch]$DryRun,
  [switch]$Uninstall,
  [switch]$Share,
  [string]$Without = '',
  [string]$Dir = (Get-Location).Path
)

$ErrorActionPreference = 'Stop'
$Raw = 'https://raw.githubusercontent.com/Slaweally/AIO-Claude-tools/main'

function Say($m)  { Write-Host "==> $m" -ForegroundColor Cyan }
function Warn($m) { Write-Host "warning: $m" -ForegroundColor Yellow }
function Die($m)  { Write-Host "error: $m" -ForegroundColor Red; exit 1 }
function Have($n) { [bool](Get-Command $n -ErrorAction SilentlyContinue) }
function Want($n) { -not (($Without -split ',') -contains $n) }
function Refresh-Path {
  $env:Path = "$env:USERPROFILE\.local\bin;" + [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
}
function Ask($q) {
  if ($Yes) { return $true }
  $a = Read-Host "$q [y/N]"
  return ($a -match '^(y|yes)$')
}
function Run-Step([string]$label, [scriptblock]$block) {
  if ($DryRun) { Write-Host "[dry-run] $label"; return }
  & $block
}

if (-not (Test-Path -LiteralPath $Dir -PathType Container)) { Die "folder not found: $Dir" }
$Dir = (Resolve-Path -LiteralPath $Dir).Path

# --- locate the helper files (local clone, or download for the one-liner) ---
$Src = $null
if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot 'lib\apply.mjs'))) {
  $Src = $PSScriptRoot
} else {
  $Src = Join-Path ([IO.Path]::GetTempPath()) ('aio-claude-tools-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
  New-Item -ItemType Directory -Path "$Src\lib" -Force | Out-Null
  foreach ($f in 'apply.mjs', 'registry.json', 'claude-block.md') {
    try { Invoke-WebRequest -UseBasicParsing -Uri "$Raw/lib/$f" -OutFile "$Src\lib\$f" }
    catch { Die "could not download lib/$f" }
  }
}

Refresh-Path

if (-not $Uninstall) {
  Say "Project: $Dir"

  if (-not (Have node) -or -not (Have npm)) {
    Say 'Node.js is missing (needed by the installer and Playwright CLI)'
    if (-not (Ask 'Install Node.js LTS with winget now?')) { Die 'Node.js is required' }
    if (-not (Have winget)) { Die 'winget not found. Install Node.js 18+ from https://nodejs.org and run this again.' }
    Run-Step 'winget install OpenJS.NodeJS.LTS' { winget install --id OpenJS.NodeJS.LTS -e --silent --accept-package-agreements --accept-source-agreements }
    Refresh-Path
  }

  if (((Want 'graphify') -or (Want 'headroom')) -and -not (Have uv)) {
    Say 'uv (Python tool installer) is missing'
    if (-not (Ask 'Install uv with winget now?')) { Die 'uv is required for Graphify and Headroom' }
    if (-not (Have winget)) { Die 'winget not found. Install uv from https://docs.astral.sh/uv/ and run this again.' }
    Run-Step 'winget install astral-sh.uv' { winget install --id astral-sh.uv -e --silent --accept-package-agreements --accept-source-agreements }
    Refresh-Path
  }

  if (Want 'graphify') {
    if (Have graphify) { Say 'Graphify: already installed' }
    else { Say 'Graphify: installing'; Run-Step 'uv tool install graphifyy' { uv tool install graphifyy; if ($LASTEXITCODE -ne 0) { Die 'Graphify install failed' } } }
  }

  if (Want 'headroom') {
    if (Have headroom) { Say 'Headroom: already installed' }
    else {
      Say 'Headroom: installing (large download, a few minutes)'
      Run-Step 'uv tool install --python 3.13 "headroom-ai[all]"' { uv tool install --python 3.13 'headroom-ai[all]'; if ($LASTEXITCODE -ne 0) { Die 'Headroom install failed' } }
    }
  }

  if (Want 'playwright') {
    if (Have playwright-cli) { Say 'Playwright CLI: already installed' }
    else { Say 'Playwright CLI: installing'; Run-Step 'npm install -g @playwright/cli@latest' { npm install -g '@playwright/cli@latest'; if ($LASTEXITCODE -ne 0) { Die 'Playwright CLI install failed' } } }
    Refresh-Path

    Say 'Playwright CLI: adding its skill to the project'
    # The CLI edits .gitignore. Undo that unless -Share was given, so git stays clean.
    $before = ''
    $isGit = Test-Path (Join-Path $Dir '.git')
    if ($isGit -and -not $Share) { $before = (git -C $Dir status --porcelain -- .gitignore) -join '' }
    Run-Step "playwright-cli install --skills (in $Dir)" {
      Push-Location $Dir
      try { playwright-cli install --skills } catch { Warn 'playwright-cli install --skills failed; run it yourself in the project' } finally { Pop-Location }
    }
    if (-not $DryRun -and $isGit -and -not $Share -and -not $before) {
      $after = (git -C $Dir status --porcelain -- .gitignore) -join ''
      if ($after -match '^\s*M') { git -C $Dir checkout -- .gitignore }
      elseif ($after -match '^\?\?') { Remove-Item -LiteralPath (Join-Path $Dir '.gitignore') -Force }
    }
  }
}

# --- project files: settings.json, CLAUDE.md, git exclusions ---
if (-not (Have node)) {
  if ($DryRun) { Warn 'node missing: skipping the project step in dry-run'; exit 0 }
  Die 'node not found'
}
$applyArgs = @("$Src\lib\apply.mjs", '--dir', $Dir)
if ($DryRun)    { $applyArgs += '--dry-run' }
if ($Uninstall) { $applyArgs += '--uninstall' }
if ($Share)     { $applyArgs += '--share' }
if ($Without)   { $applyArgs += @('--without', $Without) }
node @applyArgs
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if (-not $Uninstall -and -not $DryRun) {
  Write-Host ''
  Say 'Done. Next:'
  Write-Host "  1. Restart Claude Code in $Dir and trust the folder. It will offer to install the plugins."
  Write-Host '     If it does not, run /plugin marketplace add <repo> and /plugin install <name> for each one (see README).'
  Write-Host '  2. Run /graphify . once to build the knowledge graph.'
  Write-Host '  3. Check the tools any time with: headroom doctor, /tokeneconomizer:status, /ponytail-help'
}
