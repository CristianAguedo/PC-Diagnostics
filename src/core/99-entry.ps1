    # ---------------------------
    # Punto de entrada
    # ---------------------------
    $exitCode = 0
    do {
        $exitCode = Invoke-Main
    } while ($exitCode -eq 2)
    exit $exitCode
}
catch {
    Write-Host ""
    Write-Host "[ERROR CRITICO] $($_.Exception.Message)" -ForegroundColor Red
    Write-Host $_.ScriptStackTrace -ForegroundColor DarkGray
    try {
        $errPath = Join-Path $env:TEMP ("pc_diag_error_" + (Get-Date -Format 'yyyyMMdd_HHmmss') + ".log")
        "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $($_.Exception.Message)`r`n$($_.ScriptStackTrace)" | Out-File -LiteralPath $errPath -Encoding UTF8
        Write-Host "Log: $errPath" -ForegroundColor DarkYellow
    } catch { }
    exit 1
}
