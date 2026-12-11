    function Invoke-Module-Events {
        Write-SubStep "Verificando indicadores de reinicio pendiente..."
        $pending = @()
        $checks = @(
            @{ Name='Component Based Servicing (CBS)'; Path='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'; Type='Key' },
            @{ Name='Windows Update RebootRequired'; Path='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'; Type='Key' },
            @{ Name='Pending File Rename Operations'; Path='HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager'; Value='PendingFileRenameOperations'; Type='Value' }
        )
        foreach ($c in $checks) {
            $exists = $false
            if ($c.Type -eq 'Key') { $exists = Test-Path -LiteralPath $c.Path }
            else {
                $v = (Get-ItemProperty -Path $c.Path -Name $c.Value -ErrorAction SilentlyContinue).$($c.Value)
                if ($v) { $exists = $true }
            }
            $pending += [PSCustomObject]@{
                Indicador = $c.Name
                Estado    = if ($exists) { 'PENDIENTE' } else { 'OK' }
                Detalle   = if ($exists) { 'Se requiere reinicio para completar cambios/actualizaciones' } else { 'Sin pendiente' }
            }
            if ($exists) {
                Add-Alert 'MEDIUM' 'Sistema' "Reinicio pendiente detectado: $($c.Name)." 'shutdown /r /t 120'
            }
        }
        $script:PendingRebootRows = $pending
        $pendingCount = @($pending | Where-Object { $_.Estado -eq 'PENDIENTE' }).Count
        if ($pendingCount -gt 0) {
            Add-Rec 'OPTIMIZE' 'Estabilidad' "Hay $pendingCount indicador(es) de reinicio pendiente" 'Reinicia el equipo para completar actualizaciones/cambios.' 'shutdown /r /t 120'
        }

        Write-SubStep "Leyendo eventos criticos recientes (Sistema/Aplicacion)..."
        $hours = [int]$script:Config.EventHours
        $since = (Get-Date).AddHours(-$hours)
        $eventRows = @()
        try {
            $events = Get-WinEvent -FilterHashtable @{ LogName='System','Application'; Level=1,2; StartTime=$since } -MaxEvents 40 -ErrorAction SilentlyContinue
            foreach ($ev in $events) {
                $msg = ($ev.Message -replace "\s+", ' ').Trim()
                $eventRows += [PSCustomObject]@{
                    Fecha   = $ev.TimeCreated.ToString('yyyy-MM-dd HH:mm')
                    Nivel   = $ev.LevelDisplayName
                    Origen  = $ev.ProviderName
                    Id      = $ev.Id
                    Mensaje = (Short-Text $msg 220)
                }
            }
        } catch { }
        $script:EventErrorRows = $eventRows
        $critCount = @($eventRows | Where-Object { $_.Nivel -match 'Critical|Critico' }).Count
        if ($critCount -gt 0) {
            Add-Alert 'MEDIUM' 'Eventos' "Se encontraron $critCount eventos criticos en las ultimas ${hours}h (System/Application)."
            Add-Rec 'OPTIMIZE' 'Estabilidad' "$critCount eventos criticos recientes" 'Revisa Visor de eventos para identificar origen (drivers, disco, servicios).' 'eventvwr.msc'
        }

        return [pscustomobject]@{ Status='OK'; Warning=($pendingCount -gt 0); Note="Pendiente reinicio: $pendingCount | Eventos crit/error: $($eventRows.Count)" }
    }
