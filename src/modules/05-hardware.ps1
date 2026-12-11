    function Invoke-Module-Hardware {
        Write-SubStep "Leyendo CPU..."
        $cpuRows = @()
        $cpuFirst = Get-CimInstance Win32_Processor | Select-Object -First 1
        $cpuRows = Get-CimInstance Win32_Processor | ForEach-Object {
            [PSCustomObject]@{
                Modelo       = $_.Name.Trim()
                NucleosHilos = "$($_.NumberOfCores)C / $($_.NumberOfLogicalProcessors)T"
                Velocidad    = "Base: $($_.MaxClockSpeed) MHz | Actual: $($_.CurrentClockSpeed) MHz"
                Cache_L2_L3  = "L2: $([math]::Round($_.L2CacheSize/1024,1)) MB | L3: $([math]::Round($_.L3CacheSize/1024,1)) MB"
                Socket_Carga = "$($_.SocketDesignation) | Carga: $($_.LoadPercentage)%"
            }
        }
        $script:CpuRows = $cpuRows
        $script:CpuFirst = $cpuFirst

        Write-SubStep "Calculando uso de RAM y pagefile..."
        $os = $script:OS
        $cs = $script:CS
        $ramFreeGB  = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
        $ramTotalGB = [math]::Round($cs.TotalPhysicalMemory / 1GB, 2)
        $ramUsedGB  = [math]::Round($ramTotalGB - $ramFreeGB, 2)
        $ramUsedPct = if ($ramTotalGB -gt 0) { [math]::Round(($ramUsedGB / $ramTotalGB) * 100, 1) } else { 0 }
        $script:RamFreeGB = $ramFreeGB; $script:RamTotalGB=$ramTotalGB; $script:RamUsedGB=$ramUsedGB; $script:RamUsedPct=$ramUsedPct
        if ($ramUsedPct -gt 85) {
            Add-Alert 'MEDIUM' 'Memoria' "Uso de RAM alto: $ramUsedPct% ($ramFreeGB GB libres de $ramTotalGB GB)."
            Add-Rec 'OPTIMIZE' 'Memoria / RAM' "RAM al $ramUsedPct% ($ramFreeGB GB libres)" 'Cierra apps/pestanas en segundo plano para reducir paginacion en disco.' 'N/A'
        }

        $pfUsage = Get-CimInstance Win32_PageFileUsage | ForEach-Object {
            [PSCustomObject]@{
                Archivo      = $_.Name
                Asignado_MB  = $_.AllocatedBaseSize
                UsoActual_MB = $_.CurrentUsage
                Pico_MB      = $_.PeakUsage
            }
        }
        $script:PagefileRows = $pfUsage

        Write-SubStep "Leyendo modulos de RAM..."
        $ramRows = Get-CimInstance Win32_PhysicalMemory | ForEach-Object {
            $speed = if ($_.ConfiguredClockSpeed) { $_.ConfiguredClockSpeed } else { $_.Speed }
            $type = switch ([int]$_.SMBIOSMemoryType) {
                20 { 'DDR' } 21 { 'DDR2' } 24 { 'DDR3' } 26 { 'DDR4' } 30 { 'LPDDR4' } 34 { 'DDR5' } 35 { 'LPDDR5' }
                default { if ($speed -ge 4267) { 'LPDDR4X/LPDDR5 (soldada)' } else { 'Desconocido / Soldada' } }
            }
            [PSCustomObject]@{
                Ranura    = $_.DeviceLocator
                Banco     = $_.BankLabel
                Capacidad = "$([math]::Round($_.Capacity/1GB, 2)) GB"
                Tipo      = $type
                Velocidad = "$speed MT/s"
                PartNumber= $_.PartNumber.Trim()
            }
        }
        $script:RamRows = $ramRows

        Write-SubStep "Leyendo GPU(s)..."
        $gpuRows = Get-CimInstance Win32_VideoController | ForEach-Object {
            $vram = if ($_.AdapterRAM -gt 0) { "$([math]::Round($_.AdapterRAM/1GB, 2)) GB" } else { 'N/A (integrada/compartida)' }
            $drvDate = ''
            try { if ($_.DriverDate) { $drvDate = ([Management.ManagementDateTimeConverter]::ToDateTime($_.DriverDate)).ToString('yyyy-MM-dd') } } catch { $drvDate = '' }
            [PSCustomObject]@{
                GPU        = $_.Name
                VRAM       = $vram
                Resolucion = "$($_.CurrentHorizontalResolution) x $($_.CurrentVerticalResolution) @ $($_.CurrentRefreshRate)Hz"
                Driver     = "$($_.DriverVersion) ($drvDate)"
                Estado     = $_.Status
            }
        }
        $script:GpuRows = $gpuRows

        $note = "RAM $ramUsedPct% | GPU: $(@($gpuRows).Count)"
        $status = if ($ramUsedPct -gt 90) { 'WARN' } else { 'OK' }
        return [pscustomobject]@{ Status=$status; Warning=($ramUsedPct -gt 85); Note=$note }
    }
