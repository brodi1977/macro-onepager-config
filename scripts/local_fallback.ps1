# Local fallback for the "Bond indices data" GitHub workflow.
# Runs the same build script on this computer ONLY IF the latest cloud run failed
# (Bizportal blocks GitHub's servers at times), then commits and pushes data/bond_indices.json.
# Usage: powershell -File scripts\local_fallback.ps1 [-Force] [-NoPush]
param([switch]$Force, [switch]$NoPush)

$ErrorActionPreference = "Stop"
$Repo     = Split-Path -Parent $PSScriptRoot
$Python   = "C:\Users\HOME\CODE_PROJECTS\macro_onepager_project\venv\Scripts\python.exe"
$Workflow = "bond_indices.yml"
$LogFile  = Join-Path $env:LOCALAPPDATA "bond-indices-fallback.log"

function Log($msg) {
    $line = "{0:yyyy-MM-dd HH:mm:ss}  {1}" -f (Get-Date), $msg
    Add-Content -Path $LogFile -Value $line -Encoding utf8
    Write-Host $line
}

Set-Location $Repo
try {
    $branch = (git rev-parse --abbrev-ref HEAD).Trim()
    if ($branch -ne "main") { Log "SKIP: repo is on branch '$branch', not main"; exit 0 }
    if (git status --porcelain) { Log "SKIP: working tree has uncommitted changes"; exit 0 }

    git pull --rebase --quiet
    if ($LASTEXITCODE -ne 0) { throw "git pull failed" }

    if (-not $Force) {
        # Wait (up to 20 minutes) if a cloud run is still in progress.
        for ($i = 0; $i -lt 20; $i++) {
            $run = gh run list --workflow $Workflow -L 1 --json status,conclusion,createdAt | ConvertFrom-Json
            if (-not $run) { Log "SKIP: no cloud runs found"; exit 0 }
            if ($run[0].status -eq "completed") { break }
            Start-Sleep -Seconds 60
        }
        $latest = $run[0]
        if ($latest.status -ne "completed") { Log "SKIP: cloud run still $($latest.status) after waiting"; exit 0 }
        # The cloud schedule was turned off (12/2026, Bizportal blocks GitHub), so only a manual cloud run from today counts.
        $ranToday = ([datetime]$latest.createdAt).ToLocalTime().Date -eq (Get-Date).Date
        if ($latest.conclusion -eq "success" -and $ranToday) { Log "OK: today's cloud run ($($latest.createdAt)) succeeded - nothing to do"; exit 0 }
        Log "Latest cloud run ($($latest.createdAt)) ended '$($latest.conclusion)' - building locally"
    } else {
        Log "Forced local build"
    }

    & $Python scripts\build_bond_indices.py
    if ($LASTEXITCODE -ne 0) { throw "build_bond_indices.py failed (exit $LASTEXITCODE)" }

    git add data/bond_indices.json
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) { Log "No change in data file"; exit 0 }

    git commit -q -m "Update bond indices data (local fallback)"
    if ($NoPush) { Log "Committed locally (-NoPush)"; exit 0 }
    git pull --rebase --quiet
    git push --quiet
    if ($LASTEXITCODE -ne 0) { throw "git push failed" }
    Log "DONE: data file rebuilt locally and pushed"
}
catch {
    Log "ERROR: $($_.Exception.Message)"
    exit 1
}
