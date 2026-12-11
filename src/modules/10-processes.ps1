    function Invoke-Module-Processes {
        Write-SubStep "Top procesos por CPU y memoria..."
        $procCpu = Get-CimInstance Win32_PerfFormattedData_PerfProc_Process |
            Where-Object { $_.Name -notin @('_Total','Idle') } |
            Sort-Object PercentProcessorTime -Descending |
            Select-Object -First 10

        $procMem = Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 10

        $topProc = @()
        foreach ($p in $procCpu) {
            $mem = $procMem | Where-Object { $_.Id -eq [int]$p.IDProcess } | Select-Object -First 1
            $ws = if ($mem) { [math]::Round($mem.WorkingSet64/1MB, 0) } else { 0 }
            $cmd = (Get-Prop $script:ProcMap[[int]$p.IDProcess] 'CommandLine' '')
            $topProc += [PSCustomObject]@{
                Nombre = $p.Name
                PID = $p.IDProcess
                CPU_Pct = $p.PercentProcessorTime
                RAM_MB = $ws
                CommandLine = $cmd
            }
        }
        $script:TopProc = $topProc

        Write-SubStep "Leyendo programas de inicio..."
        $runKeys = @(
            'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run',
            'HKLM:\Software\Microsoft\Windows\CurrentVersion\RunOnce',
            'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run',
            'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce'
        )
        $startupRows = @()
        foreach ($k in $runKeys) {
            if (Test-Path $k) {
                $item = Get-Item $k
                foreach ($v in $item.Property) {
                    $startupRows += [PSCustomObject]@{ Ubicacion = $k; Nombre = $v; Comando = [string]$item.GetValue($v) }
                }
            }
        }
        # Carpetas de inicio
        $startupFolders = @(
            (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'),
            (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\StartUp')
        )
        foreach ($sf in $startupFolders) {
            if (Test-Path -LiteralPath $sf) {
                Get-ChildItem -LiteralPath $sf -File -ErrorAction SilentlyContinue | ForEach-Object {
                    $startupRows += [PSCustomObject]@{ Ubicacion = $sf; Nombre = $_.Name; Comando = $_.FullName }
                }
            }
        }
        $script:StartupRows = $startupRows

        Write-SubStep "Revisando servicios automaticos no-Microsoft..."
        $autoSvcs = Get-CimInstance Win32_Service | Where-Object { $_.StartMode -eq 'Auto' }
        $nonMs = $autoSvcs | Where-Object {
            $_.PathName -and $_.PathName -notmatch 'Windows|Microsoft|System32|SysWOW64|Defender'
        } | Select-Object -First 60
        $svcRows = @()
        foreach ($s in $nonMs) {
            $svcRows += [PSCustomObject]@{
                Nombre  = $s.Name
                Display = $s.DisplayName
                Estado  = $s.State
                Inicio  = $s.StartMode
                Ruta    = $s.PathName
            }
        }
        $script:SvcRows = $svcRows
        return [pscustomobject]@{ Status='OK'; Warning=$false; Note="Procesos top: $($topProc.Count) | Inicio: $($startupRows.Count) | Svc no-MS: $($svcRows.Count)" }
    }
