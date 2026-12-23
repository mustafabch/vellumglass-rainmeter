# Launches the unified Affinity V3 app (MSIX/Store or MSI/EXE install).
$ErrorActionPreference = "SilentlyContinue"

# 1. Check standard MSI/EXE paths first (instant launch)
$exeCandidates = @(
    (Join-Path $env:ProgramFiles "Affinity\Affinity\Affinity.exe"),
    (Join-Path $env:ProgramFiles "Affinity\Affinity.exe")
)
foreach ($exe in $exeCandidates) {
    if (Test-Path -LiteralPath $exe) {
        Start-Process -FilePath $exe
        exit 0
    }
}

# 2. Launch MSIX / Microsoft Store unified Affinity V3 via shell:AppsFolder
$app = Get-StartApps | Where-Object {
    $_.AppID -like "Canva.Affinity_*" -or $_.Name -eq "Affinity"
} | Select-Object -First 1

if ($app -and $app.AppID) {
    Start-Process -FilePath "explorer.exe" -ArgumentList "shell:AppsFolder\$($app.AppID)"
    exit 0
}

# 3. Fallback: try App Execution Alias if present
$alias = Join-Path $env:LOCALAPPDATA "Microsoft\WindowsApps\Affinity.exe"
if (Test-Path -LiteralPath $alias) {
    Start-Process -FilePath $alias
    exit 0
}
