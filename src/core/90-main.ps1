    # ---------------------------
    # Ejecucion principal
    # ---------------------------
    function Invoke-Main {
        Initialize-Ui
        $run = Show-MainMenu
        if (-not $run) {
            Write-UiLine "Operacion cancelada por el usuario." Yellow
            return 1
        }

        # Reset de estado para permitir re-ejecuciones en la misma sesion
        $script:Alerts.Clear()
        $script:Recommendations.Clear()
        $script:StepResults.Clear()
        $script:StartTime = Get-Date
        $script:Stamp = Get-Date -Format 'yyyy-MM-dd_HH-mm'
        $script:OutFolder = Resolve-OutputFolder
        $script:OutHtml = Join-Path $script:OutFolder "PC_Diagnostics_$($script:Stamp).html"
        $script:OutJson = Join-Path $script:OutFolder "PC_Diagnostics_$($script:Stamp).json"
        $script:OutMd   = Join-Path $script:OutFolder "PC_Diagnostics_$($script:Stamp).md"
        $script:BatFile = Join-Path $env:TEMP "battery_$($script:Stamp).html"
        $script:ProcMap = @{}
        $script:Temps = @(); $script:MaxTempC = 0; $script:SysRows = @(); $script:LicenseRows = @()
        $script:SecRows = @(); $script:CustomRoots = @(); $script:FwAllowRules = @()
        $script:TelemetryRows = @(); $script:CoreSvcRows = @(); $script:PrivacyRows = @()
        $script:CpuRows = @(); $script:RamRows = @(); $script:PagefileRows = @(); $script:GpuRows = @()
        $script:PnpErr = @(); $script:DiskRows = @(); $script:DiskEventRows = @(); $script:VolRows = @(); $script:JunkRows = @(); $script:TotalJunkMB = 0
        $script:AdapterRows = @(); $script:IpRows = @(); $script:RouteRows = @(); $script:WifiProfiles = @(); $script:NetDiag = ''
        $script:LinkRows = @(); $script:KpiNetStatus = 'N/A'; $script:KpiNetColor = '#64748b'
        $script:ListenRows = @(); $script:EstRows = @(); $script:TopProc = @(); $script:StartupRows = @(); $script:SvcRows = @()
        $script:LocalUsers = @(); $script:LocalAdmins = @(); $script:UpdateRows = @(); $script:PathUser=''; $script:PathSystem=''
        $script:PowerRows = @(); $script:BatSummaryRows = @(); $script:BatHtmlPath=''; $script:KpiBattery='N/A'; $script:KpiBatColor='#64748b'; $script:MemDiagRows=@()
        $script:DumpRows = @(); $script:CrashRows = @(); $script:EventErrorRows = @(); $script:ProgRows = @()
        $script:ScheduledRows = @(); $script:ShareRows = @(); $script:HostsRows = @(); $script:ProxyRows = @(); $script:PendingRebootRows = @()
        $script:DeepRows = @(); $script:DeepDismOutput = ''; $script:DeepSfcOutput = ''

        # Preparar lista de modulos activos
        $selected = @($script:Modules | Where-Object { $_.Enabled })
        if ($selected.Count -eq 0) {
            try { Clear-Host } catch { }
            Write-UiLine ''
            Write-UiLine '  =====================================================' Yellow
            Write-UiLine '  NO HAY MODULOS SELECCIONADOS' Yellow
            Write-UiLine '  =====================================================' Yellow
            Write-UiLine ''
            Write-UiLine '  Activa al menos un modulo antes de iniciar.' White
            Write-UiLine '  - Opcion 2: Perfil Completo (reactiva todo)' Gray
            Write-UiLine '  - Opcion 7: Personalizar modulos (A = activar todos)' Gray
            Write-UiLine ''
            try { [Console]::CursorVisible = $true } catch { }
            try { Read-Host '  Presiona Enter para volver al menu' | Out-Null } catch { Start-Sleep -Seconds 2 }
            return 2
        }

        # Si el usuario desactivo el modulo de red, forzar ping off para coherencia
        $netSelected = @($selected | Where-Object { $_.Id -eq 'network' }).Count -gt 0
        if (-not $netSelected) { $script:Config.PingEnabled = $false }

        Write-UiBanner
        Show-ConfigSummary
        Write-SectionTitle "Ejecutando diagnostico"
        Write-UiLine ("  Iniciando {0} modulo(s)..." -f $selected.Count) Gray
        Write-UiLine ''

        $total = $selected.Count
        $index = 0
        $script:StepResults.Clear()

        foreach ($mod in $selected) {
            $index++
            $name = $mod.Name
            $result = $null
            switch ($mod.Id) {
                'system'      { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-System } }
                'licenses'    { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Licenses } }
                'security'    { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Security } }
                'telemetry'   { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Telemetry } }
                'hardware'    { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Hardware } }
                'drivers'     { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Drivers } }
                'storage'     { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Storage } }
                'network'     { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Network } }
                'ports'       { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Ports } }
                'processes'   { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Processes } }
                'accounts'    { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Accounts } }
                'power'       { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Power } }
                'programs'    { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Programs } }
                'events'      { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Events } }
                'persistence' { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Persistence } }
                'deep'        { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Deep } }
                default       { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { return [pscustomobject]@{ Status='SKIP'; Note='Modulo desconocido' } } }
            }
            $script:StepResults.Add([pscustomobject]@{
                Id=$mod.Id; Nombre=$name; Estado=(Get-Prop $result 'Status' 'OK'); Nota=(Get-Prop $result 'Note' '')
            })
        }

        # Modulos omitidos (para el reporte)
        $skipped = @($script:Modules | Where-Object { -not $_.Enabled } | ForEach-Object { $_.Name })

        Write-UiLine ''
        Write-SectionTitle "Generando reporte"

        $score = Get-HealthScore
        $html = Build-HtmlReport -Score $score -SkippedModules $skipped
        [System.IO.File]::WriteAllText($script:OutHtml, $html, [System.Text.UTF8Encoding]::new($false))

        if ($script:Config.ExportJson) {
            $jsonObj = Build-JsonReport -Score $score -SkippedModules $skipped
            $json = $jsonObj | ConvertTo-Json -Depth 8
            [System.IO.File]::WriteAllText($script:OutJson, $json, [System.Text.UTF8Encoding]::new($false))
        }
        if ($script:Config.ExportMd) {
            $md = Build-MarkdownReport -Score $score -SkippedModules $skipped
            [System.IO.File]::WriteAllText($script:OutMd, $md, [System.Text.UTF8Encoding]::new($false))
        }

        $elapsed = [Math]::Round(((Get-Date) - $script:StartTime).TotalSeconds, 1)
        $high = @($script:Alerts | Where-Object { $_.Severity -eq 'HIGH' }).Count
        $med  = @($script:Alerts | Where-Object { $_.Severity -eq 'MEDIUM' }).Count
        $low  = @($script:Alerts | Where-Object { $_.Severity -eq 'LOW' }).Count

        Write-UiLine ("  Reporte HTML: {0}" -f $script:OutHtml) Green
        if ($script:Config.ExportJson) { Write-UiLine ("  Reporte JSON: {0}" -f $script:OutJson) Gray }
        if ($script:Config.ExportMd)   { Write-UiLine ("  Reporte MD  : {0}" -f $script:OutMd) Gray }
        Write-UiLine ''
        Write-UiLine ("  Resumen: Score {0}/100 ({1}) | Alertas: {2} HIGH, {3} MEDIUM, {4} LOW | Tiempo: {5}s" -f $score.Score, $score.Label, $high, $med, $low, $elapsed) White
        Write-UiLine ("  Ejecutados: {0}  |  Omitidos: {1}" -f @($script:Modules | Where-Object { $_.Enabled }).Count, $skipped.Count) Gray
        if ($skipped.Count -gt 0) {
            Write-UiLine ("  Omitidos: {0}" -f (($skipped | Select-Object -First 6) -join ', ') + $(if($skipped.Count -gt 6){" ... (+$($skipped.Count - 6))"}else{""})) DarkYellow
        }
        Write-UiLine ''

        if ($script:Config.OpenHtml) {
            try { Start-Process $script:OutHtml | Out-Null } catch { }
        }

        # Menu post-ejecucion (mantener ventana interactiva)
        if ((Get-EffectiveUiMode) -eq 'Tui') {
            try {
                $postResult = Show-PostRunMenuTui -Score $score -SkippedModules $skipped
                return $postResult
            } catch {
                Disable-Tui
                Write-UiLine "  TUI no disponible, usando menu clasico..." DarkYellow; Write-UiLine ("  Motivo: {0}" -f (Short-Text $_.Exception.Message 120)) DarkGray
            }
        }

        while ($true) {
            Write-SectionTitle "Que deseas hacer ahora?"
            Write-UiLine "  1. Abrir reporte HTML" White
            Write-UiLine "  2. Abrir carpeta del reporte" White
            Write-UiLine "  3. Exportar JSON ahora" White
            Write-UiLine "  4. Exportar Markdown ahora" White
            Write-UiLine "  5. Ejecutar otro diagnostico (volver al menu)" Green
            Write-UiLine "  0. Salir" DarkGray
            $post = Read-Host "  Selecciona una opcion [0]"
            if ($null -eq $post -or $post.Trim() -eq '' -or $post.Trim() -eq '0') { break }
            $__result = $null
            switch ($post.Trim()) {
                '1' {
                    try { Start-Process $script:OutHtml | Out-Null; Write-UiLine "  Abriendo reporte..." Gray } catch { Write-UiLine "  No se pudo abrir el reporte." Yellow }
                }
                '2' {
                    try { Start-Process explorer.exe "/select,`"$($script:OutHtml)`"" | Out-Null } catch { Write-UiLine "  No se pudo abrir la carpeta." Yellow }
                }
                '3' {
                    try {
                        $jsonObj = Build-JsonReport -Score $score -SkippedModules $skipped
                        $json = $jsonObj | ConvertTo-Json -Depth 8
                        [System.IO.File]::WriteAllText($script:OutJson, $json, [System.Text.UTF8Encoding]::new($false))
                        Write-UiLine ("  JSON exportado: {0}" -f $script:OutJson) Green
                    } catch { Write-UiLine "  Error exportando JSON: $($_.Exception.Message)" Yellow }
                }
                '4' {
                    try {
                        $md = Build-MarkdownReport -Score $score -SkippedModules $skipped
                        [System.IO.File]::WriteAllText($script:OutMd, $md, [System.Text.UTF8Encoding]::new($false))
                        Write-UiLine ("  Markdown exportado: {0}" -f $script:OutMd) Green
                    } catch { Write-UiLine "  Error exportando MD: $($_.Exception.Message)" Yellow }
                }
                '5' {
                    Write-UiLine ''
                    Write-UiLine "  Reiniciando..." Cyan
                    # reset estado
                    $script:Alerts.Clear()
                    $script:Recommendations.Clear()
                    $script:StepResults.Clear()
                    $script:StartTime = Get-Date
$__result = 2
                }
                default { }
            }
            if ($null -ne $__result) { break }
        }
        try { [Console]::CursorVisible = $true } catch { }
        if ($null -ne $__result) { return $__result }
        return 0
    }











