    function Invoke-DeepCommand([string]$File, [string]$Args, [int]$TimeoutSec) {
        $out = ''
        try {
            $tmpOut = Join-Path $env:TEMP ("pcdiag_cmd_" + [guid]::NewGuid().ToString('N') + ".txt")
            $p = Start-Process -FilePath $File -ArgumentList $Args -NoNewWindow -PassThru -RedirectStandardOutput $tmpOut -ErrorAction Stop
            $ok = $p.WaitForExit($TimeoutSec * 1000)
            if (-not $ok) {
                try { $p.Kill() } catch { }
                $out = "[TIMEOUT] El comando excedió ${TimeoutSec}s: $File $Args"
            } else {
                try { $out = Get-Content -LiteralPath $tmpOut -Raw -ErrorAction SilentlyContinue } catch { $out = '' }
            }
            Remove-Item -LiteralPath $tmpOut -Force -ErrorAction SilentlyContinue
        } catch {
            $out = "Error ejecutando $File ${Args}: $($_.Exception.Message)"
        }
        return [string]$out
    }

    function Invoke-Module-Deep {
        $rows = @()

        Write-SubStep "Consultando estado del almacén de componentes (DISM /CheckHealth)..."
        $dism = Invoke-DeepCommand -File 'dism.exe' -Args '/Online /Cleanup-Image /CheckHealth' -TimeoutSec 180
        $dismStatus = 'N/A'
        if ($dism -match 'No component store corruption detected') { $dismStatus = 'OK (sin corrupción detectada)' }
        elseif ($dism -match 'The component store is repairable') { $dismStatus = 'Reparable'; Add-Alert 'HIGH' 'Sistema' 'DISM detectó corrupción reparable en el almacén de componentes.' 'DISM /Online /Cleanup-Image /RestoreHealth'; Add-Rec 'CRITICAL' 'Sistema' 'Almacén de componentes corrupto (reparable)' 'Ejecuta DISM RestoreHealth y luego SFC.' 'DISM /Online /Cleanup-Image /RestoreHealth' }
        elseif ($dism -match 'corruption') { $dismStatus = 'Posible corrupción'; Add-Alert 'MEDIUM' 'Sistema' "DISM reportó posible corrupción de componentes." 'DISM /Online /Cleanup-Image /RestoreHealth' }
        elseif ($dism -match '^\[TIMEOUT\]') { $dismStatus = 'Timeout'; Add-Alert 'MEDIUM' 'Sistema' 'DISM CheckHealth excedió el tiempo límite (180s).' 'DISM /Online /Cleanup-Image /CheckHealth' }
        $rows += [PSCustomObject]@{ Comprobacion = 'DISM CheckHealth'; Estado = $dismStatus; Detalle = (($dism -split "`n" | Where-Object { $_ -match 'Version|Image|corruption|No component|TIMEOUT|Error' } | Select-Object -First 6) -join ' | ').Trim() }
        $script:DeepDismOutput = $dism

        Write-SubStep "Ejecutando SFC /VerifyOnly (puede tardar)..."
        $sfc = Invoke-DeepCommand -File 'sfc.exe' -Args '/verifyonly' -TimeoutSec 300
        $sfcStatus = 'N/A'
        if ($sfc -match 'did not find any integrity violations') { $sfcStatus = 'OK (sin violaciones de integridad)' }
        elseif ($sfc -match 'found integrity violations') { $sfcStatus = 'Violaciones detectadas'; Add-Alert 'HIGH' 'Sistema' 'SFC detectó violaciones de integridad en archivos del sistema.' 'sfc /scannow'; Add-Rec 'CRITICAL' 'Sistema' 'SFC encontró violaciones de integridad' 'Ejecuta sfc /scannow (como administrador) para reparar archivos del sistema.' 'sfc /scannow' }
        elseif ($sfc -match 'could not perform') { $sfcStatus = 'No se pudo completar'; Add-Alert 'MEDIUM' 'Sistema' 'SFC no pudo completar la verificación.' 'sfc /scannow' }
        elseif ($sfc -match '^\[TIMEOUT\]') { $sfcStatus = 'Timeout'; Add-Alert 'MEDIUM' 'Sistema' 'SFC /VerifyOnly excedió el tiempo límite (300s).' 'sfc /verifyonly' }
        $rows += [PSCustomObject]@{ Comprobacion = 'SFC VerifyOnly'; Estado = $sfcStatus; Detalle = (($sfc -split "`n" | Where-Object { $_ -match 'Verification|violation|could not|integrity|Resource Protection|TIMEOUT|Error' } | Select-Object -First 6) -join ' | ').Trim() }
        $script:DeepSfcOutput = $sfc

        $script:DeepRows = $rows
        return [pscustomobject]@{ Status= (if ($dismStatus -match 'Reparable|corrupción|Timeout' -or $sfcStatus -match 'Violaciones|Timeout') { 'WARN' } else { 'OK' }); Warning=($dismStatus -match 'Reparable|corrupción|Timeout' -or $sfcStatus -match 'Violaciones|Timeout'); Note="DISM: $dismStatus | SFC: $sfcStatus" }
    }
