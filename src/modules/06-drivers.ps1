    function Invoke-Module-Drivers {
        Write-SubStep "Buscando dispositivos con error o driver faltante..."
        $pnpErr = Get-CimInstance Win32_PnPEntity | Where-Object { $_.ConfigManagerErrorCode -ne 0 } | ForEach-Object {
            $errDesc = switch ([int]$_.ConfigManagerErrorCode) {
                1  { 'No configurado correctamente' }
                3  { 'Driver da?ado o faltante' }
                10 { 'No puede iniciar' }
                12 { 'Conflicto de recursos' }
                18 { 'Reinstalar drivers' }
                19 { 'Registro corrupto' }
                22 { 'Deshabilitado' }
                28 { 'Drivers no instalados' }
                29 { 'Deshabilitado por firmware (BIOS)' }
                31 { 'No funciona correctamente' }
                43 { 'Detenido por errores (Codigo 43)' }
                45 { 'No conectado fisicamente' }
                default { "Codigo de error $($_.ConfigManagerErrorCode)" }
            }
            $issue = $errDesc
            $fix = 'Actualizar driver desde el fabricante'
            $link = "https://www.google.com/search?q=$([Uri]::EscapeDataString($_.Name + ' ' + $script:CS.Manufacturer + ' driver download'))"
            if ($_.ConfigManagerErrorCode -eq 29) {
                $issue = "Deshabilitado en BIOS/firmware (generalmente no critico si no se usa). $errDesc"
                $fix = 'Opcional: habilitar en BIOS o ignorar si no se usa (I2C/INT33D5)'
                $link = 'https://www.intel.com/content/www/us/en/support/articles/000005657/software/chipset-software.html'
            }
            if ($_.ConfigManagerErrorCode -eq 28) {
                $fix = 'Descargar/instalar driver (Intel DTT/Chipset/GPU suelen resolverlo)'
                $link = "https://www.google.com/search?q=$([Uri]::EscapeDataString($script:CS.Manufacturer + ' ' + $script:CS.Model + ' drivers support'))"
            }
            [PSCustomObject]@{
                Dispositivo = $_.Name
                Estado      = $errDesc
                Issue       = $issue
                Fix         = $fix
                HardwareID  = ($_.HardwareID -join ', ')
                Link        = $link
            }
        }

        if ($pnpErr.Count -gt 0) {
            Add-Alert 'HIGH' 'Drivers' "Se detectaron $($pnpErr.Count) dispositivos con errores/faltantes en Device Manager." 'devmgmt.msc'
            Add-Rec 'CRITICAL' 'Drivers' "$($pnpErr.Count) dispositivos con error/faltante" 'Instala drivers faltantes (prioriza chipset/plataforma termica/GPU).' 'devmgmt.msc'
        }
        $script:PnpErr = $pnpErr
        $status = if ($pnpErr.Count -gt 0) { 'WARN' } else { 'OK' }
        return [pscustomobject]@{ Status=$status; Warning=($pnpErr.Count -gt 0); Note="$($pnpErr.Count) con error" }
    }
