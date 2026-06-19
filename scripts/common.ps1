# common.ps1 — Shared configuration for backend standards install scripts (Windows).
# Dot-sourced by init.ps1 and update.ps1. Do not execute directly.

$Script:RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$Script:StandardsSrc = Join-Path $RepoRoot "standards"
$Script:TemplatesSrc = Join-Path $RepoRoot "templates"

$Script:AiStandardsDir = ".ai-standards"
$Script:CursorRulesDir = ".cursor\rules"
$Script:GithubDir = ".github"
$Script:GithubInstructionsDir = ".github\instructions"
$Script:AgentsFile = "AGENTS.md"
$Script:CursorRuleFile = "company.mdc"
$Script:CopilotInstructionsFile = "copilot-instructions.md"
$Script:SpringbootInstructionsFile = "springboot.instructions.md"

$Script:TemplateInstalls = @(
    @{ Source = $CursorRuleFile; Dest = Join-Path $CursorRulesDir $CursorRuleFile },
    @{ Source = $CopilotInstructionsFile; Dest = Join-Path $GithubDir $CopilotInstructionsFile },
    @{ Source = $SpringbootInstructionsFile; Dest = Join-Path $GithubInstructionsDir $SpringbootInstructionsFile },
    @{ Source = $AgentsFile; Dest = $AgentsFile }
)

$Script:RequiredTemplates = @(
    (Join-Path $TemplatesSrc $CursorRuleFile),
    (Join-Path $TemplatesSrc $CopilotInstructionsFile),
    (Join-Path $TemplatesSrc $SpringbootInstructionsFile),
    (Join-Path $TemplatesSrc $AgentsFile)
)

$Script:TargetDirs = @(
    $AiStandardsDir,
    $CursorRulesDir,
    $GithubDir,
    $GithubInstructionsDir
)

function Write-Info($Message)  { Write-Host "[INFO]  $Message" }
function Write-Warn($Message)  { Write-Host "[WARN]  $Message" -ForegroundColor Yellow }
function Write-Err($Message)   { Write-Host "[ERROR] $Message" -ForegroundColor Red }

function Copy-StandardsFile {
    param(
        [string]$Source,
        [string]$Destination,
        [bool]$Force
    )

    if ((Test-Path $Destination) -and -not $Force) {
        Write-Warn "Skipping (already exists): $Destination"
        return
    }

    $destDir = Split-Path $Destination -Parent
    if ($destDir -and -not (Test-Path $destDir)) {
        New-Item -ItemType Directory -Path $destDir -Force | Out-Null
    }

    Copy-Item -Path $Source -Destination $Destination -Force
    Write-Info "Installed: $Destination"
}

function Test-StandardsRepository {
    if (-not (Test-Path $StandardsSrc)) {
        Write-Err "Standards directory not found: $StandardsSrc"
        Write-Err "Run this script from the company-backend-standards repository."
        exit 1
    }

    foreach ($template in $RequiredTemplates) {
        if (-not (Test-Path $template)) {
            Write-Err "Template not found: $template"
            exit 1
        }
    }

    $standardsCount = (Get-ChildItem -Path $StandardsSrc -Filter "*.md" -File).Count
    if ($standardsCount -eq 0) {
        Write-Err "No standards files found in $StandardsSrc"
        exit 1
    }
}
