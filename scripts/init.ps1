<#
.SYNOPSIS
    Install company backend standards into a Spring Boot project.

.DESCRIPTION
    Installs standards for both Cursor and GitHub Copilot.
    Windows PowerShell version — use this instead of init.sh in PowerShell.

.PARAMETER TargetDirectory
    Target Spring Boot project directory. Defaults to current directory.

.PARAMETER Force
    Overwrite existing standards and rules files.

.EXAMPLE
    .\init.ps1
    Install into current directory.

.EXAMPLE
    .\init.ps1 -TargetDirectory "C:\projects\CandidateManagement"

.EXAMPLE
    .\init.ps1 -Force
    Force reinstall in current directory.
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$TargetDirectory = ".",

    [switch]$Force,
    [switch]$Help
)

$ErrorActionPreference = "Stop"

if ($Help) {
    Get-Help $MyInvocation.MyCommand.Path -Full
    exit 0
}

. (Join-Path $PSScriptRoot "common.ps1")

$targetPath = (Resolve-Path $TargetDirectory).Path

Test-StandardsRepository

Write-Info "Installing company backend standards into: $targetPath"
Write-Info "Repository root: $RepoRoot"

foreach ($dir in $TargetDirs) {
    $fullDir = Join-Path $targetPath $dir
    New-Item -ItemType Directory -Path $fullDir -Force | Out-Null
    Write-Info "Created directory: $fullDir"
}

Write-Info "Copying standards files..."
Get-ChildItem -Path $StandardsSrc -Filter "*.md" -File | ForEach-Object {
    $dest = Join-Path $targetPath (Join-Path $AiStandardsDir $_.Name)
    Copy-StandardsFile -Source $_.FullName -Destination $dest -Force:$Force
}

Write-Info "Installing AI tool entry points..."
foreach ($entry in $TemplateInstalls) {
    $src = Join-Path $TemplatesSrc $entry.Source
    $dest = Join-Path $targetPath $entry.Dest
    Copy-StandardsFile -Source $src -Destination $dest -Force:$Force
}

Write-Host ""
Write-Info "Installation complete."
Write-Host ""
Write-Info "Shared standards:      $(Join-Path $targetPath $AiStandardsDir)\"
Write-Info "Cursor:                $(Join-Path $targetPath (Join-Path $CursorRulesDir $CursorRuleFile))"
Write-Info "GitHub Copilot:        $(Join-Path $targetPath (Join-Path $GithubDir $CopilotInstructionsFile))"
Write-Info "GitHub Copilot (Java): $(Join-Path $targetPath (Join-Path $GithubInstructionsDir $SpringbootInstructionsFile))"
Write-Info "All agents:            $(Join-Path $targetPath $AgentsFile)"
Write-Host ""
Write-Info "Installed standards:"
Get-ChildItem -Path (Join-Path $targetPath $AiStandardsDir) -Filter "*.md" -File | ForEach-Object {
    Write-Host "  - $($_.Name)"
}
Write-Host ""
Write-Info "Both Cursor and GitHub Copilot will read .ai-standards/ via their entry-point files."
Write-Info "To update standards later, run: $(Join-Path $PSScriptRoot 'update.ps1') -TargetDirectory `"$targetPath`""
