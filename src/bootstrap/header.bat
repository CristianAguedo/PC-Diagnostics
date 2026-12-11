@echo off
setlocal EnableExtensions
chcp 65001 >nul 2>&1
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [!] Ejecuta este archivo como Administrador ^(clic derecho ^> Ejecutar como administrador^).
    pause
    exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -Command "$m='###PS_'+'START###'; $c=Get-Content -LiteralPath '%~f0' -Raw -Encoding UTF8; $p=$c.Split([string[]]@($m),2,[StringSplitOptions]::None); if($p.Count -lt 2){Write-Host '[!] No se encontro el bloque PowerShell embebido.' -ForegroundColor Red; exit 2}; $f=Join-Path $env:TEMP ('pc_diag_'+[guid]::NewGuid().ToString('N')+'.ps1'); [System.IO.File]::WriteAllText($f,$p[1],[System.Text.UTF8Encoding]::new($true)); & powershell -NoProfile -ExecutionPolicy Bypass -Sta -File $f; $rc=$LASTEXITCODE; Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue; exit $rc"
set "RC=%errorlevel%"
echo.
if "%RC%"=="0" (
    echo [OK] Sesion finalizada.
    exit /b 0
) else (
    echo [!] Finalizado con codigo de error %RC%.
    pause
    exit /b %RC%
)
###PS_START###
