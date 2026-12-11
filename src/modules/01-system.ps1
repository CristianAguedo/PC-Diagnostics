    function Invoke-Module-System {
        Write-SubStep "Indexando procesos activos y lineas de comando..."
        $map = @{}
        Get-CimInstance Win32_Process | ForEach-Object { $map[[int]$_.ProcessId] = $_ }
        $script:ProcMap = $map

        Write-SubStep "Leyendo sistema, BIOS, placa base y TPM..."
        $script:CS   = Get-CimInstance Win32_ComputerSystem
        $script:BB   = Get-CimInstance Win32_BaseBoard
        $script:BIOS = Get-CimInstance Win32_BIOS
        $script:OS   = Get-CimInstance Win32_OperatingSystem
        $script:DG   = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard
        $script:TPM  = Get-CimInstance -Namespace root\cimv2\security\microsofttpm -ClassName Win32_Tpm

        $script:SecBoot = $(try { Confirm-SecureBootUEFI } catch { 'No soportado / Legacy' })
        $secServices = ($script:DG.SecurityServicesRunning -join ', ')
        $script:Hvci = if ($script:DG -and $script:DG.SecurityServicesRunning -contains 2) { "Habilitado ($secServices)" } else { "Deshabilitado ($secServices)" }
        $biosDate = if ($script:BIOS.ReleaseDate) { $script:BIOS.ReleaseDate.ToString('yyyy-MM-dd') } else { '' }
        $script:Uptime = (Get-Date) - $script:OS.LastBootUpTime
        $script:UptimeStr = "{0}d {1}h {2}m" -f $script:Uptime.Days, $script:Uptime.Hours, $script:Uptime.Minutes

        if ($script:Uptime -and $script:Uptime.TotalDays -gt 14) {
            Add-Alert 'MEDIUM' 'Sistema' "El sistema lleva $([math]::Round($script:Uptime.TotalDays,1)) dias sin reiniciar." 'shutdown /r /t 60'
            Add-Rec 'OPTIMIZE' 'Estabilidad' "Uptime de $([math]::Round($script:Uptime.TotalDays,1)) dias" 'Reinicia Windows para limpiar memoria del kernel y aplicar actualizaciones pendientes.' 'shutdown /r /t 60'
        }

        Write-SubStep "Leyendo sensores termicos (si estan disponibles)..."
        $temps = @()
        $maxTempC = 0
        $thermalZones = Get-CimInstance -Namespace root\wmi -ClassName MSAcpi_ThermalZoneTemperature
        foreach ($tz in $thermalZones) {
            $celsius = [math]::Round(($tz.CurrentTemperature / 10.0) - 273.15, 1)
            if ($celsius -gt $maxTempC) { $maxTempC = $celsius }
            $crit = if ($tz.CriticalTripPoint) { "$([math]::Round(($tz.CriticalTripPoint / 10.0) - 273.15, 1)) C" } else { 'N/A' }
            $temps += [PSCustomObject]@{ Sensor = $tz.InstanceName; TempC = "$celsius C"; CriticoC = $crit }
            if ($celsius -ge 85) {
                Add-Alert 'HIGH' 'Temperatura' "El sensor termico $($tz.InstanceName) reporta $celsius C."
                Add-Rec 'CRITICAL' 'Termicas' "Temperatura alta ($celsius C)" 'Limpia ventilacion, revisa pasta termica y drivers de gestion termica (Intel DPTF/AMD chipset).' 'N/A'
            } elseif ($celsius -ge 70) {
                Add-Alert 'MEDIUM' 'Temperatura' "Sensor termico elevado $($tz.InstanceName): $celsius C."
                Add-Rec 'OPTIMIZE' 'Termicas' "Zona termica elevada ($celsius C)" 'Revisa carga en segundo plano y ventilacion; confirma drivers de plataforma termica.' 'N/A'
            }
        }
        $script:Temps = $temps
        $script:MaxTempC = $maxTempC

        $bbSerialRaw    = "$($script:BB.SerialNumber)"
        $bbSerialMask   = Mask-Secret $bbSerialRaw 4
        $biosSerialRaw  = "$($script:BIOS.SerialNumber)"
        $biosSerialMask = Mask-Secret $biosSerialRaw 4

        $script:SysRows = @(
            [PSCustomObject]@{ Item = 'Fabricante / Modelo'; Valor = "$($script:CS.Manufacturer) $($script:CS.Model) (SKU: $($script:CS.SystemSKUNumber))" }
            [PSCustomObject]@{ Item = 'Placa base'; Valor = "$($script:BB.Manufacturer) $($script:BB.Product)" }
            [PSCustomObject]@{ Item = 'Serial placa base'; Valor = (Make-SecretHtml $bbSerialRaw $bbSerialMask) }
            [PSCustomObject]@{ Item = 'BIOS Version / Fecha'; Valor = "$($script:BIOS.SMBIOSBIOSVersion) ($biosDate)" }
            [PSCustomObject]@{ Item = 'Serial del sistema'; Valor = (Make-SecretHtml $biosSerialRaw $biosSerialMask) }
            [PSCustomObject]@{ Item = 'Edicion de Windows'; Valor = "$($script:OS.Caption) $($script:OS.DisplayVersion) (Build $($script:OS.BuildNumber)) | $($script:OS.OSArchitecture)" }
            [PSCustomObject]@{ Item = 'Fecha de instalacion'; Valor = "$($script:OS.InstallDate)" }
            [PSCustomObject]@{ Item = 'Ultimo arranque / Uptime'; Valor = "$($script:OS.LastBootUpTime) ($($script:UptimeStr))" }
            [PSCustomObject]@{ Item = 'Secure Boot / TPM'; Valor = "SecureBoot: $($script:SecBoot) | TPM activo: $($script:TPM.IsActivated_InitialValue) (Spec: $($script:TPM.SpecVersion))" }
            [PSCustomObject]@{ Item = 'Integridad de memoria (HVCI)'; Valor = $script:Hvci }
        )

        $tempTxt = if ($maxTempC -gt 0) { "$maxTempC C" } else { 'N/A' }
        $note = "Temp max: $tempTxt"
        return [pscustomobject]@{ Status='OK'; Warning=$false; Note=$note }
    }
