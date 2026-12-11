    function Invoke-Module-Storage {
        Write-SubStep "Consultando discos fisicos y SMART..."
        $phys = Get-PhysicalDisk | Sort-Object DeviceId
        $diskRows = @()
        foreach ($d in $phys) {
            $rel = $null
            try { $rel = $d | Get-StorageReliabilityCounter -ErrorAction SilentlyContinue } catch { }
            $temp = $null
            if ($rel -and $rel.Temperature) { $temp = "$($rel.Temperature) C" }
            $readErr = if ($rel -and $null -ne $rel.ReadErrorsTotal) { $rel.ReadErrorsTotal } else { $null }
            $readUnc = if ($rel -and $null -ne $rel.ReadErrorsUncorrected) { $rel.ReadErrorsUncorrected } else { $null }
            $writeErr = if ($rel -and $null -ne $rel.WriteErrorsTotal) { $rel.WriteErrorsTotal } else { $null }
            $wear = if ($rel -and $null -ne $rel.Wear) { $rel.Wear } else { $null }
            $hours = if ($rel -and $null -ne $rel.PowerOnHours) { $rel.PowerOnHours } else { $null }
            $health = [string]$d.HealthStatus
            $reason = if ($d.HealthStatus -ne 'Healthy') { $d.OperationalStatus } else { '' }
            $diskRows += [PSCustomObject]@{
                Disco      = $d.FriendlyName
                Tipo       = $d.MediaType
                Bus        = $d.BusType
                Tamano     = "$([math]::Round($d.Size/1GB, 0)) GB"
                Salud      = $health
                Temp       = $temp
                ErroresLec = $readErr
                LecNoCorr  = $readUnc
                ErroresEsc = $writeErr
                Desgaste   = $wear
                HorasEnc   = $hours
                Motivo     = $reason
            }
            if ($d.HealthStatus -ne 'Healthy') {
                Add-Alert 'HIGH' 'Almacenamiento' "Disco '$($d.FriendlyName)' reporta estado $($d.HealthStatus) ($($d.OperationalStatus))." 'chkdsk C: /scan'
                Add-Rec 'CRITICAL' 'Almacenamiento' "Disco '$($d.FriendlyName)' en riesgo ($($d.HealthStatus))" 'Haz backup inmediato y ejecuta diagnostico del fabricante / CHKDSK.' 'chkdsk C: /scan'
            }
            if ($null -ne $readUnc -and [int]$readUnc -gt 0) {
                Add-Alert 'HIGH' 'Almacenamiento' "Disco '$($d.FriendlyName)' tiene $readUnc errores de lectura no corregidos." 'chkdsk C: /scan'
                Add-Rec 'CRITICAL' 'Almacenamiento' "Errores no corregidos en '$($d.FriendlyName)'" 'Respalda datos y revisa el disco (SMART/fabricante). Posible falla inminente.' 'chkdsk C: /scan'
            }
            if ($null -ne $wear -and [int]$wear -ge 90) {
                Add-Alert 'MEDIUM' 'Almacenamiento' "SSD '$($d.FriendlyName)' con desgaste reportado $wear%." 'N/A'
                Add-Rec 'OPTIMIZE' 'Almacenamiento' "SSD con alto desgaste ($wear%)" 'Planifica reemplazo y manten backups al día.' 'N/A'
            }
        }
        $script:DiskRows = $diskRows

        $boot = $diskRows | Where-Object { $_.Bus -eq 'NVMe' -or $_.Tipo -eq 'SSD' } | Select-Object -First 1
        if (-not $boot) { $boot = $diskRows | Select-Object -First 1 }
        $script:MainDiskHealth = if ($boot) { [string]$boot.Salud } else { 'N/A' }
        $script:MainDiskTemp = if ($boot -and $boot.Temp) { [string]$boot.Temp } else { 'N/A' }

        Write-SubStep "Leyendo volumenes, TRIM y uso..."
        $vols = Get-Volume | Where-Object { $_.DriveLetter -and $_.Size -gt 0 }
        $volRows = @()
        $fsInfo = fsutil fsinfo volumeinfo C:\ 2>&1 | Out-String
        $trimC = if ($fsInfo -match 'TRIM') { 'Detectado (ver fsutil)' } else { 'N/A' }
        foreach ($v in $vols) {
            $sizeGB = [math]::Round($v.Size/1GB, 2)
            $freeGB = [math]::Round($v.SizeRemaining/1GB, 2)
            $usedPct = if ($sizeGB -gt 0) { [math]::Round((($sizeGB - $freeGB) / $sizeGB) * 100, 1) } else { 0 }
            $volRows += [PSCustomObject]@{
                Letra      = "$($v.DriveLetter):"
                Etiqueta   = $v.FileSystemLabel
                FileSystem = $v.FileSystem
                Tamano_GB  = $sizeGB
                Libre_GB   = $freeGB
                Usado_Pct  = "$usedPct%"
                Salud      = $v.HealthStatus
                TRIM       = if ($v.DriveLetter -eq 'C') { $trimC } else { 'N/A' }
            }
            if ($v.DriveLetter -eq 'C' -and $freeGB -lt 15) {
                Add-Alert 'MEDIUM' 'Almacenamiento' "Queda poco espacio en C: ($freeGB GB libres, $usedPct% usado)." 'cleanmgr /sagerun:1'
                Add-Rec 'OPTIMIZE' 'Almacenamiento' "Poco espacio libre en C: ($freeGB GB)" 'Libera espacio (temporales, descargas, vaciar papelera, Storage Sense).' 'cleanmgr /sagerun:1'
            }
        }
        $script:VolRows = $volRows

        Write-SubStep "Buscando eventos de disco/controlador (ultimas 24h)..."
        $diskEventRows = @()
        try {
            $sinceDisk = (Get-Date).AddHours(-24)
            $diskEvents = Get-WinEvent -FilterHashtable @{ LogName='System'; Level=1,2,3; StartTime=$sinceDisk } -MaxEvents 120 -ErrorAction SilentlyContinue |
                Where-Object { $_.Id -in 7,51,55,129,153,154,157 -or $_.ProviderName -match 'disk|stor|ntfs|volsnap' }
            foreach ($ev in @($diskEvents | Select-Object -First 20)) {
                $msg = ($ev.Message -replace "\s+", ' ').Trim()
                $diskEventRows += [PSCustomObject]@{
                    Fecha   = $ev.TimeCreated.ToString('yyyy-MM-dd HH:mm')
                    Nivel   = $ev.LevelDisplayName
                    Origen  = $ev.ProviderName
                    Id      = $ev.Id
                    Mensaje = (Short-Text $msg 220)
                }
            }
            $critDisk = @($diskEventRows | Where-Object { $_.Id -in 7,51,129,153,154,157 }).Count
            if ($critDisk -gt 0) {
                Add-Alert 'HIGH' 'Almacenamiento' "Se detectaron $critDisk evento(s) de disco/controlador (IDs 7/51/129/153/154/157) en las últimas 24h." 'chkdsk C: /scan'
                Add-Rec 'CRITICAL' 'Almacenamiento' 'Errores de disco/controlador en eventos' 'Respalda datos y revisa salud del disco/cable/controlador (SMART, CHKDSK, fabricante).' 'chkdsk C: /scan'
            }
        } catch { }
        $script:DiskEventRows = $diskEventRows

        Write-SubStep "Calculando espacio temporal/junk (solo calculo, no borra)..."
        $junkPaths = @(
            @{ Name='Temp usuario'; Path=$env:TEMP },
            @{ Name='Temp Windows'; Path='C:\Windows\Temp' },
            @{ Name='Windows Update cache'; Path='C:\Windows\SoftwareDistribution\Download' },
            @{ Name='WER ReportQueue'; Path="$env:ProgramData\Microsoft\Windows\WER\ReportQueue" },
            @{ Name='CrashDumps'; Path='C:\Windows\Minidump' }
        )
        $junkRows = @()
        $totalJunkMB = 0
        foreach ($jp in $junkPaths) {
            if (Test-Path -LiteralPath $jp.Path) {
                $size = (Get-ChildItem -LiteralPath $jp.Path -Recurse -Force | Measure-Object -Property Length -Sum).Sum
                $mb = [math]::Round(($size / 1MB), 1)
                $totalJunkMB += $mb
                $junkRows += [PSCustomObject]@{
                    Categoria = $jp.Name
                    Ruta      = $jp.Path
                    Tamano_MB = $mb
                    Accion    = if ($mb -gt 100) { 'Recomendado limpiar' } else { 'OK' }
                }
            }
        }
        $script:JunkRows = $junkRows
        $script:TotalJunkMB = [math]::Round($totalJunkMB, 1)
        if ($totalJunkMB -gt 1024) {
            Add-Alert 'MEDIUM' 'Limpieza' "Aprox. $([math]::Round($totalJunkMB/1024,2)) GB en temporales/junk. Se puede liberar espacio." 'cleanmgr.exe'
            Add-Rec 'OPTIMIZE' 'Almacenamiento' "Temporales acumulados ($([math]::Round($totalJunkMB/1024,2)) GB)" 'Ejecuta Liberador de espacio en disco / Storage Sense.' 'cleanmgr.exe'
        }

        $status = if ($script:MainDiskHealth -ne 'Healthy' -and $script:MainDiskHealth -ne 'N/A') { 'WARN' } else { 'OK' }
        return [pscustomobject]@{ Status=$status; Warning=($status -eq 'WARN'); Note="Discos: $(@($diskRows).Count) | Junk: $($script:TotalJunkMB) MB" }
    }
