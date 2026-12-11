    function Invoke-Module-Persistence {
        Write-SubStep "Revisando tareas programadas no-Microsoft habilitadas..."
        $taskRows = @()
        try {
            $tasks = Get-ScheduledTask | Where-Object { $_.State -ne 'Disabled' }
            foreach ($t in $tasks) {
                $author = ''
                try { $author = [string]$t.Author } catch { $author = '' }
                $isMs = $false
                if ($author -match 'Microsoft' -or $t.TaskPath -match '^\\Microsoft\\') { $isMs = $true }
                if ($isMs) { continue }
                $actions = @($t.Actions | ForEach-Object {
                    $exe = [string]$_.Execute
                    $args = [string]$_.Arguments
                    ("$exe $args").Trim()
                }) -join ' | '
                $taskRows += [PSCustomObject]@{
                    Tarea   = ($t.TaskPath + $t.TaskName)
                    Estado  = [string]$t.State
                    Autor   = $author
                    Accion  = (Short-Text $actions 180)
                }
                if ($taskRows.Count -ge 60) { break }
            }
        } catch { }
        $script:ScheduledRows = $taskRows

        Write-SubStep "Consultando carpetas compartidas y proxy..."
        $shareRows = @()
        try {
            Get-SmbShare | ForEach-Object {
                $shareRows += [PSCustomObject]@{
                    Nombre = $_.Name
                    Ruta   = $_.Path
                    Tipo   = [string]$_.ShareType
                    Descripcion = $_.Description
                }
            }
        } catch { }
        $script:ShareRows = $shareRows
        $nonAdminShares = @($shareRows | Where-Object { $_.Nombre -notin @('ADMIN$','C$','IPC$') })
        if ($nonAdminShares.Count -gt 0) {
            Add-Alert 'MEDIUM' 'Compartidos' "Se detectaron $($nonAdminShares.Count) carpetas compartidas no administrativas." 'Get-SmbShare'
        }

        $proxyRows = @()
        try {
            $winhttp = (netsh winhttp show proxy 2>&1 | Out-String).Trim()
            $proxyRows += [PSCustomObject]@{ Tipo='WinHTTP'; Configuracion=(Short-Text ($winhttp -replace "\s+"," ") 240) }
        } catch { }
        try {
            $inet = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -ErrorAction SilentlyContinue
            $proxyEnabled = $inet.ProxyEnable
            $proxyServer = $inet.ProxyServer
            $autoConfig = $inet.AutoConfigURL
            $proxyRows += [PSCustomObject]@{ Tipo='WinINET (usuario)'; Configuracion="ProxyEnable=$proxyEnabled; ProxyServer=$proxyServer; AutoConfigURL=$autoConfig" }
            if ($proxyEnabled -eq 1 -and $proxyServer) {
                Add-Alert 'MEDIUM' 'Red/Proxy' "Proxy WinINET habilitado para el usuario: $proxyServer" 'inetcpl.cpl'
            }
        } catch { }
        $script:ProxyRows = $proxyRows

        Write-SubStep "Revisando archivo hosts (entradas no comentadas)..."
        $hostsRows = @()
        try {
            $hostsPath = Join-Path $env:SystemRoot 'System32\drivers\etc\hosts'
            if (Test-Path -LiteralPath $hostsPath) {
                $lines = Get-Content -LiteralPath $hostsPath -ErrorAction SilentlyContinue
                foreach ($ln in $lines) {
                    $t = $ln.Trim()
                    if (-not $t) { continue }
                    if ($t.StartsWith('#')) { continue }
                    $hostsRows += [PSCustomObject]@{ Entrada = (Short-Text $t 220) }
                    if ($hostsRows.Count -ge 40) { break }
                }
            }
        } catch { }
        $script:HostsRows = $hostsRows
        if ($hostsRows.Count -gt 0) {
            Add-Alert 'LOW' 'Hosts' "El archivo hosts contiene $($hostsRows.Count) entrada(s) activas (revisar si son legitimas)." 'notepad C:\Windows\System32\drivers\etc\hosts'
        }

        return [pscustomobject]@{ Status='OK'; Warning=$false; Note="Tareas no-MS: $($taskRows.Count) | Shares: $($shareRows.Count) | Hosts: $($hostsRows.Count)" }
    }
