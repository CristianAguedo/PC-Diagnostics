    function Invoke-Module-Power {
        Write-SubStep "Consultando plan de energia activo..."
        $plan = (powercfg /GETACTIVESCHEME 2>&1 | Out-String).Trim()
        $sleep = (powercfg /A 2>&1 | Out-String).Trim()
        $hiber = (powercfg /AVAILSLEEPSTATES 2>&1 | Out-String).Trim()
        $powerRows = @(
            [PSCustomObject]@{ Item = 'Plan activo'; Valor = $plan }
            [PSCustomObject]@{ Item = 'Estados de suspension disponibles'; Valor = $sleep }
            [PSCustomObject]@{ Item = 'Hibernacion / estados'; Valor = $hiber }
        )
        $script:PowerRows = $powerRows

        Write-SubStep "Generando reporte de bateria (si aplica)..."
        $batSummaryRows = @()
        $batHtmlPath = ''
        $kpiBattery = 'N/A'
        $kpiBatColor = '#64748b'
        $battery = Get-CimInstance Win32_Battery
        if ($battery) {
            try {
                & powercfg /batteryreport /output "$($script:BatFile)" 2>&1 | Out-Null
                if (Test-Path -LiteralPath $script:BatFile) {
                    $batHtmlPath = $script:BatFile
                    $batContent = Get-Content -LiteralPath $script:BatFile -Raw
                    $design = [regex]::Match($batContent, 'DESIGN CAPACITY</span>.*?<td[^>]*>(.*?)</td>', 'Singleline').Groups[1].Value -replace '<.*?>','' -replace '\s+',' '
                    $full   = [regex]::Match($batContent, 'FULL CHARGE CAPACITY</span>.*?<td[^>]*>(.*?)</td>', 'Singleline').Groups[1].Value -replace '<.*?>','' -replace '\s+',' '
                    $cycle  = [regex]::Match($batContent, 'CYCLE COUNT</span>.*?<td[^>]*>(.*?)</td>', 'Singleline').Groups[1].Value -replace '<.*?>','' -replace '\s+',' '
                    $batSummaryRows += [PSCustomObject]@{ Item='Capacidad de diseno'; Valor=$design.Trim() }
                    $batSummaryRows += [PSCustomObject]@{ Item='Capacidad carga completa'; Valor=$full.Trim() }
                    $batSummaryRows += [PSCustomObject]@{ Item='Ciclos'; Valor=$cycle.Trim() }
                    $batSummaryRows += [PSCustomObject]@{ Item='Reporte HTML'; Valor=$batHtmlPath }

                    $dNum = [double]([regex]::Match($design, '([\d\.,]+)').Groups[1].Value -replace ',', '')
                    $fNum = [double]([regex]::Match($full, '([\d\.,]+)').Groups[1].Value -replace ',', '')
                    if ($dNum -gt 0 -and $fNum -gt 0) {
                        $health = [math]::Round(($fNum / $dNum) * 100, 0)
                        $kpiBattery = "$health%"
                        $kpiBatColor = if ($health -ge 80) { '#22c55e' } elseif ($health -ge 60) { '#f59e0b' } else { '#ef4444' }
                        $batSummaryRows += [PSCustomObject]@{ Item='Salud estimada'; Valor="$health%" }
                        if ($health -lt 70) {
                            Add-Alert 'MEDIUM' 'Bateria' "Salud de bateria baja ($health%)." 'powercfg /batteryreport'
                            Add-Rec 'OPTIMIZE' 'Bateria' "Bateria al $health% de capacidad de diseno" 'Considera reemplazo de bateria si la autonomia es insuficiente.' 'powercfg /batteryreport'
                        }
                    }
                }
            } catch { }
        } else {
            $batSummaryRows += [PSCustomObject]@{ Item='Bateria'; Valor='No detectada (equipo de escritorio o no disponible)' }
        }
        $script:BatSummaryRows = $batSummaryRows
        $script:BatHtmlPath = $batHtmlPath
        $script:KpiBattery = $kpiBattery
        $script:KpiBatColor = $kpiBatColor

        Write-SubStep "Consultando configuracion de volcado de memoria..."
        $crash = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\CrashControl'
        $memDiag = (Get-CimInstance Win32_ComputerSystem).AutomaticManagedPagefile
        $script:MemDiagRows = @(
            [PSCustomObject]@{ Item='Volcado (CrashDumpEnabled)'; Valor=$crash.CrashDumpEnabled; Detalle='3=Minidump, 1=Completo, 7=Automatico, 0=Ninguno' }
            [PSCustomObject]@{ Item='Ruta DumpFile'; Valor=$crash.DumpFile; Detalle='Ubicacion del volcado' }
            [PSCustomObject]@{ Item='MinidumpDir'; Valor=$crash.MinidumpDir; Detalle='Carpeta de minidumps' }
            [PSCustomObject]@{ Item='AutoReboot'; Valor=$crash.AutoReboot; Detalle='Reiniciar tras BSOD' }
            [PSCustomObject]@{ Item='Pagefile administrado por Windows'; Valor=$memDiag; Detalle='Recomendado en la mayoria de casos' }
        )

        Write-SubStep "Buscando minidumps y reportes WER..."
        $dmpPath = 'C:\Windows\Minidump'
        $dumpRows = @()
        if (Test-Path $dmpPath) {
            $dumps = Get-ChildItem -LiteralPath $dmpPath -Filter *.dmp | Sort-Object LastWriteTime -Descending | Select-Object -First 10
            foreach ($d in $dumps) { $dumpRows += [PSCustomObject]@{ Archivo=$d.Name; Fecha=$d.LastWriteTime.ToString('yyyy-MM-dd HH:mm'); Tamano_KB=[math]::Round($d.Length/1KB,0); Ruta=$d.FullName } }
        }
        $script:DumpRows = $dumpRows

        $werPath = 'C:\ProgramData\Microsoft\Windows\WER\ReportQueue'
        $crashRows = @()
        if (Test-Path $werPath) {
            $reports = Get-ChildItem -LiteralPath $werPath -Directory | Sort-Object LastWriteTime -Descending | Select-Object -First 10
            foreach ($r in $reports) {
                $name = $r.Name
                $faulting = ''
                if ($name -match '^(AppCrash|AppHang)_([^_]+)') { $faulting = $Matches[2] }
                $crashRows += [PSCustomObject]@{ Tipo=if($name -match '^AppCrash'){'AppCrash'}elseif($name -match '^AppHang'){'AppHang'}else{'Reporte'}; AppFault=$faulting; Carpeta=$name; Fecha=$r.LastWriteTime.ToString('yyyy-MM-dd HH:mm') }
            }
        }
        $script:CrashRows = $crashRows

        if ($dumpRows.Count -gt 0 -or $crashRows.Count -gt 0) {
            Add-Alert 'MEDIUM' 'Estabilidad' "Se encontraron minidumps ($($dumpRows.Count)) y/o reportes WER ($($crashRows.Count))."
            Add-Rec 'OPTIMIZE' 'Estabilidad' "Hay evidencias de crashes recientes" 'Revisa los minidumps con WinDbg/AppCrashView y actualiza drivers/app causante.' 'N/A'
        }

        return [pscustomobject]@{ Status='OK'; Warning=$false; Note="Bateria: $kpiBattery | Dumps: $($dumpRows.Count) | WER: $($crashRows.Count)" }
    }
