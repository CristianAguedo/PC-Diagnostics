    # ---------------------------
    # Inicializacion de salida y estado
    # ---------------------------
    function Resolve-OutputFolder {
        if ($script:Config.OutputFolder -and (Test-Path -LiteralPath $script:Config.OutputFolder -PathType Container)) {
            return $script:Config.OutputFolder
        }
        $candidates = @(
            [Environment]::GetFolderPath('Desktop'),
            (Join-Path $env:USERPROFILE 'OneDrive\Desktop'),
            (Join-Path $env:USERPROFILE 'Desktop'),
            $env:USERPROFILE,
            $env:TEMP
        )
        foreach ($c in $candidates) {
            if ($c -and (Test-Path -LiteralPath $c -PathType Container)) { return $c }
        }
        return $env:TEMP
    }

    $script:Stamp = Get-Date -Format 'yyyy-MM-dd_HH-mm'
    $script:OutFolder = Resolve-OutputFolder
    $script:OutHtml = Join-Path $script:OutFolder "PC_Diagnostics_$($script:Stamp).html"
    $script:OutJson = Join-Path $script:OutFolder "PC_Diagnostics_$($script:Stamp).json"
    $script:OutMd   = Join-Path $script:OutFolder "PC_Diagnostics_$($script:Stamp).md"
    $script:BatFile = Join-Path $env:TEMP "battery_$($script:Stamp).html"

    # Estado compartido entre modulos
    $script:ProcMap = @{}
    $script:CS = $null; $script:BB = $null; $script:BIOS = $null; $script:OS = $null
    $script:DG = $null; $script:TPM = $null
    $script:SecBoot = 'N/A'; $script:Hvci = 'N/A'; $script:UptimeStr = 'N/A'; $script:Uptime = $null
    $script:Temps = @(); $script:MaxTempC = 0; $script:SysRows = @()
    $script:LicenseRows = @()
    $script:SecRows = @(); $script:CustomRoots = @(); $script:FwAllowRules = @()
    $script:TelemetryRows = @(); $script:CoreSvcRows = @(); $script:PrivacyRows = @(); $script:TelLevelDesc = 'N/A'
    $script:CpuRows = @(); $script:CpuFirst = $null; $script:RamRows = @(); $script:PagefileRows = @(); $script:GpuRows = @()
    $script:RamFreeGB = 0; $script:RamTotalGB = 0; $script:RamUsedGB = 0; $script:RamUsedPct = 0
    $script:PnpErr = @()
    $script:DiskRows = @(); $script:VolRows = @(); $script:JunkRows = @(); $script:TotalJunkMB = 0
    $script:MainDiskHealth = 'N/A'; $script:MainDiskTemp = 'N/A'
    $script:AdapterRows = @(); $script:IpRows = @(); $script:RouteRows = @(); $script:WifiProfiles = @(); $script:NetDiag = ''
    $script:LinkRows = @(); $script:KpiNetStatus = 'N/A'; $script:KpiNetColor = '#64748b'
    $script:ListenRows = @(); $script:EstRows = @()
    $script:TopProc = @(); $script:StartupRows = @(); $script:SvcRows = @()
    $script:LocalUsers = @(); $script:LocalAdmins = @(); $script:UpdateRows = @(); $script:PathUser = ''; $script:PathSystem = ''
    $script:PowerRows = @(); $script:BatSummaryRows = @(); $script:BatHtmlPath = ''; $script:KpiBattery = 'N/A'; $script:KpiBatColor = '#64748b'; $script:MemDiagRows = @()
    $script:DumpRows = @(); $script:CrashRows = @(); $script:EventErrorRows = @()
    $script:ProgRows = @()
    $script:ScheduledRows = @(); $script:ShareRows = @(); $script:HostsRows = @(); $script:ProxyRows = @(); $script:PendingRebootRows = @()
    $script:DefaultGateway = $null

