    function Test-LinkStability([string]$Target, [string]$Label, [int]$Count = 30, [int]$TimeoutMs = 1000, [int]$DelayMs = 350) {
        $pinger = $null
        try { $pinger = New-Object System.Net.NetworkInformation.Ping } catch { }
        $rtts = [System.Collections.Generic.List[double]]::new()
        $lost = 0
        $sent = 0
        for ($i = 0; $i -lt $Count; $i++) {
            $sent++
            $ok = $false
            try {
                if ($pinger) {
                    $reply = $pinger.Send($Target, $TimeoutMs)
                    if ($reply -and $reply.Status -eq 'Success') {
                        $rtts.Add([double]$reply.RoundtripTime)
                        $ok = $true
                    }
                } else {
                    # Fallback a ping.exe
                    $out = & ping.exe -n 1 -w $TimeoutMs $Target 2>$null
                    if ($LASTEXITCODE -eq 0) {
                        $m = [regex]::Match(($out -join ' '), '([=<])\s*(\d+)\s*ms')
                        if ($m.Success) { $rtts.Add([double]$m.Groups[2].Value); $ok = $true }
                    }
                }
            } catch { $ok = $false }
            if (-not $ok) { $lost++ }
            # Mostrar progreso ligero cada 10 paquetes para que se vea actividad (sin crear muchas lineas)
            if ($sent -eq 1 -or $sent -eq $Count -or ($sent % 10 -eq 0)) {
                Write-SubStep ("Ping {0}: {1}/{2} paquetes enviados..." -f $Label, $sent, $Count)
            }
            if ($DelayMs -gt 0) { Start-Sleep -Milliseconds $DelayMs }
        }
        if ($pinger) { try { $pinger.Dispose() } catch { } }

        $lossPct = if ($Count -gt 0) { [math]::Round(($lost / $Count) * 100, 1) } else { 100 }
        if ($rtts.Count -gt 0) {
            $min = ($rtts | Measure-Object -Minimum).Minimum
            $max = ($rtts | Measure-Object -Maximum).Maximum
            $avg = [math]::Round(($rtts | Measure-Object -Average).Average, 1)
            $jitterSum = 0.0
            for ($j = 1; $j -lt $rtts.Count; $j++) { $jitterSum += [math]::Abs($rtts[$j] - $rtts[$j - 1]) }
            $jitter = if ($rtts.Count -gt 1) { [math]::Round($jitterSum / ($rtts.Count - 1), 1) } else { 0 }
            $status = if ($lossPct -ge 5 -or $jitter -ge 30) { 'Inestable / Perdida' }
                      elseif ($lossPct -gt 0 -or $jitter -ge 15) { 'Fluctuacion menor' }
                      else { 'Estable' }
            return [PSCustomObject]@{
                Objetivo = "$Label ($Target)"
                Enviados = $Count
                PerdidaPct = "$lossPct%"
                MinMs = "$min ms"
                PromMs = "$avg ms"
                MaxMs = "$max ms"
                JitterMs = "$jitter ms"
                Estado = $status
            }
        } else {
            return [PSCustomObject]@{
                Objetivo = "$Label ($Target)"
                Enviados = $Count
                PerdidaPct = '100%'
                MinMs = 'N/A'
                PromMs = 'N/A'
                MaxMs = 'N/A'
                JitterMs = 'N/A'
                Estado = 'Inalcanzable / Timeout'
            }
        }
    }

    function Invoke-Module-Network {
        Write-SubStep "Leyendo adaptadores y configuracion IP..."
        $adapters = Get-NetAdapter | Sort-Object Status,Name
        $adapterRows = @()
        foreach ($a in $adapters) {
            $adapterRows += [PSCustomObject]@{
                Nombre   = $a.Name
                Interfaz = $a.InterfaceDescription
                Estado   = $a.Status
                LinkMbps = $a.LinkSpeed
                MAC      = $a.MacAddress
            }
            if ($a.Status -eq 'Up' -and $a.LinkSpeed -match '100 Mbps') {
                Add-Alert 'MEDIUM' 'Red' "La interfaz '$($a.Name)' esta negociada a 100 Mbps (posible limitacion de cable/puerto/negociacion)."
                Add-Rec 'OPTIMIZE' 'Red' "Enlace a 100 Mbps en '$($a.Name)'" 'Usa cable Cat5e/6 y verifica que router/switch/puerto soporten 1 Gbps.' 'N/A'
            }
        }
        $script:AdapterRows = $adapterRows

        $ipcfg = Get-NetIPConfiguration | Where-Object { $_.NetAdapter.Status -eq 'Up' }
        $ipRows = @()
        foreach ($i in $ipcfg) {
            $ipRows += [PSCustomObject]@{
                Alias      = $i.InterfaceAlias
                IPv4       = ($i.IPv4Address.IPAddress -join ', ')
                IPv6       = (($i.IPv6Address | Where-Object { $_.IPAddress -notlike 'fe80*' }).IPAddress -join ', ')
                Gateway    = ($i.IPv4DefaultGateway.NextHop -join ', ')
                DNS        = ($i.DnsServer.ServerAddresses -join ', ')
                DHCP       = (Get-NetIPInterface -InterfaceIndex $i.InterfaceIndex -AddressFamily IPv4 | Select-Object -First 1).Dhcp
            }
        }
        $script:IpRows = $ipRows

        Write-SubStep "Leyendo rutas por defecto y Wi-Fi..."
        $routes = Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
            Sort-Object RouteMetric,ifMetric | Select-Object -First 10
        $routeRows = @()
        foreach ($r in $routes) { $routeRows += [PSCustomObject]@{ IfIndex = $r.InterfaceIndex; Alias = $r.InterfaceAlias; Gateway = $r.NextHop; RouteMetric = $r.RouteMetric; IfMetric = $r.ifMetric } }
        $script:RouteRows = $routeRows

        $gw = $null
        $defaultRoute = $routes | Select-Object -First 1
        if ($defaultRoute) { $gw = $defaultRoute.NextHop }
        $script:DefaultGateway = $gw
        if (-not $gw) {
            Add-Alert 'HIGH' 'Red' 'No se detecto gateway por defecto (ruta 0.0.0.0/0).' 'ipconfig /renew'
            Add-Rec 'CRITICAL' 'Red' 'Sin gateway por defecto' 'Reconecta la red o renueva DHCP; revisa adaptador/router.' 'ipconfig /renew'
        }

        $wifiProfiles = @()
        $wifiRaw = (netsh wlan show interfaces 2>&1 | Out-String)
        if ($wifiRaw -and $wifiRaw -notmatch 'no.*wireless interface') {
            $ssid = ([regex]::Match($wifiRaw, '^\s*SSID\s*:\s*(.+)$', 'Multiline')).Groups[1].Value.Trim()
            $signal = ([regex]::Match($wifiRaw, '^\s*Signal\s*:\s*(.+)$', 'Multiline')).Groups[1].Value.Trim()
            $radio = ([regex]::Match($wifiRaw, '^\s*Radio type\s*:\s*(.+)$', 'Multiline')).Groups[1].Value.Trim()
            $rx = ([regex]::Match($wifiRaw, '^\s*Receive rate.*:\s*(.+)$', 'Multiline')).Groups[1].Value.Trim()
            $tx = ([regex]::Match($wifiRaw, '^\s*Transmit rate.*:\s*(.+)$', 'Multiline')).Groups[1].Value.Trim()
            $channel = ([regex]::Match($wifiRaw, '^\s*Channel\s*:\s*(.+)$', 'Multiline')).Groups[1].Value.Trim()
            $auth = ([regex]::Match($wifiRaw, '^\s*Authentication\s*:\s*(.+)$', 'Multiline')).Groups[1].Value.Trim()
            $wifiProfiles += [PSCustomObject]@{
                SSID = $ssid
                Senal = $signal
                Radio = $radio
                Canal = $channel
                RX = $rx
                TX = $tx
                Autenticacion = $auth
            }
            $signalNum = 0
            if ($signal -match '(\d+)') { $signalNum = [int]$Matches[1] }
            if ($signalNum -gt 0 -and $signalNum -lt 55) {
                Add-Alert 'MEDIUM' 'Wi-Fi' "Senal Wi-Fi debil ($signal). Puede causar inestabilidad/perdida de paquetes."
                Add-Rec 'OPTIMIZE' 'Red' "Senal Wi-Fi debil ($signal)" 'Acerca el equipo al AP, usa 5GHz o cable Ethernet para estabilidad.' 'N/A'
            }
        }
        $script:WifiProfiles = $wifiProfiles

        Write-SubStep "Ejecutando diagnostico de red (netsh, resumen)..."
        $netDiag = (netsh interface ipv4 show interfaces 2>&1 | Out-String)
        $script:NetDiag = $netDiag

        Write-SubStep "Comprobando perfil de red, DNS y proxy..."
        try {
            $profiles = Get-NetConnectionProfile -ErrorAction SilentlyContinue
            foreach ($p in @($profiles)) {
                $cat = [string]$p.NetworkCategory
                $detail = "Alias=$($p.InterfaceAlias) | Categoria=$cat | IPv4=$($p.IPv4Connectivity) | IPv6=$($p.IPv6Connectivity)"
                $script:IpRows += [PSCustomObject]@{ Alias = "Perfil: $($p.Name)"; IPv4 = $cat; IPv6 = $p.IPv6Connectivity; Gateway = ''; DNS = $detail; DHCP = '' }
                if ($cat -eq 'Public') {
                    Add-Rec 'INFO' 'Red' "Perfil de red Publico en '$($p.InterfaceAlias)'" 'Si es tu red de confianza, considera cambiar a Privado para facilitar compartir en LAN (solo en redes confiables).' 'Get-NetConnectionProfile | Set-NetConnectionProfile -NetworkCategory Private'
                }
            }
        } catch { }

        try {
            $winhttp = (netsh winhttp show proxy 2>&1 | Out-String)
            $proxyLine = ($winhttp -split "`n" | Where-Object { $_ -match 'Proxy Server|Direct access|Acceso directo' } | Select-Object -First 1)
            if ($proxyLine) { $script:NetDiag += "`nWinHTTP Proxy: $($proxyLine.Trim())" }
            if ($winhttp -match 'Proxy Server' -and $winhttp -notmatch 'Direct access') {
                Add-Alert 'MEDIUM' 'Red' "Proxy WinHTTP configurado: $($proxyLine.Trim())"
            }
        } catch { }

        try {
            $inet = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -ErrorAction SilentlyContinue
            if ($inet -and $inet.ProxyEnable -eq 1) {
                $script:NetDiag += "`nProxy usuario: $($inet.ProxyServer)"
                Add-Alert 'MEDIUM' 'Red' "Proxy de usuario habilitado: $($inet.ProxyServer)"
            }
        } catch { }

        # Test DNS rapido (no bloqueante largo)
        try {
            $dnsTest = Resolve-DnsName -Name 'www.microsoft.com' -Type A -ErrorAction Stop | Select-Object -First 1
            if ($dnsTest) { $script:NetDiag += "`nDNS test: OK (www.microsoft.com resolvio)" }
        } catch {
            Add-Alert 'HIGH' 'Red' "Fallo de resolucion DNS para www.microsoft.com: $($_.Exception.Message)" 'ipconfig /flushdns'
            Add-Rec 'CRITICAL' 'Red' 'DNS no resuelve' 'Revisa DNS del adaptador, prueba 1.1.1.1/8.8.8.8, o ejecuta ipconfig /flushdns.' 'ipconfig /flushdns'
        }

        # Prueba de estabilidad configurable
        $script:LinkRows = @()
        $script:KpiNetStatus = 'Omitido'
        $script:KpiNetColor = '#64748b'

        if ($script:Config.PingEnabled) {
            $targets = @($script:Config.PingTargets | Where-Object { $_ -and $_.Trim() -ne '' })
            if ($targets.Count -eq 0) {
                if ($gw) { $targets = @($gw, '1.1.1.1') } else { $targets = @('1.1.1.1') }
            }
            $count = [int]$script:Config.PingCount
            $timeout = [int]$script:Config.PingTimeoutMs
            $delay = [int]$script:Config.PingDelayMs
            $allResults = @()
            foreach ($t in $targets) {
                $label = if ($t -eq $gw) { 'Gateway local' } elseif ($t -eq '1.1.1.1') { 'Cloudflare' } elseif ($t -eq '8.8.8.8') { 'Google DNS' } else { 'Objetivo' }
                Write-SubStep "Iniciando prueba de estabilidad: $label ($t) - $count paquetes"
                $res = Test-LinkStability -Target $t -Label $label -Count $count -TimeoutMs $timeout -DelayMs $delay
                $allResults += $res
                if ($res.Estado -match 'Inestable|Inalcanzable|Perdida') {
                    Add-Alert 'HIGH' 'Red' "Inestabilidad hacia $($res.Objetivo): perdida $($res.PerdidaPct), jitter $($res.JitterMs)." 'ipconfig /flushdns'
                    Add-Rec 'CRITICAL' 'Red' "Perdida/inestabilidad detectada ($($res.Objetivo))" 'Revisa cable/Wi-Fi, drivers de red, router/ISP. Prueba otro DNS y descarta saturacion.' 'ipconfig /flushdns'
                } elseif ($res.Estado -match 'Fluctuacion') {
                    Add-Alert 'MEDIUM' 'Red' "Fluctuacion menor hacia $($res.Objetivo): jitter $($res.JitterMs), perdida $($res.PerdidaPct)."
                }
            }
            $script:LinkRows = $allResults
            $bad = @($allResults | Where-Object { $_.Estado -match 'Inestable|Inalcanzable|Perdida' })
            $warn = @($allResults | Where-Object { $_.Estado -match 'Fluctuacion' })
            if ($bad.Count -gt 0) { $script:KpiNetStatus = 'Inestable'; $script:KpiNetColor = '#ef4444' }
            elseif ($warn.Count -gt 0) { $script:KpiNetStatus = 'Fluctuacion'; $script:KpiNetColor = '#f59e0b' }
            else { $script:KpiNetStatus = 'Estable'; $script:KpiNetColor = '#22c55e' }
        } else {
            Write-SubStep "Prueba de ping desactivada por configuracion."
        }

        $note = "Adaptadores: $(@($adapterRows).Count) | Red: $($script:KpiNetStatus)"
        $status = if ($script:KpiNetStatus -eq 'Inestable') { 'WARN' } else { 'OK' }
        return [pscustomobject]@{ Status=$status; Warning=($script:KpiNetStatus -eq 'Inestable'); Note=$note }
    }
