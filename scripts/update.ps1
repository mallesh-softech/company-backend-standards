<#
.SYNOPSIS
    Update company backend standards in an existing Spring Boot project.

.PARAMETER TargetDirectory
    Target Spring Boot project directory. Defaults to current directory.

.PARAMETER Force
    Overwrite all files regardless of content.

.PARAMETER DryRun
    Show what would change without modifying files.

.EXAMPLE
    .\update.ps1

.EXAMPLE
    .\update.ps1 -Force

.EXAMPLE
    .\update.ps1 -DryRun
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$TargetDirectory = ".",

    [switch]$Force,
    [switch]$DryRun,
    [switch]$Help
)

$ErrorActionPreference = "Stop"

if ($Help) {
    Get-Help $MyInvocation.MyCommand.Path -Full
    exit 0
}

. (Join-Path $PSScriptRoot "common.ps1")

$targetPath = (Resolve-Path $TargetDirectory).Path
$aiStandardsPath = Join-Path $targetPath $AiStandardsDir

if (-not (Test-Path $aiStandardsPath)) {
    Write-Warn "Standards not installed in $targetPath."
    Write-Warn "Run init.ps1 first: $(Join-Path $PSScriptRoot 'init.ps1') -TargetDirectory `"$targetPath`""
    exit 1
}

$added = 0
$updated = 0
$skipped = 0

function Update-StandardsFile {
    param([string]$Source, [string]$Destination)

    $fileName = Split-Path $Destination -Leaf

    if (-not (Test-Path $Destination)) {
        if ($DryRun) {
            Write-Info "[DRY-RUN] Would add: $Destination"
        } else {
            $destDir = Split-Path $Destination -Parent
            if ($destDir -and -not (Test-Path $destDir)) {
                New-Item -ItemType Directory -Path $destDir -Force | Out-Null
            }
            Copy-Item -Path $Source -Destination $Destination -Force
            Write-Info "Added: $Destination"
        }
        $script:added++
        return
    }

    $srcHash = (Get-FileHash $Source).Hash
    $destHash = (Get-FileHash $Destination).Hash

    if ($srcHash -eq $destHash) {
        Write-Info "Up to date: $fileName"
        $script:skipped++
        return
    }

    if ($DryRun) {
        Write-Info "[DRY-RUN] Would update: $Destination"
    } else {
        Copy-Item -Path $Source -Destination $Destination -Force
        if ($Force) {
            Write-Info "Updated (forced): $Destination"
        } else {
            Write-Info "Updated: $Destination"
        }
    }
    $script:updated++
}

Test-StandardsRepository

Write-Info "Updating standards in: $targetPath"
if ($DryRun) {
    Write-Info "Dry-run mode — no files will be modified."
}

if (-not $DryRun) {
    foreach ($dir in $TargetDirs) {
        New-Item -ItemType Directory -Path (Join-Path $targetPath $dir) -Force | Out-Null
    }
}

Get-ChildItem -Path $StandardsSrc -Filter "*.md" -File | ForEach-Object {
    $dest = Join-Path $targetPath (Join-Path $AiStandardsDir $_.Name)
    Update-StandardsFile -Source $_.FullName -Destination $dest
}

foreach ($entry in $TemplateInstalls) {
    $src = Join-Path $TemplatesSrc $entry.Source
    $dest = Join-Path $targetPath $entry.Dest
    Update-StandardsFile -Source $src -Destination $dest
}

Write-Host ""
Write-Info "Update complete."
Write-Info "  Added:   $added"
Write-Info "  Updated: $updated"
Write-Info "  Skipped: $skipped (already up to date)"
Write-Host ""
if ($DryRun) {
    Write-Info "This was a dry run. Re-run without -DryRun to apply changes."
}
