param(
  [Parameter(Mandatory=$true)][string]$InputPath,
  [string]$OutputPath
)

$ErrorActionPreference = 'Stop'

$InputPath = [System.IO.Path]::GetFullPath($InputPath)
if (!(Test-Path $InputPath)) { throw "HTML file not found: $InputPath" }

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$SkillDir = Split-Path -Parent $ScriptDir
$ToolsDir = Join-Path $SkillDir '.tools\pptx-export'
New-Item -ItemType Directory -Path $ToolsDir -Force | Out-Null

if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
  throw 'Node.js is required for PPTX export. Install Node.js first: https://nodejs.org'
}

$PackageJson = Join-Path $ToolsDir 'package.json'
if (!(Test-Path $PackageJson)) {
  @'
{
  "name": "frontend-slides-pptx-export",
  "private": true,
  "version": "1.0.0",
  "type": "commonjs"
}
'@ | Set-Content -Path $PackageJson -Encoding UTF8
}

$PlaywrightDir = Join-Path $ToolsDir 'node_modules\playwright'
$PptxDir = Join-Path $ToolsDir 'node_modules\pptxgenjs'
if (!(Test-Path $PlaywrightDir) -or !(Test-Path $PptxDir)) {
  Write-Host 'Installing PPTX export dependencies (playwright, pptxgenjs)...'
  Push-Location $ToolsDir
  try {
    npm install --silent playwright pptxgenjs
  } finally {
    Pop-Location
  }
}

$ChromiumPath = Join-Path $env:LOCALAPPDATA 'ms-playwright'
$HasChromium = Test-Path $ChromiumPath
if (-not $HasChromium) {
  Write-Host 'Installing Playwright Chromium browser...'
  Push-Location $ToolsDir
  try {
    npx playwright install chromium
  } finally {
    Pop-Location
  }
}

$NodeScript = Join-Path $ScriptDir 'export-pptx.js'
$args = @($NodeScript, $InputPath, $ToolsDir)
if ($OutputPath) {
  $args += [System.IO.Path]::GetFullPath($OutputPath)
}

& node @args
