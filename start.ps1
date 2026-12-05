param(
    [switch]$NoBrowser,
    [switch]$StopOnly
)

$ErrorActionPreference = 'Stop'
try {
    [Console]::InputEncoding = [System.Text.Encoding]::UTF8
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
} catch {}

$ProjectName = 'everything-app'
$OpenUrl = 'http://127.0.0.1:4173'
$ProjectDir = $PSScriptRoot
. (Join-Path (Split-Path -Parent $ProjectDir) '.araclar\launcher-common.ps1')

try {
    Write-Host "=== $ProjectName ===" -ForegroundColor Cyan

    Stop-PortProcess -Port 4173
    if ($StopOnly) {
        Write-Host "[OK] $ProjectName durduruldu (Port: 4173)." -ForegroundColor Green
        exit 0
    }

    $nodeCmd = Get-Command node.exe -ErrorAction SilentlyContinue
    if (-not $nodeCmd) { throw "Node.js bulunamadi. Lutfen Node.js kurun." }

    if ((Test-Path -LiteralPath (Join-Path $ProjectDir 'package.json')) -and -not (Test-Path -LiteralPath (Join-Path $ProjectDir 'node_modules'))) {
        $npmCmd = Get-Command npm.cmd -ErrorAction SilentlyContinue
        if ($npmCmd) {
            Write-Host "[Kurulum] node_modules eksik; npm install calistiriliyor..." -ForegroundColor Yellow
            Push-Location $ProjectDir
            try {
                & $npmCmd.Source install
                if ($LASTEXITCODE -ne 0) { throw "npm install basarisiz oldu (Cikis kodu: $LASTEXITCODE)." }
            } finally { Pop-Location }
        }
    }

    $svc = @{
        Name         = 'Everything App Server'
        Port         = 4173
        WorkDir      = $ProjectDir
        HealthUrl    = 'http://127.0.0.1:4173/'
        TimeoutSec   = 30
        StartCommand = "`"$($nodeCmd.Source)`" server.js"
    }

    $item = Start-HiddenService -Service $svc
    Write-Host "[Bekleniyor] $($svc.Name) saglik kontrolu ($($svc.HealthUrl))..." -ForegroundColor Cyan
    Wait-ServiceReady -Name $svc.Name -Port $svc.Port -HealthUrl $svc.HealthUrl -TimeoutSec $svc.TimeoutSec -WrapperProcess $item.Process -LogFile $item.LogFile
    Write-Host "[Hazir] $($svc.Name) -> $($svc.HealthUrl)" -ForegroundColor Green

    if (-not $NoBrowser) {
        Write-Host "[Tarayici] Aciliyor: $OpenUrl" -ForegroundColor Cyan
        Start-Process $OpenUrl
    }
    exit 0
} catch {
    Write-Host "[HATA] $($_.Exception.Message)" -ForegroundColor Red
    if (-not $NoBrowser -and [Environment]::UserInteractive -and -not [Console]::IsInputRedirected) {
        try { $null = Read-Host 'Cikmak icin Enter tusuna basin' } catch {}
    }
    exit 1
}
