# Remove all Friday Reminder scheduled tasks
# Auto-elevates to admin if needed

param([switch]$SkipElevation)

# Auto-elevate
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin -and -not $SkipElevation) {
    Write-Host "Requesting administrator privileges..."
    $myPath = $MyInvocation.MyCommand.Path
    if (-not $myPath) { $myPath = Join-Path $PSScriptRoot $MyInvocation.MyCommand.Name }
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$myPath`" -SkipElevation" -Wait
    exit $LASTEXITCODE
}

$tasks = @("FridayReminder", "FridayReminder_Boot")
foreach ($tn in $tasks) {
    try {
        Unregister-ScheduledTask -TaskName $tn -Confirm:$false
        Write-Host "Removed: $tn" -ForegroundColor Green
    } catch {
        Write-Host "Not found: $tn" -ForegroundColor DarkYellow
    }
}
Write-Host "Cleanup complete." -ForegroundColor Green
