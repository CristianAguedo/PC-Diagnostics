    function Invoke-Module-Security {
        $secRows = @()

        Write-SubStep "Comprobando Microsoft Defender..."
        $mp = Get-MpComputerStatus
        if ($mp) {
            $secRows += [PSCustomObject]@{ Control = 'Windows Defender Antivirus'; Estado = "Habilitado ($($mp.RealTimeProtectionEnabled))"; Detalle = "Firmas: $($mp.AntivirusSignatureLastUpdated)" }
            $secRows += [PSCustomObject]@{ Control = 'Proteccion contra manipulacion'; Estado = if ($mp.IsTamperProtected) { 'Habilitado' } else { 'DESHABILITADO' }; Detalle = 'Evita que malware desactive Defender' }
            $secRows += [PSCustomObject]@{ Control = 'Proteccion en la nube / comportamiento'; Estado = "Cloud: $($mp.IoavProtectionEnabled) / Behavior: $($mp.BehaviorMonitorEnabled)"; Detalle = 'Deteccion heuristica en tiempo real' }
            if (-not $mp.RealTimeProtectionEnabled) {
                Add-Alert 'HIGH' 'Seguridad' 'La proteccion en tiempo real de Windows Defender esta DESACTIVADA.' 'Set-MpPreference -DisableRealtimeMonitoring $false'
                Add-Rec 'CRITICAL' 'Antivirus' 'Proteccion en tiempo real desactivada' 'Reactiva Defender inmediatamente.' 'Set-MpPreference -DisableRealtimeMonitoring $false'
            }
            if (-not $mp.IsTamperProtected) {
                Add-Alert 'MEDIUM' 'Seguridad' 'La proteccion contra manipulacion de Defender esta desactivada.' 'start windowsdefender://threatsettings'
                Add-Rec 'CRITICAL' 'Hardening' 'Tamper Protection desactivado' 'Activa Tamper Protection en Seguridad de Windows.' 'start windowsdefender://threatsettings'
            }
        } else {
            $secRows += [PSCustomObject]@{ Control = 'Windows Defender Antivirus'; Estado = 'No disponible'; Detalle = 'No se pudo consultar Get-MpComputerStatus' }
        }

        Write-SubStep "Consultando productos antivirus registrados..."
        $avList = Get-CimInstance -Namespace root\SecurityCenter2 -ClassName AntiVirusProduct
        foreach ($av in $avList) {
            $secRows += [PSCustomObject]@{ Control = "AV registrado: $($av.displayName)"; Estado = "Estado (0x$($av.productState.ToString('X')))"; Detalle = $av.pathToSignedProductExe }
        }

        Write-SubStep "Revisando exclusiones de Defender..."
        $mpPref = Get-MpPreference
        $exclList = @($mpPref.ExclusionPath) + @($mpPref.ExclusionProcess) + @($mpPref.ExclusionExtension) | Where-Object { $_ -and $_.Trim() -ne '' }
        if ($exclList.Count -gt 0) {
            $excl = ($exclList -join ', ')
            $secRows += [PSCustomObject]@{ Control = 'Exclusiones de Defender'; Estado = 'CONFIGURADO'; Detalle = $excl }
            Add-Alert 'HIGH' 'Exclusiones Defender' "Exclusiones configuradas en Defender: $excl"
            Add-Rec 'CRITICAL' 'Antivirus' 'Existen exclusiones en Defender' 'Revisa y elimina exclusiones no necesarias (riesgo comun de malware).' 'N/A'
        } else {
            $secRows += [PSCustomObject]@{ Control = 'Exclusiones de Defender'; Estado = 'Ninguna'; Detalle = 'Sin rutas/procesos/extensiones excluidos' }
        }

        Write-SubStep "Comprobando firewall por perfil..."
        $fwProfiles = Get-NetFirewallProfile
        foreach ($fw in $fwProfiles) {
            $secRows += [PSCustomObject]@{
                Control = "Firewall de Windows ($($fw.Name))"
                Estado  = if ($fw.Enabled) { 'Habilitado' } else { 'DESHABILITADO' }
                Detalle = "Inbound: $($fw.DefaultInboundAction) | Outbound: $($fw.DefaultOutboundAction)"
            }
            if (-not $fw.Enabled) {
                Add-Alert 'HIGH' 'Firewall' "El firewall esta DESHABILITADO en perfil $($fw.Name)." "Set-NetFirewallProfile -Profile $($fw.Name) -Enabled True"
                Add-Rec 'CRITICAL' 'Firewall' "Firewall desactivado en $($fw.Name)" "Activa el firewall en perfil $($fw.Name)." "Set-NetFirewallProfile -Profile $($fw.Name) -Enabled True"
            }
        }

        Write-SubStep "Verificando SMBv1, PowerShell v2, RDP y UAC..."
        $smb1 = Get-SmbServerConfiguration
        $smb1Enabled = if ($smb1) { [bool]$smb1.EnableSMB1Protocol } else { $false }
        $secRows += [PSCustomObject]@{
            Control = 'Protocolo SMBv1'
            Estado  = if ($smb1Enabled) { 'VULNERABLE' } else { 'Seguro (Deshabilitado)' }
            Detalle = 'Protocolo legado explotado por EternalBlue/WannaCry'
        }
        if ($smb1Enabled) {
            Add-Alert 'HIGH' 'Vulnerabilidad' 'SMBv1 esta HABILITADO (vulnerabilidad critica de red).' 'Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force'
            Add-Rec 'CRITICAL' 'Vulnerabilidad' 'SMBv1 activo' 'Deshabilita SMBv1 inmediatamente.' 'Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force'
        }

        $ps2 = Get-WindowsOptionalFeature -Online -FeatureName MicrosoftWindowsPowerShellV2Root
        $ps2Enabled = ($ps2 -and $ps2.State -eq 'Enabled')
        $secRows += [PSCustomObject]@{
            Control = 'PowerShell v2 (motor legado)'
            Estado  = if ($ps2Enabled) { 'Expuesto' } else { 'Seguro (Deshabilitado)' }
            Detalle = 'Motor legado que evita logging moderno (downgrade attacks)'
        }
        if ($ps2Enabled) {
            Add-Alert 'MEDIUM' 'Vulnerabilidad' 'PowerShell v2 esta habilitado.' 'Disable-WindowsOptionalFeature -Online -FeatureName MicrosoftWindowsPowerShellV2Root -NoRestart'
            Add-Rec 'OPTIMIZE' 'Hardening' 'PowerShell 2.0 habilitado' 'Deshabilita el motor legado PowerShell v2.' 'Disable-WindowsOptionalFeature -Online -FeatureName MicrosoftWindowsPowerShellV2Root -NoRestart'
        }

        $rdpDeny = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' -Name 'fDenyTSConnections' -ErrorAction SilentlyContinue).fDenyTSConnections
        $rdpNla  = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp' -Name 'UserAuthentication' -ErrorAction SilentlyContinue).UserAuthentication
        $rdpStatus = if ($rdpDeny -eq 0) { if ($rdpNla -eq 1) { 'Habilitado (NLA activo)' } else { 'VULNERABLE (sin NLA)' } } else { 'Deshabilitado' }
        $secRows += [PSCustomObject]@{
            Control = 'Escritorio remoto (RDP)'
            Estado  = $rdpStatus
            Detalle = "fDenyTSConnections=$rdpDeny | NLA=$rdpNla"
        }
        if ($rdpDeny -eq 0 -and $rdpNla -ne 1) {
            Add-Alert 'HIGH' 'Vulnerabilidad' 'RDP habilitado SIN NLA.' 'Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp" -Name "UserAuthentication" -Value 1'
            Add-Rec 'CRITICAL' 'RDP' 'RDP sin NLA' 'Activa NLA o deshabilita RDP si no se usa.' 'Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp" -Name "UserAuthentication" -Value 1'
        }

        $uacVal = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -Name 'EnableLUA' -ErrorAction SilentlyContinue).EnableLUA
        $smartScreen = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer' -Name 'SmartScreenEnabled' -ErrorAction SilentlyContinue).SmartScreenEnabled
        $secRows += [PSCustomObject]@{ Control = 'UAC (Control de cuentas)'; Estado = if ($uacVal -eq 1) { 'Habilitado' } else { 'DESHABILITADO' }; Detalle = "EnableLUA=$uacVal" }
        $secRows += [PSCustomObject]@{ Control = 'SmartScreen'; Estado = if ($smartScreen) { $smartScreen } else { 'Activo/Defender' }; Detalle = 'Filtro para descargas y apps desconocidas' }
        if ($uacVal -ne 1) {
            Add-Alert 'HIGH' 'Seguridad' 'UAC esta deshabilitado.' 'Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "EnableLUA" -Value 1'
            Add-Rec 'CRITICAL' 'Hardening' 'UAC deshabilitado' 'Habilita UAC para reducir escalado de privilegios silencioso.' 'Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "EnableLUA" -Value 1'
        }

        Write-SubStep "Comprobando BitLocker, SMB signing y LSA..."
        $blVols = Get-BitLockerVolume
        foreach ($bl in $blVols) {
            $secRows += [PSCustomObject]@{
                Control = "BitLocker ($($bl.MountPoint))"
                Estado  = "$($bl.ProtectionStatus) ($($bl.VolumeStatus))"
                Detalle = "Metodo: $($bl.EncryptionMethod) | Cifrado: $($bl.EncryptionPercentage)%"
            }
        }

        $smbClientSign = (Get-SmbClientConfiguration).RequireSecuritySignature
        $smbServerSign = (Get-SmbServerConfiguration).RequireSecuritySignature
        $secRows += [PSCustomObject]@{ Control = 'Firma SMB (cliente/servidor)'; Estado = if ($smbClientSign -or $smbServerSign) { 'Parcial/Activa' } else { 'No requerida' }; Detalle = "Cliente=$smbClientSign | Servidor=$smbServerSign" }
        if (-not $smbServerSign) {
            Add-Rec 'OPTIMIZE' 'Hardening' 'Firma SMB del servidor no requerida' 'Considera exigir firma SMB en redes no confiables.' 'Set-SmbServerConfiguration -RequireSecuritySignature $true -Force'
        }

        $lsa = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' -Name 'RunAsPPL' -ErrorAction SilentlyContinue).RunAsPPL
        $secRows += [PSCustomObject]@{ Control = 'LSA Protection (RunAsPPL)'; Estado = if ($lsa -eq 1) { 'Habilitado' } else { 'No habilitado' }; Detalle = "RunAsPPL=$lsa" }
        if ($lsa -ne 1) {
            Add-Rec 'OPTIMIZE' 'Hardening' 'LSA Protection no habilitado' 'Habilita LSA Protection para proteger credenciales (si es compatible).' 'N/A'
        }

        $execPolicy = Get-ExecutionPolicy -List | Select-Object Scope,ExecutionPolicy
        $epText = ($execPolicy | ForEach-Object { "$($_.Scope)=$($_.ExecutionPolicy)" }) -join '; '
        $secRows += [PSCustomObject]@{ Control = 'Politica de ejecucion PowerShell'; Estado = 'Informativo'; Detalle = $epText }

        Write-SubStep "Verificando Secure Boot, TPM y protecciones basadas en virtualizacion..."
        $secureBoot = 'N/A'
        try {
            $sb = Confirm-SecureBootUEFI
            $secureBoot = if ($sb) { 'Habilitado' } else { 'Deshabilitado' }
        } catch { $secureBoot = 'No disponible (BIOS/Legacy o sin permisos)' }
        $secRows += [PSCustomObject]@{ Control = 'Secure Boot'; Estado = $secureBoot; Detalle = 'Protege el arranque contra bootkits' }
        if ($secureBoot -eq 'Deshabilitado') {
            Add-Rec 'OPTIMIZE' 'Hardening' 'Secure Boot deshabilitado' 'Activa Secure Boot en UEFI si el hardware/OS lo soporta.' 'N/A'
        }

        $tpmPresent = $false; $tpmReady = $false; $tpmVer = 'N/A'
        try {
            $tpm = Get-Tpm
            if ($tpm) {
                $tpmPresent = [bool]$tpm.TpmPresent
                $tpmReady = [bool]$tpm.TpmReady
                $tpmVer = [string]$tpm.ManufacturerVersion
            }
        } catch {
            try {
                $tpmWmi = Get-CimInstance -Namespace root\CIMV2\Security\MicrosoftTpm -ClassName Win32_Tpm -ErrorAction SilentlyContinue
                if ($tpmWmi) { $tpmPresent = $true; $tpmReady = [bool]$tpmWmi.IsReady_InitialValue; $tpmVer = [string]$tpmWmi.SpecVersion }
            } catch { }
        }
        $tpmEstado = if ($tpmPresent -and $tpmReady) { 'Presente y listo' } elseif ($tpmPresent) { 'Presente (no listo)' } else { 'No detectado' }
        $secRows += [PSCustomObject]@{ Control = 'TPM'; Estado = $tpmEstado; Detalle = "Version/Fabricante: $tpmVer" }
        if (-not $tpmPresent) {
            Add-Rec 'INFO' 'Hardening' 'TPM no detectado' 'Sin TPM se limitan BitLocker/Windows Hello/funciones de seguridad modernas.' 'N/A'
        }

        $dg = $null
        try { $dg = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard -ErrorAction SilentlyContinue } catch { }
        $vbsStatus = 'N/A'; $credGuard = 'N/A'; $hvci = 'N/A'
        if ($dg) {
            $vbsStatus = switch ([int]$dg.VirtualizationBasedSecurityStatus) { 0 { 'Deshabilitado' } 1 { 'Habilitado (sin ejecutar)' } 2 { 'En ejecucion' } default { [string]$dg.VirtualizationBasedSecurityStatus } }
            $cgServices = @($dg.SecurityServicesRunning)
            $credGuard = if ($cgServices -contains 1) { 'En ejecucion' } elseif (@($dg.SecurityServicesConfigured) -contains 1) { 'Configurado' } else { 'No configurado' }
            $hvci = if ($cgServices -contains 2) { 'En ejecucion (Memory Integrity)' } elseif (@($dg.SecurityServicesConfigured) -contains 2) { 'Configurado' } else { 'No configurado' }
        } else {
            # Fallback registro HVCI
            $hvciReg = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' -Name 'Enabled' -ErrorAction SilentlyContinue).Enabled
            if ($null -ne $hvciReg) { $hvci = if ($hvciReg -eq 1) { 'Habilitado (registro)' } else { 'Deshabilitado' } }
        }
        $secRows += [PSCustomObject]@{ Control = 'VBS (Virtualization Based Security)'; Estado = $vbsStatus; Detalle = 'Base para HVCI/Credential Guard' }
        $secRows += [PSCustomObject]@{ Control = 'Credential Guard'; Estado = $credGuard; Detalle = 'Protege credenciales en memoria' }
        $secRows += [PSCustomObject]@{ Control = 'HVCI / Memory Integrity'; Estado = $hvci; Detalle = 'Bloquea drivers/codigo no firmado en kernel' }
        if ($hvci -match 'No configurado|Deshabilitado') {
            Add-Rec 'OPTIMIZE' 'Hardening' 'Memory Integrity (HVCI) no activo' 'Activa Integridad de memoria en Seguridad de Windows > Aislamiento del nucleo (si es compatible).' 'start windowsdefender://devicesecurity'
        }

        # Advertencia BitLocker en OS
        try {
            $osBl = $blVols | Where-Object { $_.VolumeType -eq 'OperatingSystem' } | Select-Object -First 1
            if ($osBl -and $osBl.ProtectionStatus -ne 'On') {
                Add-Alert 'MEDIUM' 'Seguridad' "BitLocker no esta protegiendo el volumen del sistema ($($osBl.MountPoint))." 'Manage-bde -status'
                Add-Rec 'OPTIMIZE' 'Seguridad' 'BitLocker no activo en el sistema' 'Considera activar BitLocker para proteger datos en caso de robo/perdida.' 'start ms-settings:deviceencryption'
            }
        } catch { }

        Write-SubStep "Auditando certificados raiz no estandar..."
        $customRoots = Get-ChildItem Cert:\LocalMachine\Root | Where-Object {
            $_.Issuer -notmatch '(Microsoft|DigiCert|VeriSign|GlobalSign|Entrust|GeoTrust|Thawte|Baltimore|COMODO|USERTrust|Sectigo|Let''s Encrypt|Google|Apple|Amazon|Starfield|Go Daddy|IdenTrust|QuoVadis|SwissSign|Certum|Actalis|Buypass|HARICA|SSL\.com|TWCA|XRamp|AffirmTrust|ISRG Root|D-TRUST|T-TeleSec|e-Szigno|ACCV|ANF|Certigna|NetLock|Microsec|Trustwave|SecureTrust)'
        } | Select-Object @{n='Subject';e={$_.Subject}}, @{n='Issuer';e={$_.Issuer}}, @{n='NotAfter';e={$_.NotAfter.ToString('yyyy-MM-dd')}}, Thumbprint

        if ($customRoots.Count -gt 0) {
            Add-Alert 'MEDIUM' 'Certificados' "Se encontraron $($customRoots.Count) certificados raiz no estandar (verifica si son de proxy/AV corporativo)."
        }

        Write-SubStep "Listando reglas de firewall entrantes permitidas (resumen)..."
        $fwAllowRules = Get-NetFirewallRule -Direction Inbound -Action Allow -Enabled True |
            Where-Object {
                $_.Name -notmatch '^\{' -and
                $_.DisplayName -notmatch '^(Core Networking|Network Discovery|File and Printer Sharing|Delivery Optimization|Connected Devices|WFD|Cast to Device|DIAL|mDNS|Wireless Display|AllJoyn|Windows Defender|xbox|Cortana|Microsoft Store|Desktop App Web Viewer)'
            } |
            Select-Object -First 40 | ForEach-Object {
                $pf = $_ | Get-NetFirewallPortFilter
                [PSCustomObject]@{
                    Regla    = $_.DisplayName
                    Perfil   = $_.Profile
                    Protocolo= $pf.Protocol
                    Puerto   = ($pf.LocalPort -join ', ')
                    Programa = ($_ | Get-NetFirewallApplicationFilter).Program
                }
            }

        $script:SecRows = $secRows
        $script:CustomRoots = $customRoots
        $script:FwAllowRules = $fwAllowRules
        return [pscustomobject]@{ Status='OK'; Warning=$false; Note="$($secRows.Count) controles" }
    }
