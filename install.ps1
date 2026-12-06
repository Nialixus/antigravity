<#
.SYNOPSIS
  Installs the Antigravity rule files into the global rules folder (default) or a project.
.EXAMPLE
  ./install.ps1                      # global, all rules
  ./install.ps1 -Languages flutter   # global, only Flutter rules
  ./install.ps1 -Project .           # ./.agents/rules + ARCHITECTURE.md
#>
param(
    [ValidateSet('flutter', 'python')]
    [string[]] $Languages = @('flutter', 'python'),
    [string] $Project
)

$ErrorActionPreference = 'Stop'
$sourceDir = $PSScriptRoot
$commonRules = '00-security.md', '01-code-quality.md', '02-workflow-context.md'
$rules = $commonRules + ($Languages | ForEach-Object { "$_.md" })

$targetDir = if ($Project) {
    Join-Path $Project '.agents/rules'
} else {
    Join-Path $HOME '.gemini/config/rules'
}

New-Item -ItemType Directory -Force -Path $targetDir | Out-Null
foreach ($rule in $rules) {
    Copy-Item -Force (Join-Path $sourceDir $rule) $targetDir
    Write-Host "Installed $rule -> $targetDir"
}

if ($Project) {
    $architecture = Join-Path $Project 'ARCHITECTURE.md'
    if (-not (Test-Path $architecture)) {
        Copy-Item (Join-Path $sourceDir 'ARCHITECTURE.template.md') $architecture
        Write-Host "Created $architecture (fill it in)"
    }
}
