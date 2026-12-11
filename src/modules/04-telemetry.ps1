    function Invoke-Module-Telemetry {
        $telemetryRows = @()
        Write-SubStep "Consultando servicios de telemetria..."
        $telServices = @('DiagTrack', 'dmwappushservice', 'WerSvc', 'PcaSvc')
        foreach ($svcName in $telServices) {
            $svc = Get-CimInstance Win32_Service -Filter "Name='$svcName'"
            if ($svc) {
                $telemetryRows += [PSCustomObject]@{
                    Servicio = $svcName
                    Nombre   = $svc.DisplayName
                    Estado   = "$($svc.State) ($($svc.StartMode))"
                    Detalle  = switch ($svcName) {
                        'DiagTrack'        { 'Experiencias de usuario y telemetria conectada' }
                        'dmwappushservice' { 'Servicio de enrutamiento WAP Push (telemetria)' }
                        'WerSvc'           { 'Servicio de informe de errores de Windows' }
                        'PcaSvc'           { 'Asistente de compatibilidad de programas' }
                    }
                }
            }
        }

        Write-SubStep "Consultando servicios Windows core..."
        $coreSvcRows = @()
        foreach ($cName in @('wuauserv','BITS','CryptSvc','Dhcp','Dnscache','EventLog','Schedule','WinDefend')) {
            $s = Get-CimInstance Win32_Service -Filter "Name='$cName'"
            if ($s) {
                $coreSvcRows += [PSCustomObject]@{
                    Servicio  = $s.Name
                    Nombre    = $s.DisplayName
                    Estado    = $s.State
                    Inicio    = $s.StartMode
                }
            }
        }

        Write-SubStep "Leyendo configuracion de privacidad..."
        $allowTelPol = (Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' -Name 'AllowTelemetry' -ErrorAction SilentlyContinue).AllowTelemetry
        $allowTelPref = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection' -Name 'AllowTelemetry' -ErrorAction SilentlyContinue).AllowTelemetry
        $telLevelRaw = if ($null -ne $allowTelPol) { $allowTelPol } else { $allowTelPref }
        $telLevelDesc = switch ($telLevelRaw) {
            0 { '0 - Seguridad / Off (Enterprise/Edu)' }
            1 { '1 - Basico / Diagnostico requerido' }
            2 { '2 - Mejorado' }
            3 { '3 - Completo / Diagnostico opcional' }
            default { 'Por defecto de Windows (diagnostico requerido activo)' }
        }
        $privacyRows = @(
            [PSCustomObject]@{ Item = 'Nivel de telemetria (AllowTelemetry)'; Estado = "$telLevelDesc"; Detalle = 'Politica de recopilacion de diagnosticos' }
        )
        $advId = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' -Name 'Enabled' -ErrorAction SilentlyContinue).Enabled
        $privacyRows += [PSCustomObject]@{ Item = 'ID de publicidad'; Estado = if ($advId -eq 1) { 'Habilitado' } else { 'Deshabilitado' }; Detalle = 'Seguimiento para anuncios personalizados' }
        $actFeed = (Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' -Name 'EnableActivityFeed' -ErrorAction SilentlyContinue).EnableActivityFeed
        $privacyRows += [PSCustomObject]@{ Item = 'Historial de actividad (Timeline)'; Estado = if ($actFeed -eq 0) { 'Deshabilitado' } else { 'Habilitado / Por defecto' }; Detalle = 'Registra apps y archivos abiertos' }
        $tailored = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' -Name 'TailoredExperiencesWithDiagnosticDataEnabled' -ErrorAction SilentlyContinue).TailoredExperiencesWithDiagnosticDataEnabled
        $privacyRows += [PSCustomObject]@{ Item = 'Experiencias personalizadas'; Estado = if ($tailored -eq 1) { 'Habilitado' } else { 'Deshabilitado' }; Detalle = 'Usa diagnosticos para sugerencias/anuncios' }
        $location = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location' -Name 'Value' -ErrorAction SilentlyContinue).Value
        $privacyRows += [PSCustomObject]@{ Item = 'Ubicacion del dispositivo'; Estado = if ($location -eq 'Deny') { 'Deshabilitado' } else { 'Permitido / Por defecto' }; Detalle = 'Acceso global a ubicacion' }

        $script:TelemetryRows = $telemetryRows
        $script:CoreSvcRows = $coreSvcRows
        $script:PrivacyRows = $privacyRows
        $script:TelLevelDesc = $telLevelDesc
        return [pscustomobject]@{ Status='OK'; Warning=$false; Note="Telemetria: $telLevelDesc" }
    }
