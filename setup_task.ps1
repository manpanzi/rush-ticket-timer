# Setup Friday 9:55 AM Reminder
# Creates user-level scheduled task: every Friday at 09:55

$TaskName    = "FridayReminder"
$ScriptPath  = "C:\Users\songnx\friday-reminder\reminder.pyw"
$PythonwPath = "C:\Users\songnx\AppData\Local\Programs\Python\Python314\pythonw.exe"
$BatPath     = "C:\Users\songnx\friday-reminder\run_reminder.bat"

# Check admin status
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "Running WITHOUT admin - boot trigger + WakeToRun will be skipped." -ForegroundColor Yellow
    Write-Host "For full setup, re-run as Administrator." -ForegroundColor Yellow
    Write-Host ""
} else {
    Write-Host "Running AS ADMIN - full setup." -ForegroundColor Green
    Write-Host ""
}

# Create launcher batch file (avoids schtasks quoting issues)
@"
@echo off
cd /d "C:\Users\songnx\friday-reminder"
"$PythonwPath" "$ScriptPath"
"@ | Out-File -FilePath $BatPath -Encoding ASCII

# Remove existing tasks
cmd /c "schtasks /delete /tn $TaskName           2>nul"
cmd /c "schtasks /delete /tn ${TaskName}_Boot    2>nul"

# Create main task: Fridays at 09:55
$cmd = "schtasks /create /tn $TaskName /tr `"$BatPath`" /sc WEEKLY /d FRI /st 09:55 /it /f"
Write-Host "[1/2] Creating Friday 09:55 task..."
cmd /c $cmd

if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to create task." -ForegroundColor Red
    exit 1
}

# Enhance task settings
$t = Get-ScheduledTask -TaskName $TaskName
$t.Settings.StartWhenAvailable = $true
Set-ScheduledTask -InputObject $t | Out-Null
Write-Host "      StartWhenAvailable: enabled"

if ($isAdmin) {
    try {
        $t.Settings.WakeToRun = $true
        Set-ScheduledTask -InputObject $t | Out-Null
        Write-Host "      WakeToRun: enabled"
    } catch {
        Write-Host "      WakeToRun: FAILED (non-critical)" -ForegroundColor DarkYellow
    }
} else {
    Write-Host "      WakeToRun: skipped (needs admin)" -ForegroundColor DarkYellow
}

# Create boot task (admin only)
if ($isAdmin) {
    Write-Host "[2/2] Creating boot trigger task..."
    $cmd2 = "schtasks /create /tn ${TaskName}_Boot /tr `"$BatPath`" /sc ONSTART /delay 0002:00 /it /f"
    cmd /c $cmd2
    if ($LASTEXITCODE -eq 0) {
        Write-Host "      Boot trigger: enabled"
    } else {
        Write-Host "      Boot trigger: FAILED" -ForegroundColor Red
    }
} else {
    Write-Host "[2/2] Boot trigger: skipped (needs admin)" -ForegroundColor DarkYellow
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Green
Write-Host "  Setup complete!" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host ""
Write-Host "  Main task:  $TaskName         - Fridays at 09:55"
if ($isAdmin) {
    Write-Host "  Boot task:  ${TaskName}_Boot  - At startup (+2 min)"
}
Write-Host "  Script:     $ScriptPath"
Write-Host ""
Write-Host "Test command:"
Write-Host "  python $ScriptPath --test"
Write-Host ""
Write-Host "Remove commands:"
Write-Host "  schtasks /delete /tn $TaskName /f"
if ($isAdmin) { Write-Host "  schtasks /delete /tn ${TaskName}_Boot /f" }
