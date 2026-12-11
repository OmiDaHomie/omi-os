# ==============================================================================
# Omi OS — 1-Click Live Desktop Preview Launcher for Windows (Docker + noVNC)
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\scripts\launch-preview.ps1
# ==============================================================================
$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot

Write-Host "[Omi OS] Checking Docker Desktop..." -ForegroundColor Cyan
docker info *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host "[Omi OS] Starting Docker Desktop..." -ForegroundColor Yellow
    docker desktop start
}

Write-Host "[Omi OS] Building omi-os-live Arch Linux + Hyprland + Quickshell image..." -ForegroundColor Cyan
docker build -t omi-os-live -f "$RepoRoot\docker\Dockerfile" "$RepoRoot"

docker rm -f omi-os-preview *> $null
Write-Host "[Omi OS] Launching live Omi OS container on http://localhost:6080 ..." -ForegroundColor Cyan
docker run -d --name omi-os-preview `
    --shm-size=1g `
    -p 127.0.0.1:6080:6080 `
    omi-os-live

Start-Sleep -Seconds 4
$Url = "http://localhost:6080/vnc.html?autoconnect=true&resize=scale"
Write-Host "[Omi OS] Ready! Open in your browser: $Url" -ForegroundColor Green
Start-Process $Url
