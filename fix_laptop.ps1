# ============================================
# LAPTOP FIX SCRIPT - Run as Administrator!
# ============================================
# Right-click PowerShell -> Run as Administrator
# Then: Set-ExecutionPolicy Bypass -Scope Process -Force
# Then: D:\PROJECTS\call recoding\fix_laptop.ps1
# ============================================

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  LAPTOP FIX SCRIPT - Starting..." -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# --- Step 1: Set Oracle + MySQL services to Manual ---
Write-Host "[1/5] Setting database services to Manual startup..." -ForegroundColor Yellow

$dbServices = @(
    "OracleServiceXE",
    "OracleOraDB21Home1TNSListener",
    "OracleOraDB21Home1MTSRecoveryService",
    "OracleVssWriterXE",
    "MySQL57"
)

foreach ($svc in $dbServices) {
    try {
        Set-Service -Name $svc -StartupType Manual -ErrorAction Stop
        Write-Host "  [OK] $svc -> Manual" -ForegroundColor Green
    } catch {
        Write-Host "  [SKIP] $svc - $($_.Exception.Message)" -ForegroundColor Red
    }
}
Write-Host ""

# --- Step 2: Disable unnecessary startup programs ---
Write-Host "[2/5] Disabling startup programs via Registry..." -ForegroundColor Yellow

$startupPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
$toDisable = @("Ollama", "SriAI")

foreach ($app in $toDisable) {
    $existing = Get-ItemProperty -Path $startupPath -Name $app -ErrorAction SilentlyContinue
    if ($existing) {
        # Backup to a disabled key
        $val = (Get-ItemProperty $startupPath).$app
        New-ItemProperty -Path $startupPath -Name "${app}_DISABLED_BACKUP" -Value $val -Force | Out-Null
        Remove-ItemProperty -Path $startupPath -Name $app -ErrorAction SilentlyContinue
        Write-Host "  [OK] $app disabled from startup" -ForegroundColor Green
    } else {
        Write-Host "  [SKIP] $app not in Run key" -ForegroundColor Gray
    }
}
Write-Host ""

# --- Step 3: Clean up disk space ---
Write-Host "[3/5] Cleaning up disk space..." -ForegroundColor Yellow

# Windows Update cleanup
Write-Host "  Running DISM cleanup..."
Start-Process -FilePath "dism.exe" -ArgumentList "/Online /Cleanup-Image /StartComponentCleanup" -Wait -NoNewWindow
Write-Host "  [OK] DISM component cleanup done" -ForegroundColor Green

# Clear Windows Temp
Remove-Item -Path "C:\Windows\Temp\*" -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "  [OK] Windows\Temp cleaned" -ForegroundColor Green

# Clear User Temp
Remove-Item -Path "$env:TEMP\*" -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "  [OK] User Temp cleaned" -ForegroundColor Green

# Clear Windows Update cache
Stop-Service -Name wuauserv -Force -ErrorAction SilentlyContinue
Remove-Item -Path "C:\Windows\SoftwareDistribution\Download\*" -Recurse -Force -ErrorAction SilentlyContinue
Start-Service -Name wuauserv -ErrorAction SilentlyContinue
Write-Host "  [OK] Windows Update cache cleaned" -ForegroundColor Green

# Clear Prefetch
Remove-Item -Path "C:\Windows\Prefetch\*" -Force -ErrorAction SilentlyContinue
Write-Host "  [OK] Prefetch cleaned" -ForegroundColor Green
Write-Host ""

# --- Step 4: System File Check ---
Write-Host "[4/5] Running System File Checker (SFC)..." -ForegroundColor Yellow
Write-Host "  (This may take 10-15 minutes...)" -ForegroundColor Gray
sfc /scannow
Write-Host ""

# --- Step 5: DISM Health Restore ---
Write-Host "[5/5] Running DISM RestoreHealth..." -ForegroundColor Yellow
Write-Host "  (This may take 15-20 minutes...)" -ForegroundColor Gray
DISM /Online /Cleanup-Image /RestoreHealth
Write-Host ""

# --- Final: Check disk space ---
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  RESULTS" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

$disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
$freeGB = [math]::Round($disk.FreeSpace/1GB, 1)
$totalGB = [math]::Round($disk.Size/1GB, 1)
$freePct = [math]::Round(($disk.FreeSpace/$disk.Size)*100, 1)
Write-Host "  C: Drive: $freeGB GB free / $totalGB GB total ($freePct%)" -ForegroundColor White

Write-Host ""
Write-Host "  Services set to Manual: Oracle + MySQL" -ForegroundColor Green
Write-Host "  System files checked: SFC + DISM" -ForegroundColor Green
Write-Host ""
Write-Host "  NEXT STEPS:" -ForegroundColor Yellow
Write-Host "  1. Restart the laptop" -ForegroundColor White
Write-Host "  2. Run 'mdsched.exe' to test RAM" -ForegroundColor White
Write-Host "  3. Run 'chkdsk C: /f /r' to check disk" -ForegroundColor White
Write-Host "============================================" -ForegroundColor Cyan
