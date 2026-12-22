# FreshGuard + AI Agent — 1-click startup script (Windows PowerShell)
$ErrorActionPreference = "Continue"
$Root = $PSScriptRoot
$BackendDir = Join-Path $Root "FreshGuard\backend"
$AiDir      = Join-Path $Root "FreshGuard\ai"
$AiPy       = Join-Path $AiDir ".venv\Scripts\python.exe"
$AgentDir   = Join-Path $Root "scm-ai-agents"
$AgentPy    = Join-Path $AgentDir ".venv\Scripts\python.exe"
$Adb        = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"

Write-Host "==========================================" -ForegroundColor Green
Write-Host "  FreshGuard + AI Agent Startup Script    " -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Green

# 1. Start Backend (:3000)
Write-Host "`n[1/4] Starting Backend API on http://127.0.0.1:3000 ..." -ForegroundColor Cyan
Start-Process -FilePath "node.exe" `
    -ArgumentList "src/server.js" `
    -WorkingDirectory $BackendDir

# 2. Start AI CV Service (:8000)
Write-Host "[2/4] Starting AI CV Service on http://127.0.0.1:8000 ..." -ForegroundColor Cyan
Start-Process -FilePath $AiPy `
    -ArgumentList "-m","uvicorn","backend.app:app","--host","0.0.0.0","--port","8000" `
    -WorkingDirectory $AiDir

# 3. Start AI Agent Dashboard (:8001 -> Backend :3000)
Write-Host "[3/4] Starting AI Agent Dashboard on http://127.0.0.1:8001 ..." -ForegroundColor Cyan
$AgentCmd = "`$env:FRESHGUARD_BASE_URL='http://127.0.0.1:3000'; `$env:GATEWAY_HOST='127.0.0.1'; `$env:GATEWAY_PORT='8001'; & '$AgentPy' -m gateway"
Start-Process -FilePath "powershell.exe" `
    -ArgumentList "-NoExit","-Command",$AgentCmd `
    -WorkingDirectory $AgentDir

# 4. Wait a moment then check USB phone & setup adb reverse
Write-Host "[4/4] Checking USB phone connection (adb)..." -ForegroundColor Cyan
Start-Sleep -Seconds 3
if (Test-Path $Adb) {
    $devices = & $Adb devices
    Write-Host ($devices -join "`n")
    if ($devices -match "\tdevice") {
        & $Adb reverse tcp:3000 tcp:3000
        Write-Host "USB tunnel enabled: phone 127.0.0.1:3000 -> laptop 127.0.0.1:3000" -ForegroundColor Green
        & $Adb shell monkey -p com.freshguard.freshguard_ai -c android.intent.category.LAUNCHER 1 | Out-Null
        Write-Host "Launched FreshGuard AI app on phone!" -ForegroundColor Green
    } else {
        Write-Host "No authorized phone detected over USB. Connect cable + enable USB Debugging, then run:" -ForegroundColor Yellow
        Write-Host "  `"$Adb`" reverse tcp:3000 tcp:3000" -ForegroundColor Yellow
    }
}

Write-Host "`nWaiting for services to finish starting..." -ForegroundColor Gray
Start-Sleep -Seconds 5
Start-Process "http://127.0.0.1:8001"

Write-Host "`nDone!" -ForegroundColor Green
Write-Host "  Backend API        : http://127.0.0.1:3000/health  (Docs: /docs)"
Write-Host "  AI CV Service      : http://127.0.0.1:8000/health  (Docs: /docs)"
Write-Host "  AI Agent Dashboard : http://127.0.0.1:8001"
Write-Host "  (Keep the 3 service windows open while presenting/testing.)"
