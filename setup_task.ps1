# Setup Friday 9:55 AM Reminder — portable, auto-detects Python
# Run as Administrator for full features (boot trigger + WakeToRun)

$ErrorActionPreference = "Stop"

# ── Paths (script directory = wherever you cloned the repo) ──────────
$WorkDir     = $PSScriptRoot
$ScriptPath  = Join-Path $WorkDir "reminder.pyw"
$BatPath     = Join-Path $WorkDir "run_reminder.bat"

# ── Auto-detect Python ──────────────────────────────────────────────
Write-Host "Detecting Python..." -NoNewline
$PythonwPath = $null

# 1) Try where.exe (PATH)
$whereResult = cmd /c "where pythonw 2>nul" 2>$null
if ($whereResult -and $whereResult.Trim()) {
    $PythonwPath = ($whereResult -split "`n")[0].Trim()
}

# 2) Try registry (Python 3.13+)
if (-not $PythonwPath) {
    foreach ($ver in @("3.14", "3.13", "3.12", "3.11", "3.10")) {
        $regPath = "HKLM:\SOFTWARE\Python\PythonCore\$ver\InstallPath"
        if (Test-Path $regPath) {
            $installDir = (Get-ItemProperty $regPath).'(default)'
            $candidate = Join-Path $installDir "pythonw.exe"
            if (Test-Path $candidate) { $PythonwPath = $candidate; break }
        }
    }
}

# 3) Try common install locations
if (-not $PythonwPath) {
    $commonPaths = @(
        "$env:LOCALAPPDATA\Programs\Python\Python314\pythonw.exe",
        "$env:LOCALAPPDATA\Programs\Python\Python313\pythonw.exe",
        "$env:LOCALAPPDATA\Programs\Python\Python312\pythonw.exe",
        "C:\Python314\pythonw.exe",
        "C:\Python313\pythonw.exe"
    )
    foreach ($p in $commonPaths) {
        if (Test-Path $p) { $PythonwPath = $p; break }
    }
}

if (-not $PythonwPath) {
    Write-Host "`nERROR: Python not found." -ForegroundColor Red
    Write-Host "Install Python 3.10+ from https://python.org with tkinter + pywin32."
    exit 1
}
Write-Host " found: $PythonwPath"

# ── Verify tkinter & pywin32 ────────────────────────────────────────
$pyExe = $PythonwPath -replace "pythonw\.exe$", "python.exe"
$check = cmd /c "`"$pyExe`" -c `"import tkinter; print('tkinter:OK'); import win32event; print('pywin32:OK')`" 2>&1"
if ($check -notmatch "pywin32:OK") {
    Write-Host "WARNING: pywin32 not installed. Install with:" -ForegroundColor Yellow
    Write-Host "  pip install pywin32" -ForegroundColor Yellow
    Write-Host "Continuing anyway (single-instance guard will be disabled)..."
}

# ── Check admin ─────────────────────────────────────────────────────
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "Running WITHOUT admin — boot trigger + WakeToRun skipped." -ForegroundColor Yellow
    Write-Host "For full setup, re-run as Administrator." -ForegroundColor Yellow
    Write-Host ""
} else {
    Write-Host "Running AS ADMIN — full setup." -ForegroundColor Green
    Write-Host ""
}

# ── Generate launcher batch file ─────────────────────────────────────
@"
@echo off
cd /d "$WorkDir"
"$PythonwPath" "$ScriptPath"
"@ | Out-File -FilePath $BatPath -Encoding ASCII
Write-Host "Launcher created: $BatPath"

# ── Remove old tasks ─────────────────────────────────────────────────
$TaskName = "FridayReminder"
cmd /c "schtasks /delete /tn $TaskName           /f 2>nul"
cmd /c "schtasks /delete /tn ${TaskName}_Boot    /f 2>nul"

# ── Create main task: Fridays at 09:55 ───────────────────────────────
$cmd = "schtasks /create /tn $TaskName /tr `"$BatPath`" /sc WEEKLY /d FRI /st 09:55 /it /f"
Write-Host "[1/2] Creating Friday 09:55 task..."
cmd /c $cmd

if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to create task." -ForegroundColor Red
    exit 1
}

# ── Enhance settings ─────────────────────────────────────────────────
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

# ── Boot task (admin only) ───────────────────────────────────────────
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
Write-Host "  Install dir: $WorkDir"
Write-Host "  Python:      $PythonwPath"
Write-Host "  Main task:   $TaskName  — Fridays at 09:55"
if ($isAdmin) { Write-Host "  Boot task:   ${TaskName}_Boot — At startup (+2 min)" }
Write-Host ""
Write-Host "Test:"
Write-Host "  `"$pyExe`" `"$ScriptPath`" --test"
Write-Host ""
Write-Host "To remove:"
Write-Host "  powershell -ExecutionPolicy Bypass -File `"$WorkDir\remove_task.ps1`""
