    function Invoke-Module-Licenses {
        Write-SubStep "Buscando clave OEM embebida..."
        $licenseRows = @()
        $oemKey = (Get-CimInstance -ClassName SoftwareLicensingService).OA3xOriginalProductKey
        if ($oemKey) {
            $maskedOem = Mask-Secret $oemKey 5 -IsKey
            $licenseRows += [PSCustomObject]@{
                Producto = 'Windows (BIOS/UEFI OEM)'
                Estado   = 'Embebida en placa'
                Canal    = 'OEM'
                Clave    = (Make-SecretHtml $oemKey $maskedOem)
            }
        }

        Write-SubStep "Consultando licencias Windows/Office..."
        $slp = Get-CimInstance -ClassName SoftwareLicensingProduct | Where-Object {
            $_.PartialProductKey -and $_.Name -match '(Windows|Office)'
        }
        foreach ($lic in $slp) {
            $statusTxt = switch ($lic.LicenseStatus) {
                0 { 'Sin licencia' }
                1 { 'Licenciado (Activo)' }
                2 { 'Periodo de gracia OOB' }
                3 { 'Periodo de gracia OOT' }
                4 { 'No genuino' }
                5 { 'Notificacion' }
                6 { 'Periodo extendido' }
                default { "Codigo $($lic.LicenseStatus)" }
            }
            if ($lic.LicenseStatus -ne 1 -and $lic.Name -match 'Windows') {
                Add-Alert 'MEDIUM' 'Licencia' "La licencia '$($lic.Name)' no esta activa ($statusTxt)." 'slmgr /ato'
            }
            $licenseRows += [PSCustomObject]@{
                Producto = $lic.Name
                Estado   = $statusTxt
                Canal    = $lic.Description
                Clave    = "XXXXX-XXXXX-XXXXX-XXXXX-$($lic.PartialProductKey)"
            }
        }

        Write-SubStep "Verificando servidor KMS configurado..."
        $kmsServer = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SoftwareProtectionPlatform' -Name 'KeyManagementServiceName' -ErrorAction SilentlyContinue).KeyManagementServiceName
        if ($kmsServer) {
            Add-Alert 'HIGH' 'Licencia / KMS' "Servidor KMS configurado manualmente: $kmsServer" 'slmgr /ckms'
            Add-Rec 'CRITICAL' 'Licencias' "Servidor KMS personalizado ($kmsServer)" 'Elimina el host KMS no autorizado si no es un entorno corporativo.' 'slmgr /ckms'
            $licenseRows += [PSCustomObject]@{
                Producto = 'Servidor KMS registrado'
                Estado   = 'Configurado manualmente'
                Canal    = 'KMS'
                Clave    = $kmsServer
            }
        }

        $script:LicenseRows = $licenseRows
        return [pscustomobject]@{ Status='OK'; Warning=$false; Note="$($licenseRows.Count) entradas" }
    }
