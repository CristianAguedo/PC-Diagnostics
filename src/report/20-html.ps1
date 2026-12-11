    function Build-HtmlReport($Score, [string[]]$SkippedModules) {
        $highCount = @($script:Alerts | Where-Object { $_.Severity -eq 'HIGH' }).Count
        $medCount  = @($script:Alerts | Where-Object { $_.Severity -eq 'MEDIUM' }).Count
        $lowCount  = @($script:Alerts | Where-Object { $_.Severity -eq 'LOW' }).Count
        $alertColor = if ($highCount -gt 0) { '#ef4444' } elseif ($medCount -gt 0) { '#f59e0b' } else { '#22c55e' }
        $kpiTemp = if ($script:MaxTempC -gt 0) { "$($script:MaxTempC) C" } else { 'N/A' }
        $tempColor = if ($script:MaxTempC -ge 85) { '#ef4444' } elseif ($script:MaxTempC -ge 70) { '#f59e0b' } else { '#38bdf8' }
        $ramColor = if ($script:RamUsedPct -ge 90) { '#ef4444' } elseif ($script:RamUsedPct -ge 75) { '#f59e0b' } else { '#38bdf8' }
        $uptimeStr = $script:UptimeStr
        $generated = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
        $duration = [Math]::Round(((Get-Date)-$script:StartTime).TotalSeconds, 1)
        $gw = if ($script:DefaultGateway) { $script:DefaultGateway } else { 'N/A' }
        $skip = @{}
        foreach ($n in @($SkippedModules)) { if ($n) { $skip[[string]$n] = $true } }
        $skippedCount = @($SkippedModules).Count
        $skippedHtml = if ($skippedCount -gt 0) { "<span class='meta-warn'>Vista esencial (modulos omitidos: $skippedCount)</span>" } else { "<span class='meta-ok'>Todos los modulos ejecutados</span>" }
        $showSystem      = -not ($skip.ContainsKey('Sistema, BIOS y sensores termicos'))
        $showLicenses    = -not ($skip.ContainsKey('Licencias y activacion'))
        $showSecurity    = -not ($skip.ContainsKey('Seguridad y vulnerabilidades'))
        $showTelemetry   = -not ($skip.ContainsKey('Telemetria, privacidad y servicios'))
        $showHardware    = -not ($skip.ContainsKey('CPU, RAM, pagefile y GPU'))
        $showDrivers     = -not ($skip.ContainsKey('Drivers y errores de dispositivos'))
        $showStorage     = -not ($skip.ContainsKey('Discos, SMART, TRIM y limpieza'))
        $showNetwork     = -not ($skip.ContainsKey('Red, Wi-Fi y prueba de estabilidad'))
        $showPorts       = -not ($skip.ContainsKey('Puertos y conexiones activas'))
        $showProcesses   = -not ($skip.ContainsKey('Procesos, inicio y servicios'))
        $showAccounts    = -not ($skip.ContainsKey('Usuarios, admins, updates y PATH'))
        $showPower       = -not ($skip.ContainsKey('Energia, bateria, dumps y crashes'))
        $showEvents      = -not ($skip.ContainsKey('Eventos criticos y reinicio pendiente'))
        $showPersistence = -not ($skip.ContainsKey('Tareas programadas, shares y hosts'))
        $showPrograms    = -not ($skip.ContainsKey('Inventario de programas'))
        $showDeep        = -not ($skip.ContainsKey('Diagnostico profundo (SFC/DISM) [LENTO]'))
        $profile = Esc $script:Config.ProfileName
        $hostName = Esc $script:HostName
        $user = Esc $script:UserName
        $ver = Esc $script:Version
        $scoreVal = $Score.Score
        $scoreLabel = Esc $Score.Label
        $scoreColor = $Score.Color

        # Pre-render sections
        $recHtml = Render-Table $script:Recommendations @('Priority','Area','Issue','Action','FixCommand') 'Sin recomendaciones. El sistema se ve bien.' @(
            @{ Label = 'Copiar Fix'; Template = '{FixCommand}' }
        )
        $alertsHtml = Render-Table $script:Alerts @('Severity','Category','Details','FixCommand') 'No se detectaron alertas. Buen estado general.' @(
            @{ Label = 'Copiar Fix'; Template = '{FixCommand}' }
        )

        $sysHtml = Render-Table $script:SysRows @('Item','Valor') 'Sin datos.'
        $tempsHtml = Render-Table $script:Temps @('Sensor','TempC','CriticoC') 'No se expusieron sensores termicos ACPI en este equipo.'

        $licHtml = Render-Table $script:LicenseRows @('Producto','Estado','Canal','Clave') 'No se encontraron datos de licencia.'

        $secHtml = Render-Table $script:SecRows @('Control','Estado','Detalle') 'Sin datos de seguridad.'
        $rootsHtml = Render-Table $script:CustomRoots @('Subject','Issuer','NotAfter','Thumbprint') 'No se encontraron certificados raiz no estandar.'
        $fwRulesHtml = Render-Table $script:FwAllowRules @('Regla','Perfil','Protocolo','Puerto','Programa') 'Sin reglas de entrada personalizadas detectadas.'

        $telHtml = Render-Table $script:TelemetryRows @('Servicio','Nombre','Estado','Detalle') 'Sin servicios de telemetria encontrados.'
        $coreSvcHtml = Render-Table $script:CoreSvcRows @('Servicio','Nombre','Estado','Inicio') 'Sin datos.'
        $privHtml = Render-Table $script:PrivacyRows @('Item','Estado','Detalle') 'Sin datos.'

        $cpuHtml = Render-Table $script:CpuRows @('Modelo','NucleosHilos','Velocidad','Cache_L2_L3','Socket_Carga') 'Sin datos de CPU.'
        $ramNote = "Total: $($script:RamTotalGB) GB | Usado: $($script:RamUsedGB) GB | Libre: $($script:RamFreeGB) GB | Uso: $($script:RamUsedPct)%"
        $ramHtml = "<p class='muted'>$(Esc $ramNote)</p>" + (Render-Table $script:RamRows @('Ranura','Banco','Capacidad','Tipo','Velocidad','PartNumber') 'No se detectaron modulos de RAM (posible LPDDR soldada).')
        $pfHtml = Render-Table $script:PagefileRows @('Archivo','Asignado_MB','UsoActual_MB','Pico_MB') 'Sin datos de pagefile.'
        $gpuHtml = Render-Table $script:GpuRows @('GPU','VRAM','Resolucion','Driver','Estado') 'Sin datos de GPU.'

        $drvActions = @(
            @{ Label = 'Buscar driver'; Template = '{Link}' }
        )
        $pnpHtml = Render-Table $script:PnpErr @('Dispositivo','Estado','Issue','Fix','HardwareID','Link') 'No se detectaron dispositivos con errores.' $drvActions

        $diskHtml = Render-Table $script:DiskRows @('Disco','Tipo','Bus','Tamano','Salud','Temp','ErroresLec','LecNoCorr','ErroresEsc','Desgaste','HorasEnc','Motivo') 'Sin datos de discos.'
        $volHtml = Render-Table $script:VolRows @('Letra','Etiqueta','FileSystem','Tamano_GB','Libre_GB','Usado_Pct','Salud','TRIM') 'Sin volumenes.'
        $diskEventsHtml = Render-Table $script:DiskEventRows @('Fecha','Nivel','Origen','Id','Mensaje') 'Sin eventos de disco/controlador relevantes en el periodo.'
        $junkHtml = "<p class='muted'>Total estimado: $($script:TotalJunkMB) MB (solo calculo, no se borro nada).</p>" + (Render-Table $script:JunkRows @('Categoria','Ruta','Tamano_MB','Accion') 'Sin datos.')

        $adaptersHtml = Render-Table $script:AdapterRows @('Nombre','Interfaz','Estado','LinkMbps','MAC') 'Sin adaptadores.'
        $ipHtml = Render-Table $script:IpRows @('Alias','IPv4','IPv6','Gateway','DNS','DHCP') 'Sin configuracion IP activa.'
        $routeHtml = Render-Table $script:RouteRows @('IfIndex','Alias','Gateway','RouteMetric','IfMetric') 'Sin rutas por defecto.'
        $wifiHtml = Render-Table $script:WifiProfiles @('SSID','Senal','Radio','Canal','RX','TX','Autenticacion') 'No conectado a Wi-Fi (o sin interfaz WLAN).'
        $pingHtml = Render-Table $script:LinkRows @('Objetivo','Enviados','PerdidaPct','MinMs','PromMs','MaxMs','JitterMs','Estado') 'Prueba de ping omitida por configuracion.'
        $netDiagEsc = Esc $script:NetDiag

        $listenHtml = Render-Table $script:ListenRows @('Proto','Local','PID','Proceso') 'Sin puertos en escucha.'
        $estHtml = Render-Table $script:EstRows @('Proto','Local','Remoto','PID','Proceso') 'Sin conexiones establecidas.'

        $topProcHtml = Render-Table $script:TopProc @('Nombre','PID','CPU_Pct','RAM_MB','CommandLine') 'Sin datos de procesos.'
        $startupHtml = Render-Table $script:StartupRows @('Ubicacion','Nombre','Comando') 'Sin entradas de inicio.'
        $svcHtml = Render-Table $script:SvcRows @('Nombre','Display','Estado','Inicio','Ruta') 'Sin servicios no-Microsoft auto.'

        $usersHtml = Render-Table $script:LocalUsers @('Name','Enabled','LastLogon','PasswordRequired') 'Sin usuarios.'
        $adminsHtml = Render-Table $script:LocalAdmins @('Nombre','Tipo','Origen') 'Sin administradores.'
        $updatesHtml = Render-Table $script:UpdateRows @('KB','Instalado','Por','Tipo') 'Sin hotfixes detectados.'
        $pathUserEsc = Esc $script:PathUser
        $pathSysEsc = Esc $script:PathSystem

        $powerHtml = Render-Table $script:PowerRows @('Item','Valor') 'Sin datos.'
        $batHtml = Render-Table $script:BatSummaryRows @('Item','Valor') 'Sin datos de bateria.'
        $memDiagHtml = Render-Table $script:MemDiagRows @('Item','Valor','Detalle') 'Sin datos.'
        $dumpsHtml = Render-Table $script:DumpRows @('Archivo','Fecha','Tamano_KB','Ruta') 'No se encontraron minidumps.'
        $werHtml = Render-Table $script:CrashRows @('Tipo','AppFault','Carpeta','Fecha') 'No se encontraron reportes WER recientes.'

        $progHtml = Render-Table $script:ProgRows @('Nombre','Version','Editor','Tamano_MB','Instalado') 'Sin datos de programas (o modulo omitido).'

        $pendingHtml = Render-Table $script:PendingRebootRows @('Indicador','Estado','Detalle') 'Modulo no ejecutado o sin datos.'
        $eventsHtml = Render-Table $script:EventErrorRows @('Fecha','Nivel','Origen','Id','Mensaje') 'Sin eventos criticos/error en el periodo seleccionado.'

        $tasksHtml = Render-Table $script:ScheduledRows @('Tarea','Estado','Autor','Accion') 'Sin tareas programadas no-Microsoft habilitadas (o modulo omitido).'
        $sharesHtml = Render-Table $script:ShareRows @('Nombre','Ruta','Tipo','Descripcion') 'Sin carpetas compartidas.'
        $proxyHtml = Render-Table $script:ProxyRows @('Tipo','Configuracion') 'Sin datos de proxy.'
        $hostsHtml = Render-Table $script:HostsRows @('Entrada') 'Sin entradas activas en hosts.'

        # Config summary for report
        $cfgTargets = Esc (($script:Config.PingTargets -join ', '))
        $cfgPing = if ($script:Config.PingEnabled) { "Activo ($($script:Config.PingCount) paquetes, timeout $($script:Config.PingTimeoutMs)ms, intervalo $($script:Config.PingDelayMs)ms)" } else { 'Desactivado' }
        $modulesExec = @($script:StepResults | ForEach-Object { "$($_.Nombre): $($_.Estado)" })
        $modulesExecHtml = Render-Table $script:StepResults @('Nombre','Estado','Nota') 'Sin ejecucion.'

        # SVG icons (inline, no external deps)
        $ico = @{
          shield = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M12 3l7 3v5c0 5-3 7.5-7 9-4-1.5-7-4-7-9V6l7-3z"/><path d="M9 12l2 2 4-5"/></svg>'
          cpu    = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><rect x="7" y="7" width="10" height="10" rx="2"/><path d="M9 1v3M15 1v3M9 20v3M15 20v3M1 9h3M1 15h3M20 9h3M20 15h3"/></svg>'
          disk   = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><ellipse cx="12" cy="5" rx="7" ry="2.5"/><path d="M5 5v7c0 1.4 3.1 2.5 7 2.5s7-1.1 7-2.5V5"/><path d="M5 12v7c0 1.4 3.1 2.5 7 2.5s7-1.1 7-2.5v-7"/></svg>'
          net    = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M2 8h20M2 16h20"/><rect x="3" y="4" width="18" height="16" rx="2"/><path d="M7 12h.01M11 12h.01"/></svg>'
          alert  = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M12 3l9 16H3l9-16z"/><path d="M12 9v4M12 16h.01"/></svg>'
          info   = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="12" cy="12" r="9"/><path d="M12 8h.01M11 11h1v4h1"/></svg>'
          check  = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="12" cy="12" r="9"/><path d="M8 12l3 3 5-6"/></svg>'
          bolt   = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M13 2L4 14h7l-1 8 10-12h-7z"/></svg>'
          user   = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M20 21a8 8 0 0 0-16 0"/><circle cx="12" cy="8" r="4"/></svg>'
          proc   = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><rect x="3" y="4" width="18" height="6" rx="2"/><rect x="3" y="14" width="18" height="6" rx="2"/><path d="M7 7h.01M7 17h.01"/></svg>'
          tool   = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M14 7l3 3-7 7H7v-3l7-7z"/><path d="M3 21h18"/></svg>'
          clock  = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 3"/></svg>'
          key    = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="8" cy="15" r="4"/><path d="M11.5 12.5L20 4v3h-2v2h-2l-2.5 2.5"/></svg>'
          temp   = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M14 14.76V5a2 2 0 1 0-4 0v9.76a4 4 0 1 0 4 0z"/></svg>'
          search = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="11" cy="11" r="7"/><path d="M20 20l-3.5-3.5"/></svg>'
          sun    = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="12" cy="12" r="4"/><path d="M12 2v2.5M12 19.5V22M4.2 4.2l1.8 1.8M18 18l1.8 1.8M2 12h2.5M19.5 12H22M4.2 19.8 6 18M18 6l1.8-1.8"/></svg>'
          moon   = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z"/></svg>'
          doc    = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M14 2H7a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V7z"/><path d="M14 2v5h5M9 13h6M9 17h6"/></svg>'
          plug   = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M9 3v4M15 3v4M7 7h10v5a5 5 0 0 1-10 0V7zM12 17v4"/></svg>'
          bug    = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M8 7V6a4 4 0 1 1 8 0v1M7 9h10v7a5 5 0 0 1-10 0V9zM4 13h3M17 13h3M5 7l2 2M19 7l-2 2M5 20l2-2M19 20l-2-2"/></svg>'
        }
        $navLinks = @()
        $navLinks += "      <a href='#sec-resumen'>$($ico.info) Resumen</a>"
        $navLinks += "      <a href='#sec-alertas'>$($ico.alert) Alertas ($($script:Alerts.Count))</a>"
        $navLinks += "      <a href='#sec-recs'>$($ico.check) Recomendaciones ($($script:Recommendations.Count))</a>"
        if ($showSystem)      { $navLinks += "      <a href='#sec-sistema'>$($ico.cpu) Sistema / BIOS</a>" }
        if ($showLicenses)    { $navLinks += "      <a href='#sec-licencias'>$($ico.key) Licencias</a>" }
        if ($showSecurity)    { $navLinks += "      <a href='#sec-seguridad'>$($ico.shield) Seguridad</a>" }
        if ($showTelemetry)   { $navLinks += "      <a href='#sec-privacidad'>$($ico.user) Privacidad / Servicios</a>" }
        if ($showHardware)    { $navLinks += "      <a href='#sec-hardware'>$($ico.cpu) Hardware</a>" }
        if ($showDrivers)     { $navLinks += "      <a href='#sec-drivers'>$($ico.tool) Drivers / PnP</a>" }
        if ($showStorage)     { $navLinks += "      <a href='#sec-storage'>$($ico.disk) Discos / Almacenamiento</a>" }
        if ($showNetwork)     { $navLinks += "      <a href='#sec-red'>$($ico.net) Red / Ping</a>" }
        if ($showPorts)       { $navLinks += "      <a href='#sec-puertos'>$($ico.plug) Puertos / Conexiones</a>" }
        if ($showProcesses)   { $navLinks += "      <a href='#sec-procesos'>$($ico.proc) Procesos / Inicio</a>" }
        if ($showAccounts)    { $navLinks += "      <a href='#sec-cuentas'>$($ico.user) Cuentas / Updates</a>" }
        if ($showPower)       { $navLinks += "      <a href='#sec-energia'>$($ico.bolt) Energia / Bateria / Dumps</a>" }
        if ($showEvents)      { $navLinks += "      <a href='#sec-eventos'>$($ico.clock) Eventos / Reinicio</a>" }
        if ($showPersistence) { $navLinks += "      <a href='#sec-persistencia'>$($ico.bug) Tareas / Shares / Hosts</a>" }
        if ($showPrograms)    { $navLinks += "      <a href='#sec-programas'>$($ico.doc) Programas</a>" }
        if ($showDeep)        { $navLinks += "      <a href='#sec-deep'>$($ico.tool) Diagnostico profundo</a>" }
        $navLinks += "      <a href='#sec-config'>$($ico.tool) Config / Ejecucion</a>"
        $navHtml = $navLinks -join "`n"

        $kpiTempCard = if ($showSystem) { "<div class='kpi' style='--k:$tempColor' onclick=`"jumpTo('sec-sistema')`"><div class='kpi-head'><div class='kpi-label'>Temperatura max</div><div class='kpi-icon'>$($ico.temp)</div></div><div class='kpi-value'>$kpiTemp</div><div class='kpi-sub'>Sensores ACPI/termicos</div></div>" } else { "" }
        $kpiRamCard  = if ($showHardware) { "<div class='kpi' style='--k:$ramColor' onclick=`"jumpTo('sec-hardware')`"><div class='kpi-head'><div class='kpi-label'>Uso de RAM</div><div class='kpi-icon'>$($ico.cpu)</div></div><div class='kpi-value'>$($script:RamUsedPct)%</div><div class='kpi-sub'>$($script:RamUsedGB) / $($script:RamTotalGB) GB</div></div>" } else { "" }
        $kpiNetCard  = if ($showNetwork) { "<div class='kpi' style='--k:$($script:KpiNetColor)' onclick=`"jumpTo('sec-red')`"><div class='kpi-head'><div class='kpi-label'>Red / Ping</div><div class='kpi-icon'>$($ico.net)</div></div><div class='kpi-value'>$($script:KpiNetStatus)</div><div class='kpi-sub'>Gateway: $(Esc $gw)</div></div>" } else { "" }
        $kpiBatCard  = if ($showPower) { "<div class='kpi' style='--k:$($script:KpiBatColor)' onclick=`"jumpTo('sec-energia')`"><div class='kpi-head'><div class='kpi-label'>Bateria</div><div class='kpi-icon'>$($ico.bolt)</div></div><div class='kpi-value'>$($script:KpiBattery)</div><div class='kpi-sub'>Salud estimada</div></div>" } else { "" }

        $html = @"
<!DOCTYPE html>
<html lang="es" data-theme="dark">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>PC Diagnostics - $hostName</title>
<style>
  :root {
    --bg: #0b1220; --bg2:#0f172a; --surface:#131c2e; --surface2:#18233a; --surface3:#1d2a44;
    --border:#26344f; --border2:#344766;
    --text:#e5edf8; --muted:#93a4bf; --muted2:#7f91ac;
    --accent:#4cc9f0; --accent2:#2563eb; --accent-soft:rgba(76,201,240,.12);
    --good:#22c55e; --warn:#f59e0b; --bad:#ef4444;
    --shadow: 0 10px 30px rgba(0,0,0,.35);
    --radius: 12px;
  }
  [data-theme="light"] {
    --bg:#f4f7fb; --bg2:#eef3f9; --surface:#ffffff; --surface2:#f8fafc; --surface3:#f1f5f9;
    --border:#d8e2ef; --border2:#bfd0e5;
    --text:#172033; --muted:#5a6b82; --muted2:#6b7c93;
    --accent:#0ea5e9; --accent2:#2563eb; --accent-soft:rgba(14,165,233,.10);
    --shadow: 0 8px 24px rgba(15,23,42,.08);
  }
  * { box-sizing: border-box; }
  html { scroll-behavior: smooth; }
  body { margin:0; font-family: "Segoe UI", system-ui, -apple-system, sans-serif; background:var(--bg); color:var(--text); line-height:1.45; }
  /* Scrollbars (dark/light) */
  :root { color-scheme: dark; --scroll-track: #0d1628; --scroll-thumb: #3a4f70; --scroll-thumb-hover: #5b78a3; }
  [data-theme="light"] { color-scheme: light; --scroll-track: #e9eef5; --scroll-thumb: #b7c7da; --scroll-thumb-hover: #8fa7c4; }
  * { scrollbar-width: thin; scrollbar-color: var(--scroll-thumb) var(--scroll-track); }
  *::-webkit-scrollbar { width: 10px; height: 10px; }
  *::-webkit-scrollbar-track { background: var(--scroll-track); }
  *::-webkit-scrollbar-thumb { background: var(--scroll-thumb); border-radius: 999px; border: 2px solid var(--scroll-track); }
  *::-webkit-scrollbar-thumb:hover { background: var(--scroll-thumb-hover); }
  *::-webkit-scrollbar-corner { background: var(--scroll-track); }
  a { color: var(--accent); }
  .app { display:grid; grid-template-columns: 260px minmax(0,1fr); min-height:100vh; }
  .sidebar { position:sticky; top:0; align-self:start; height:100vh; overflow:auto; background:linear-gradient(180deg,var(--surface),var(--bg2)); border-right:1px solid var(--border); padding:18px 14px; }
  .brand { padding:10px 10px 14px; border-bottom:1px solid var(--border); margin-bottom:12px; }
  .brand-title { font-size:15px; font-weight:700; color:var(--text); display:flex; align-items:center; gap:8px; }
  .brand-sub { font-size:12px; color:var(--muted); margin-top:4px; }
  .nav a { display:flex; align-items:center; gap:9px; padding:8px 10px; margin:2px 0; color:var(--muted); text-decoration:none; border-radius:8px; font-size:12.5px; }
  .nav a:hover { background:var(--accent-soft); color:var(--text); }
  .nav a.active { background:var(--accent-soft); color:var(--accent); font-weight:600; }
  .ico { width:15px; height:15px; flex:0 0 15px; vertical-align:-2px; }
  .ico-lg { width:18px; height:18px; flex:0 0 18px; }
  .btn .ico, .btn-primary .ico, .btn-ghost .ico { margin-right:6px; }
  .kpi-icon { width:28px; height:28px; border-radius:8px; display:grid; place-items:center; background:var(--accent-soft); color:var(--accent); margin-bottom:8px; }
  .kpi-head { display:flex; justify-content:space-between; align-items:flex-start; gap:8px; }
  .section-title-left { display:flex; align-items:center; gap:10px; min-width:0; }
  .sec-icon { width:28px; height:28px; border-radius:8px; display:grid; place-items:center; background:var(--accent-soft); color:var(--accent); }
  .pill-dot { width:8px; height:8px; border-radius:50%; display:inline-block; margin-right:6px; vertical-align:middle; }
  .to-top { position:fixed; right:18px; bottom:18px; width:42px; height:42px; border-radius:10px; border:1px solid var(--border); background:var(--surface2); color:var(--text); cursor:pointer; box-shadow:var(--shadow); display:none; z-index:40; }
  .to-top:hover { border-color:var(--accent); color:var(--accent); }
  /* AI modal */
  .ai-fab { position:fixed; right:18px; bottom:70px; border-radius:12px; border:1px solid var(--border); background:linear-gradient(180deg,var(--surface2),var(--surface)); color:var(--text); cursor:pointer; box-shadow:var(--shadow); padding:10px 14px; z-index:40; font-weight:700; display:flex; align-items:center; gap:8px; }
  .ai-fab:hover { border-color:var(--accent); color:var(--accent); }
  .ai-backdrop { position:fixed; inset:0; background:rgba(2,6,23,.55); backdrop-filter: blur(4px); z-index:60; display:none; }
  .ai-backdrop.open { display:block; }
  .ai-panel { position:fixed; left:50%; top:50%; transform:translate(-50%,-50%); width:min(1320px, calc(100vw - 24px)); max-height:calc(100vh - 24px); overflow:hidden; background:var(--surface); border:1px solid var(--border); border-radius:16px; box-shadow:0 30px 80px rgba(0,0,0,.5); z-index:70; display:none; }
  .ai-panel.open { display:flex; flex-direction:column; }
  .ai-head { display:flex; justify-content:space-between; align-items:center; gap:10px; padding:14px 18px; border-bottom:1px solid var(--border); background:linear-gradient(180deg,var(--surface2),var(--surface)); flex:0 0 auto; }
  .ai-title { font-weight:800; font-size:16px; display:flex; align-items:center; gap:8px; }
  .ai-body { padding:18px; display:grid; gap:14px; overflow:auto; flex:1 1 auto; }
  .ai-grid { display:grid; grid-template-columns: 360px minmax(0,1fr); gap:18px; align-items:stretch; }
  .ai-col { display:grid; gap:12px; align-content:start; }
  .ai-col.ai-col-response { align-content:stretch; }
  .ai-panel.expanded { width:calc(100vw - 16px); max-height:calc(100vh - 16px); }
  .ai-panel.expanded .ai-col-setup { display:none; }
  .ai-panel.expanded .ai-grid { grid-template-columns: 1fr; }
  .ai-panel.expanded .ai-response { height:calc(100vh - 210px); max-height:calc(100vh - 200px); }
  .ai-row { display: flex; gap:6px; flex-direction: column; }
  .ai-row.grow { height:100%; }
  .ai-row label { font-size:12px; color:var(--muted); font-weight:700; letter-spacing:.2px; }
  .ai-row input, .ai-row select, .ai-row textarea { width:100%; background:var(--bg2); color:var(--text); border:1px solid var(--border); border-radius:10px; padding:10px 12px; font-size:13px; font-family:inherit; }
  .ai-row input:focus, .ai-row select:focus, .ai-row textarea:focus { outline:none; border-color:var(--accent); }
  .ai-row textarea { min-height:110px; resize:vertical; line-height:1.5; }
  .ai-actions { display:flex; flex-wrap:wrap; gap:8px; }
  .ai-status { font-size:12px; color:var(--muted); padding:10px 12px; background:var(--bg2); border:1px solid var(--border); border-radius:10px; white-space:pre-wrap; }
  .ai-response { background:var(--bg2); border:1px solid var(--border); border-radius:12px; padding:20px 22px; overflow:auto; font-size:14.5px; line-height:1.75; min-height: 70vh;}
  .ai-response h1,.ai-response h2,.ai-response h3,.ai-response h4 { margin:18px 0 8px; color:var(--text); line-height:1.3; }
  .ai-response h1 { font-size:22px; } .ai-response h2 { font-size:19px; } .ai-response h3 { font-size:16.5px; } .ai-response h4 { font-size:15px; }
  .ai-response h1:first-child,.ai-response h2:first-child,.ai-response h3:first-child { margin-top:0; }
  .ai-response p { margin:10px 0; }
  .ai-response ul,.ai-response ol { margin:10px 0 10px 22px; padding:0; }
  .ai-response li { margin:6px 0; }
  .ai-response li > ul,.ai-response li > ol { margin:6px 0 6px 18px; }
  .ai-response code { background:rgba(127,127,127,.18); padding:2px 6px; border-radius:5px; font-family:Consolas,monospace; font-size:13px; }
  .ai-response pre { background:#0b1220; color:#e5edf8; padding:14px 16px; border-radius:10px; overflow:auto; margin:12px 0; line-height:1.55; }
  [data-theme="light"] .ai-response pre { background:#1e293b; }
  .ai-response pre code { background:transparent; padding:0; color:inherit; font-size:12.5px; }
  .ai-response blockquote { border-left:4px solid var(--accent); margin:12px 0; padding:8px 14px; color:var(--muted); background:var(--accent-soft); border-radius:0 8px 8px 0; }
  .ai-response hr { border:0; border-top:1px solid var(--border); margin:16px 0; }
  .ai-response a { color:var(--accent); }
  .ai-response .md-table { overflow:auto; margin:12px 0; border:1px solid var(--border); border-radius:8px; }
  .ai-response table { border-collapse:collapse; width:100%; font-size:13px; }
  .ai-response th, .ai-response td { border:1px solid var(--border); padding:8px 10px; text-align:left; vertical-align:top; }
  .ai-response th { background:var(--surface2); font-weight:700; white-space:nowrap; }
  .ai-note { font-size:12px; color:var(--muted); line-height:1.5; }
  .ai-inline { display:flex; gap:8px; align-items:center; }
  .ai-inline input[type="checkbox"] { width:auto; }
  .small { font-size:11px; color:var(--muted); }
  @media (max-width: 1000px) {
    .ai-panel { width:calc(100vw - 16px); max-height:calc(100vh - 16px); }
    .ai-grid { grid-template-columns: 1fr; }
    .ai-body { padding:12px; }
    .ai-response { height:auto; max-height:46vh; }
  }
  .main { padding:22px 24px 40px; min-width:0; }
  .topbar { display:flex; justify-content:space-between; gap:16px; align-items:flex-start; margin-bottom:18px; flex-wrap:wrap; }
  h1 { margin:0; font-size:26px; letter-spacing:-.3px; }
  .meta { color:var(--muted); font-size:13px; margin-top:6px; }
  .meta-row { display:flex; flex-wrap:wrap; gap:8px 14px; margin-top:8px; }
  .meta-pill { background:var(--surface2); border:1px solid var(--border); padding:4px 10px; border-radius:999px; font-size:12px; color:var(--muted); }
  .meta-ok { color:#86efac; }
  .meta-warn { color:#fcd34d; }
  .top-actions { display:flex; gap:8px; flex-wrap:wrap; align-items:center; }
  .btn, .btn-primary, .btn-ghost { border:1px solid var(--border); background:var(--surface2); color:var(--text); padding:8px 12px; border-radius:8px; cursor:pointer; font-size:12px; font-weight:600; }
  .btn:hover, .btn-ghost:hover { border-color:var(--border2); background:var(--surface3); }
  .btn-primary { background:var(--accent2); border-color:var(--accent2); color:#fff; }
  .btn-primary:hover { filter:brightness(1.05); }
  .btn-ghost { background:transparent; }
  .kpis { display:grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap:12px; margin:18px 0; }
  .kpi { background:var(--surface); border:1px solid var(--border); border-radius:var(--radius); padding:14px 16px; box-shadow:var(--shadow); cursor:pointer; position:relative; overflow:hidden; }
  .kpi::before { content:''; position:absolute; left:0; top:0; bottom:0; width:4px; background:var(--k); }
  .kpi-label { font-size:11px; color:var(--muted); text-transform:uppercase; letter-spacing:.6px; font-weight:700; }
  .kpi-value { font-size:24px; font-weight:800; margin-top:6px; color:var(--text); }
  .kpi-sub { font-size:12px; color:var(--muted); margin-top:4px; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }
  .score-wrap { display:flex; align-items:center; gap:14px; }
  .score-ring { width:58px; height:58px; border-radius:50%; display:grid; place-items:center; font-weight:800; font-size:15px; color:var(--text); background:
      conic-gradient(var(--score-color) calc(var(--score) * 1%), rgba(127,145,172,.25) 0); }
  .score-ring span { width:46px; height:46px; border-radius:50%; background:var(--surface); display:grid; place-items:center; border:1px solid var(--border); }
  .toolbar { position:sticky; top:10px; z-index:30; display:flex; gap:8px; flex-wrap:wrap; align-items:center; padding:12px; background:rgba(19,28,46,.88); backdrop-filter: blur(8px); border:1px solid var(--border); border-radius:12px; box-shadow:var(--shadow); margin-bottom:16px; }
  [data-theme="light"] .toolbar { background:rgba(255,255,255,.9); }
  .toolbar input { flex:1; min-width:220px; background:var(--bg2); color:var(--text); border:1px solid var(--border); padding:9px 12px; border-radius:8px; font-size:13px; }
  .toolbar input:focus { outline:none; border-color:var(--accent); }
  .section { margin:16px 0; border:1px solid var(--border); border-radius:var(--radius); background:var(--surface); box-shadow:var(--shadow); overflow:hidden; }
  .sec-hdr { display:flex; justify-content:space-between; align-items:center; gap:10px; padding:12px 14px; cursor:pointer; background:linear-gradient(180deg,var(--surface2),var(--surface)); border-bottom:1px solid transparent; }
  .sec-hdr:hover { background:var(--surface3); }
  .sec-hdr.collapsed { border-bottom-color:transparent; }
  .sec-title-wrap { display:flex; gap:10px; align-items:center; min-width:0; }
  .sec-title-wrap h2 { margin:0; font-size:15px; font-weight:700; }
  .chev { color:var(--accent); font-size:13px; width:16px; display:inline-block; transition:transform .15s; }
  .sec-hdr.collapsed .chev { transform: rotate(-90deg); }
  .sec-count { font-size:11px; color:var(--muted); background:var(--bg2); border:1px solid var(--border); padding:2px 8px; border-radius:999px; }
  .sec-actions { display:flex; gap:6px; flex-wrap:wrap; }
  .copy-btn, .mini-copy, .cmd-btn { background:var(--bg2); color:var(--muted); border:1px solid var(--border); padding:5px 9px; border-radius:6px; cursor:pointer; font-size:11px; }
  .copy-btn:hover, .mini-copy:hover, .cmd-btn:hover { color:var(--text); border-color:var(--accent); }
  .sec-body { padding:14px; border-top:1px solid var(--border); }
  .sec-body.hidden { display:none; }
  .muted { color:var(--muted); font-size:12.5px; margin:0 0 10px; }
  .note { padding:10px 12px; background:var(--accent-soft); border-left:4px solid var(--accent); border-radius:8px; color:var(--text); font-size:13px; margin:8px 0 12px; }
  .table-wrap { overflow:auto; border:1px solid var(--border); border-radius:10px; }
  table { width:100%; border-collapse:collapse; font-size:12.5px; min-width:520px; }
  th, td { padding:9px 10px; border-bottom:1px solid var(--border); text-align:left; vertical-align:top; }
  th { position:sticky; top:0; background:var(--surface3); color:var(--text); font-size:12px; z-index:1; }
  tr:hover td { background:var(--accent-soft); }
  .badge { display:inline-block; padding:2px 8px; border-radius:999px; font-size:10.5px; font-weight:800; border:1px solid transparent; white-space:nowrap; }
  .b-high { color:#fecaca; background:rgba(239,68,68,.16); border-color:rgba(239,68,68,.35); }
  .b-med  { color:#fde68a; background:rgba(245,158,11,.16); border-color:rgba(245,158,11,.35); }
  .b-ok   { color:#bbf7d0; background:rgba(34,197,94,.14); border-color:rgba(34,197,94,.35); }
  [data-theme="light"] .b-high { color:#b91c1c; }
  [data-theme="light"] .b-med  { color:#b45309; }
  [data-theme="light"] .b-ok   { color:#15803d; }
  .ok { color:var(--muted); font-style:italic; margin:6px 0; }
  .cmd-trunc { display:inline-block; max-width:520px; overflow:hidden; text-overflow:ellipsis; white-space:nowrap; vertical-align:bottom; }
  .secret-val { font-family: Consolas, monospace; }
  details { border:1px solid var(--border); border-radius:8px; padding:8px 10px; background:var(--surface2); }
  summary { cursor:pointer; color:var(--muted); font-size:12px; }
  pre { margin:8px 0 0; white-space:pre-wrap; word-break:break-word; font-size:12px; color:var(--text); }
  .footer { margin-top:24px; color:var(--muted); font-size:12px; padding:10px 4px; }
  .hidden-el { display:none !important; }
  @media (max-width: 980px) {
    .app { grid-template-columns: 1fr; }
    .sidebar { position:static; height:auto; border-right:none; border-bottom:1px solid var(--border); }
    .nav { display:flex; flex-wrap:wrap; gap:4px; }
    .nav a { margin:0; }
  }
  @media print {
    body { background:#fff; color:#000; }
    .sidebar, .toolbar, .top-actions, .sec-actions, .no-export { display:none !important; }
    .app { grid-template-columns:1fr; }
    .main { padding:0; }
    .section, .kpi { box-shadow:none; }
    .sec-body.hidden { display:block !important; }
    th { position:static; }
  }
</style>
</head>
<body>
<div class="app">
  <aside class="sidebar">
    <div class="brand">
      <div class="brand-title">$($ico.shield) PC Diagnostics v$ver</div>
      <div class="brand-sub">$hostName</div>
      <div class="brand-sub" style="margin-top:8px;"><span class="pill-dot" style="background:$scoreColor"></span>Score: <strong style="color:$scoreColor">$scoreVal/100</strong> ($scoreLabel)</div>
    </div>
    <nav class="nav" id="nav">
$navHtml
    </nav>
  </aside>

  <main class="main">
    <div class="topbar">
      <div>
        <h1>Diagnostico del sistema</h1>
        <div class="meta">Generado: $generated &nbsp;|&nbsp; Usuario: $user &nbsp;|&nbsp; Duracion: ${duration}s &nbsp;|&nbsp; Gateway: $(Esc $gw)</div>
        <div class="meta-row">
          <span class="meta-pill">Perfil: $profile</span>
          <span class="meta-pill">Uptime: $(Esc $uptimeStr)</span>
          <span class="meta-pill">$skippedHtml</span>
        </div>
      </div>
      <div class="top-actions">
        <button class="btn" onclick="toggleTheme()" id="themeBtn">$($ico.moon) Tema: Oscuro</button>
        <button class="btn" onclick="togglePrivacy()" id="privacyBtn">$($ico.shield) Privacidad: ON</button>
        <button class="btn-primary" onclick="window.print()">$($ico.doc) Imprimir / PDF</button>
      </div>
    </div>

    <div class="kpis">
      <div class="kpi" style="--k:$scoreColor" onclick="jumpTo('sec-resumen')">
        <div class="kpi-head"><div class="kpi-label">Salud general</div><div class="kpi-icon">$($ico.shield)</div></div>
        <div class="score-wrap" style="margin-top:8px;">
          <div class="score-ring" style="--score:$scoreVal; --score-color:$scoreColor;"><span>$scoreVal</span></div>
          <div>
            <div class="kpi-value" style="font-size:20px;">$scoreLabel</div>
            <div class="kpi-sub">Score 0-100</div>
          </div>
        </div>
      </div>
      <div class="kpi" style="--k:$alertColor" onclick="jumpTo('sec-alertas')">
        <div class="kpi-head"><div class="kpi-label">Alertas</div><div class="kpi-icon">$($ico.alert)</div></div>
        <div class="kpi-value">$($script:Alerts.Count)</div>
        <div class="kpi-sub">HIGH: $highCount | MED: $medCount | LOW: $lowCount</div>
      </div>
      $kpiTempCard
      $kpiRamCard
      $kpiNetCard
      $kpiBatCard
    </div>

    <div class="toolbar">
      <input id="globalSearch" type="text" placeholder="Buscar en todo el reporte (ej: disco, error, PID, 1.1.1.1, chrome)..." oninput="filterTables()">
      <button class="btn" onclick="expandAll()">Expandir</button>
      <button class="btn" onclick="collapseAll()">Colapsar</button>
      <button class="btn" onclick="toggleOnlyProblems()" id="onlyProblemsBtn">$($ico.alert) Solo problemas: OFF</button>
      <button class="btn" onclick="copyAll('md')">$($ico.doc) Copiar MD</button>
      <button class="btn" onclick="copyAll('json')">$($ico.doc) Copiar JSON</button>
      <button class="btn" onclick="downloadReport('md')">Descargar MD</button>
      <button class="btn" onclick="downloadReport('json')">Descargar JSON</button>
    </div>
"@
        $html += @"

    <section class="section" id="sec-resumen">
      <div class="sec-hdr" onclick="toggleSection('sec-resumen')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-resumen">&#9660;</span><div class="sec-icon">$($ico.info)</div><h2>Resumen ejecutivo</h2><span class="sec-count">score $scoreVal</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-resumen')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-resumen">
        <div class="note"><strong>Resultado:</strong> $scoreLabel ($scoreVal/100). Alertas HIGH: $highCount, MEDIUM: $medCount, LOW: $lowCount. Duracion: ${duration}s. Perfil: $profile.</div>
        <p class="muted">Consejo: revisa primero "Alertas" y "Recomendaciones". Usa la busqueda global para filtrar por texto (ej. "SMB", "disco", "Chrome").</p>
      </div>
    </section>

    <section class="section" id="sec-alertas">
      <div class="sec-hdr" onclick="toggleSection('sec-alertas')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-alertas">&#9660;</span><div class="sec-icon">$($ico.alert)</div><h2>Alertas detectadas</h2><span class="sec-count">$($script:Alerts.Count)</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-alertas')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-alertas">
        $alertsHtml
      </div>
    </section>

    <section class="section" id="sec-recs">
      <div class="sec-hdr" onclick="toggleSection('sec-recs')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-recs">&#9660;</span><div class="sec-icon">$($ico.check)</div><h2>Recomendaciones / Plan de accion</h2><span class="sec-count">$($script:Recommendations.Count)</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-recs')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-recs">
        $recHtml
      </div>
    </section>

"@
        if ($showSystem) {
            $html += @"

    <section class="section" id="sec-sistema">
      <div class="sec-hdr" onclick="toggleSection('sec-sistema')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-sistema">&#9660;</span><div class="sec-icon">$($ico.cpu)</div><h2>Sistema, BIOS y termicas</h2><span class="sec-count">info</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-sistema')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-sistema">
        $sysHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Sensores termicos</h3>
        $tempsHtml
      </div>
    </section>
"@
        }
        $html += @"


"@
        if ($showLicenses) {
            $html += @"

    <section class="section" id="sec-licencias">
      <div class="sec-hdr" onclick="toggleSection('sec-licencias')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-licencias">&#9660;</span><div class="sec-icon">$($ico.key)</div><h2>Licencias y activacion</h2><span class="sec-count">$($script:LicenseRows.Count)</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-licencias')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-licencias">
        <div class="note">Las claves se muestran enmascaradas/ocultables. La copia puede respetar el modo privacidad.</div>
        $licHtml
      </div>
    </section>
"@
        }
        $html += @"


"@
        if ($showSecurity) {
            $html += @"

    <section class="section" id="sec-seguridad">
      <div class="sec-hdr" onclick="toggleSection('sec-seguridad')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-seguridad">&#9660;</span><div class="sec-icon">$($ico.shield)</div><h2>Seguridad y vulnerabilidades</h2><span class="sec-count">$($script:SecRows.Count)</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-seguridad')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-seguridad">
        $secHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Certificados raiz no estandar</h3>
        $rootsHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Reglas de firewall entrantes permitidas (resumen)</h3>
        $fwRulesHtml
      </div>
    </section>
"@
        }
        $html += @"


"@
        if ($showTelemetry) {
            $html += @"

    <section class="section" id="sec-privacidad">
      <div class="sec-hdr" onclick="toggleSection('sec-privacidad')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-privacidad">&#9660;</span><div class="sec-icon">$($ico.user)</div><h2>Telemetria, privacidad y servicios</h2><span class="sec-count">$($script:TelemetryRows.Count)</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-privacidad')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-privacidad">
        <h3 style="margin:0 0 8px;font-size:13px;color:var(--accent);">Servicios de telemetria</h3>
        $telHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Servicios Windows core</h3>
        $coreSvcHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Privacidad</h3>
        $privHtml
      </div>
    </section>
"@
        }
        $html += @"


"@
        if ($showHardware) {
            $html += @"

    <section class="section" id="sec-hardware">
      <div class="sec-hdr" onclick="toggleSection('sec-hardware')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-hardware">&#9660;</span><div class="sec-icon">$($ico.cpu)</div><h2>CPU, RAM, pagefile y GPU</h2><span class="sec-count">$($script:RamUsedPct)% RAM</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-hardware')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-hardware">
        <h3 style="margin:0 0 8px;font-size:13px;color:var(--accent);">CPU</h3>
        $cpuHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Memoria RAM</h3>
        $ramHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Pagefile</h3>
        $pfHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">GPU</h3>
        $gpuHtml
      </div>
    </section>
"@
        }
        $html += @"


"@
        if ($showDrivers) {
            $html += @"

    <section class="section" id="sec-drivers">
      <div class="sec-hdr" onclick="toggleSection('sec-drivers')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-drivers">&#9660;</span><div class="sec-icon">$($ico.tool)</div><h2>Drivers y dispositivos (PnP)</h2><span class="sec-count">$($script:PnpErr.Count) errores</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-drivers')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-drivers">
        $pnpHtml
      </div>
    </section>
"@
        }
        $html += @"


"@
        if ($showStorage) {
            $html += @"

    <section class="section" id="sec-storage">
      <div class="sec-hdr" onclick="toggleSection('sec-storage')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-storage">&#9660;</span><div class="sec-icon">$($ico.disk)</div><h2>Discos, SMART, volumenes y limpieza</h2><span class="sec-count">$($script:DiskRows.Count) discos</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-storage')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-storage">
        <h3 style="margin:0 0 8px;font-size:13px;color:var(--accent);">Discos fisicos</h3>
        $diskHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Volumenes</h3>
        $volHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Eventos de disco/controlador (ultimas 24h)</h3>
        $diskEventsHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Espacio temporal (estimado)</h3>
        $junkHtml
      </div>
    </section>
"@
        }
        $html += @"


"@
        if ($showNetwork) {
            $html += @"

    <section class="section" id="sec-red">
      <div class="sec-hdr" onclick="toggleSection('sec-red')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-red">&#9660;</span><div class="sec-icon">$($ico.net)</div><h2>Red, Wi-Fi y estabilidad (ping)</h2><span class="sec-count">$($script:KpiNetStatus)</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-red')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-red">
        <div class="note">Config ping: $cfgPing. Objetivos: $cfgTargets.</div>
        <h3 style="margin:0 0 8px;font-size:13px;color:var(--accent);">Prueba de estabilidad</h3>
        $pingHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Adaptadores</h3>
        $adaptersHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Configuracion IP</h3>
        $ipHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Rutas por defecto</h3>
        $routeHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Wi-Fi</h3>
        $wifiHtml
        <details><summary>Ver salida netsh (interfaces IPv4)</summary><pre>$netDiagEsc</pre></details>
      </div>
    </section>
"@
        }
        $html += @"


"@
        if ($showPorts) {
            $html += @"

    <section class="section" id="sec-puertos">
      <div class="sec-hdr" onclick="toggleSection('sec-puertos')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-puertos">&#9660;</span><div class="sec-icon">$($ico.plug)</div><h2>Puertos y conexiones</h2><span class="sec-count">$($script:ListenRows.Count) listen</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-puertos')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-puertos">
        <h3 style="margin:0 0 8px;font-size:13px;color:var(--accent);">Puertos en escucha (TCP)</h3>
        $listenHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Conexiones establecidas (TCP)</h3>
        $estHtml
      </div>
    </section>
"@
        }
        $html += @"


"@
        if ($showProcesses) {
            $html += @"

    <section class="section" id="sec-procesos">
      <div class="sec-hdr" onclick="toggleSection('sec-procesos')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-procesos">&#9660;</span><div class="sec-icon">$($ico.proc)</div><h2>Procesos, inicio y servicios</h2><span class="sec-count">$($script:TopProc.Count) top</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-procesos')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-procesos">
        <h3 style="margin:0 0 8px;font-size:13px;color:var(--accent);">Top procesos (CPU)</h3>
        $topProcHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Programas en inicio</h3>
        $startupHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Servicios no-Microsoft (auto)</h3>
        $svcHtml
      </div>
    </section>
"@
        }
        $html += @"


"@
        if ($showAccounts) {
            $html += @"

    <section class="section" id="sec-cuentas">
      <div class="sec-hdr" onclick="toggleSection('sec-cuentas')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-cuentas">&#9660;</span><div class="sec-icon">$($ico.user)</div><h2>Usuarios, administradores, updates y PATH</h2><span class="sec-count">$($script:LocalUsers.Count) usuarios</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-cuentas')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-cuentas">
        <h3 style="margin:0 0 8px;font-size:13px;color:var(--accent);">Usuarios locales</h3>
        $usersHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Administradores</h3>
        $adminsHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Hotfixes recientes</h3>
        $updatesHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">PATH (usuario)</h3>
        <details><summary>Ver PATH usuario</summary><pre>$pathUserEsc</pre></details>
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">PATH (sistema)</h3>
        <details><summary>Ver PATH sistema</summary><pre>$pathSysEsc</pre></details>
      </div>
    </section>
"@
        }
        $html += @"


"@
        if ($showPower) {
            $html += @"

    <section class="section" id="sec-energia">
      <div class="sec-hdr" onclick="toggleSection('sec-energia')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-energia">&#9660;</span><div class="sec-icon">$($ico.bolt)</div><h2>Energia, bateria, dumps y crashes</h2><span class="sec-count">bat: $($script:KpiBattery)</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-energia')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-energia">
        <h3 style="margin:0 0 8px;font-size:13px;color:var(--accent);">Energia</h3>
        $powerHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Bateria</h3>
        $batHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Configuracion de volcado</h3>
        $memDiagHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Minidumps</h3>
        $dumpsHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Reportes WER</h3>
        $werHtml
      </div>
    </section>
"@
        }
        $html += @"


"@
        if ($showEvents) {
            $html += @"

    <section class="section" id="sec-eventos">
      <div class="sec-hdr" onclick="toggleSection('sec-eventos')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-eventos">&#9660;</span><div class="sec-icon">$($ico.clock)</div><h2>Eventos criticos y reinicio pendiente</h2><span class="sec-count">$($script:EventErrorRows.Count) eventos</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-eventos')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-eventos">
        <h3 style="margin:0 0 8px;font-size:13px;color:var(--accent);">Reinicio pendiente</h3>
        $pendingHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Eventos criticos/error recientes</h3>
        $eventsHtml
      </div>
    </section>
"@
        }
        $html += @"


"@
        if ($showPersistence) {
            $html += @"

    <section class="section" id="sec-persistencia">
      <div class="sec-hdr" onclick="toggleSection('sec-persistencia')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-persistencia">&#9660;</span><div class="sec-icon">$($ico.bug)</div><h2>Tareas programadas, shares, proxy y hosts</h2><span class="sec-count">$($script:ScheduledRows.Count) tareas</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-persistencia')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-persistencia">
        <h3 style="margin:0 0 8px;font-size:13px;color:var(--accent);">Tareas programadas no-Microsoft (habilitadas)</h3>
        $tasksHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Carpetas compartidas (SMB)</h3>
        $sharesHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Proxy</h3>
        $proxyHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Hosts (entradas activas)</h3>
        $hostsHtml
      </div>
    </section>
"@
        }
        $html += @"


"@
        if ($showPrograms) {
            $html += @"

    <section class="section" id="sec-programas">
      <div class="sec-hdr" onclick="toggleSection('sec-programas')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-programas">&#9660;</span><div class="sec-icon">$($ico.doc)</div><h2>Programas instalados</h2><span class="sec-count">$($script:ProgRows.Count)</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-programas')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-programas">
        $progHtml
      </div>
    </section>
"@
        }
        if ($showDeep) {
            $deepHtml = Render-Table $script:DeepRows @('Comprobacion','Estado','Detalle') 'Modulo profundo no ejecutado (desactivado por defecto).'
            $dismPre = Esc $script:DeepDismOutput
            $sfcPre  = Esc $script:DeepSfcOutput
            $html += @"

    <section class="section" id="sec-deep">
      <div class="sec-hdr" onclick="toggleSection('sec-deep')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-deep">&#9660;</span><div class="sec-icon">$($ico.tool)</div><h2>Diagnostico profundo (SFC/DISM)</h2><span class="sec-count">lento</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-deep')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-deep">
        <div class="note">Modulo opcional (desactivado por defecto). Ejecuta verificaciones de integridad del sistema en modo lectura/verificacion.</div>
        $deepHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">DISM /CheckHealth (salida)</h3>
        <pre style="white-space:pre-wrap;font-size:11px;background:var(--bg2);padding:10px;border-radius:8px;border:1px solid var(--border);max-height:260px;overflow:auto;">$dismPre</pre>
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">SFC /VerifyOnly (salida)</h3>
        <pre style="white-space:pre-wrap;font-size:11px;background:var(--bg2);padding:10px;border-radius:8px;border:1px solid var(--border);max-height:260px;overflow:auto;">$sfcPre</pre>
      </div>
    </section>
"@
        }
        $html += @"

    <section class="section" id="sec-config">
      <div class="sec-hdr" onclick="toggleSection('sec-config')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-config">&#9660;</span><div class="sec-icon">$($ico.tool)</div><h2>Configuracion y ejecucion</h2><span class="sec-count">meta</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-config')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-config">
        <div class="note">Perfil: $profile. Ping: $cfgPing. Objetivos: $cfgTargets. Privacidad en exportacion: <span id="privacyStateInline">ON</span>.</div>
        $modulesExecHtml
      </div>
    </section>

    <div class="footer">
      PC Diagnostics v$ver - Reporte local generado en $hostName. No se envio ningun dato a internet. 
    </div>
  </main>
</div>
<button class="ai-fab" id="aiFab" onclick="toggleAiPanel()" title="Consultar con IA">$($ico.bolt) IA</button>
<div class="ai-backdrop" id="aiBackdrop" onclick="toggleAiPanel(false)"></div>
<div class="ai-panel" id="aiPanel" aria-hidden="true">
  <div class="ai-head">
    <div class="ai-title">$($ico.bolt) Consultar con IA (Gemini)</div>
    <div style="display:flex;gap:8px;align-items:center;">
      <span class="small">Modelo por defecto: gemini-3.5-flash-lite</span>
      <button class="btn" id="aiExpandBtn" onclick="toggleAiExpand()">Ampliar respuesta</button>
      <button class="btn" onclick="toggleAiPanel(false)">Cerrar</button>
    </div>
  </div>
  <div class="ai-body">
    <div class="ai-note">La key se carga manualmente (no se guarda en el .bat ni se lee del .env). Puedes recordarla en este navegador (localStorage). Antes de enviar se aplica el enmascarado de privacidad activo.</div>
    <div class="ai-grid">
      <div class="ai-col ai-col-setup">
        <div class="ai-row">
          <label>API Key Gemini</label>
          <input id="aiKey" type="password" placeholder="Pega tu API key de Gemini..." autocomplete="off">
          <div class="ai-inline"><input id="aiRemember" type="checkbox"> <label for="aiRemember" style="margin:0;font-weight:500;">Recordar key en este navegador</label></div>
        </div>
        <div class="ai-row">
          <label>Modelo</label>
          <input id="aiModel" type="text" value="" placeholder="gemini-3.5-flash-lite">
        </div>
        <div class="ai-row">
          <label>Que enviar</label>
          <select id="aiScope" onchange="document.getElementById('aiCustomRow').style.display=this.value==='custom'?'grid':'none';document.getElementById('aiSectionRow').style.display=this.value==='section'?'grid':'none';">
            <option value="alerts">Solo alertas + recomendaciones (recomendado)</option>
            <option value="summary">Resumen ejecutivo + alertas</option>
            <option value="section">Seccion especifica</option>
            <option value="full">Reporte completo (puede ser grande)</option>
            <option value="custom">Texto personalizado</option>
          </select>
        </div>
        <div class="ai-row" id="aiSectionRow" style="display:none;">
          <label>Seccion</label>
          <select id="aiSectionSelect">
            <option value="sec-alertas">Alertas</option>
            <option value="sec-recs">Recomendaciones</option>
            <option value="sec-sistema">Sistema / BIOS</option>
            <option value="sec-seguridad">Seguridad</option>
            <option value="sec-hardware">Hardware</option>
            <option value="sec-storage">Discos / Almacenamiento</option>
            <option value="sec-red">Red / Ping</option>
            <option value="sec-procesos">Procesos / Inicio</option>
            <option value="sec-eventos">Eventos / Reinicio</option>
            <option value="sec-persistencia">Tareas / Shares / Hosts</option>
          </select>
        </div>
        <div class="ai-row">
          <label>Pregunta / instruccion</label>
          <textarea id="aiPrompt" style="min-height:140px;">Analiza este diagnostico de PC. Prioriza los problemas criticos, explica la causa probable y dame un plan de accion concreto y seguro (paso a paso). Responde en Markdown: usa titulos, listas y bloques de codigo para los comandos.</textarea>
        </div>
        <div class="ai-row" id="aiCustomRow" style="display:none;">
          <label>Texto personalizado</label>
          <textarea id="aiCustomText" placeholder="Pega aqui el texto o contexto..." style="min-height:140px;"></textarea>
        </div>
        <div class="ai-actions">
          <button class="btn-primary" onclick="sendToAi()">$($ico.bolt) Enviar a Gemini</button>
          <button class="btn" onclick="copyAiPrompt()">$($ico.doc) Copiar prompt</button>
          <button class="btn" onclick="copyAiResponse()">$($ico.doc) Copiar respuesta</button>
          <button class="btn" onclick="clearAiResponse()">Limpiar</button>
        </div>
        <div class="ai-status" id="aiStatus">Estado: listo. Ingresa tu API key para enviar, o usa "Copiar prompt".</div>
      </div>
      <div class="ai-col ai-col-response">
        <div class="ai-row grow">
          <label>Respuesta IA (formateada)</label>
          <div class="ai-response" id="aiResponse"><span class="small">La respuesta aparecera aqui...</span></div>
        </div>
      </div>
    </div>
  </div>
</div>
<button class="to-top" id="toTop" onclick="window.scrollTo({top:0,behavior:'smooth'})" title="Volver arriba">&#9650;</button>
"@
        $html += @"
<script>
  var privacyOn = true;
  var onlyProblems = false;
  var AI_CONFIG = {
    enabled: $(if ($script:Config.AiEnabled) { 'true' } else { 'false' }),
    provider: "gemini",
    model: "$($script:Config.AiModel)",
    embeddedKey: "$(if ($script:Config.AiEmbedKey -and $script:Config.AiApiKey) { (([string]$script:Config.AiApiKey).Replace('\','\\').Replace('"','\"').Replace("`r",'').Replace("`n",'')) } else { '' })"
  };

  function toggleSection(id) {
    var body = document.getElementById('body-' + id);
    var chev = document.getElementById('chev-' + id);
    if (!body) return;
    var hdr = body.previousElementSibling;
    var hidden = body.classList.toggle('hidden');
    if (hdr) hdr.classList.toggle('collapsed', hidden);
    if (chev) chev.textContent = hidden ? '\u25B6' : '\u25BC';
  }
  function expandAll() {
    document.querySelectorAll('.sec-body').forEach(function(b){ b.classList.remove('hidden'); });
    document.querySelectorAll('.sec-hdr').forEach(function(h){ h.classList.remove('collapsed'); });
    document.querySelectorAll('[id^="chev-sec-"]').forEach(function(c){ c.textContent='\u25BC'; });
  }
  function collapseAll() {
    document.querySelectorAll('.sec-body').forEach(function(b){ b.classList.add('hidden'); });
    document.querySelectorAll('.sec-hdr').forEach(function(h){ h.classList.add('collapsed'); });
    document.querySelectorAll('[id^="chev-sec-"]').forEach(function(c){ c.textContent='\u25B6'; });
  }
  function jumpTo(id) {
    var el = document.getElementById(id);
    if (!el) return;
    var body = document.getElementById('body-' + id);
    if (body && body.classList.contains('hidden')) toggleSection(id);
    el.scrollIntoView({behavior:'smooth', block:'start'});
  }

  function setThemeLabel(next) {
    var btn = document.getElementById('themeBtn');
    if (!btn) return;
    var icon = next === 'dark'
      ? '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z"/></svg>'
      : '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="12" cy="12" r="4"/><path d="M12 2v2.5M12 19.5V22M4.2 4.2l1.8 1.8M18 18l1.8 1.8M2 12h2.5M19.5 12H22M4.2 19.8 6 18M18 6l1.8-1.8"/></svg>';
    btn.innerHTML = icon + ' Tema: ' + (next === 'dark' ? 'Oscuro' : 'Claro');
  }
  function toggleTheme() {
    var html = document.documentElement;
    var next = html.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
    html.setAttribute('data-theme', next);
    setThemeLabel(next);
    try { localStorage.setItem('pcdiag-theme', next); } catch(e) {}
  }
  (function initTheme(){
    try {
      var saved = localStorage.getItem('pcdiag-theme');
      if (saved === 'light' || saved === 'dark') {
        document.documentElement.setAttribute('data-theme', saved);
        setThemeLabel(saved);
      } else {
        setThemeLabel(document.documentElement.getAttribute('data-theme') || 'dark');
      }
    } catch(e) { setThemeLabel('dark'); }
  })();

  function togglePrivacy() {
    privacyOn = !privacyOn;
    var btn = document.getElementById('privacyBtn');
    if (btn) btn.innerHTML = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M12 3l7 3v5c0 5-3 7.5-7 9-4-1.5-7-4-7-9V6l7-3z"/><path d="M9 12l2 2 4-5"/></svg> Privacidad: ' + (privacyOn ? 'ON' : 'OFF');
    var inline = document.getElementById('privacyStateInline');
    if (inline) inline.textContent = privacyOn ? 'ON' : 'OFF';
    // mask/unmask secret values in DOM display
    document.querySelectorAll('.secret-val').forEach(function(el){
      var raw = el.getAttribute('data-raw') || '';
      var masked = el.getAttribute('data-masked') || raw;
      el.textContent = privacyOn ? masked : raw;
    });
  }
  // initialize masked display
  (function initPrivacy(){
    document.querySelectorAll('.secret-val').forEach(function(el){
      var raw = el.getAttribute('data-raw') || '';
      var masked = el.getAttribute('data-masked') || raw;
      el.textContent = masked;
    });
  })();

  function copyText(text) {
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(text).catch(function(){ fallbackCopy(text); });
    } else { fallbackCopy(text); }
  }
  function fallbackCopy(text) {
    var ta = document.createElement('textarea');
    ta.value = text; document.body.appendChild(ta); ta.select();
    try { document.execCommand('copy'); } catch(e) {}
    document.body.removeChild(ta);
  }
  function copyCmd(btn) {
    var text = '';
    if (btn) {
      text = btn.getAttribute('data-cmd') || btn.getAttribute('data-copy') || (btn.dataset ? (btn.dataset.cmd || btn.dataset.copy || '') : '');
      if (!text) {
        var tr = btn.closest ? btn.closest('tr') : null;
        if (tr) {
          var code = tr.querySelector('code');
          if (code) text = code.innerText || code.textContent || '';
        }
      }
    }
    if (!text) return;
    copyText(text);
    if (btn && btn.classList) {
      var old = btn.textContent;
      btn.textContent = 'Copiado';
      btn.classList.add('copied');
      setTimeout(function(){ btn.textContent = old; btn.classList.remove('copied'); }, 1200);
    }
  }
  function copyFix(btn) { copyCmd(btn); }

  function tableToMarkdown(table) {
    var rows = Array.from(table.querySelectorAll('tr')).filter(function(r){ return r.style.display !== 'none'; });
    if (rows.length === 0) return '';
    var data = rows.map(function(r){
      return Array.from(r.querySelectorAll('th,td')).map(function(c){
        return (c.innerText||'').trim().replace(/\s+/g,' ').replace(/\|/g,'/');
      });
    });
    var out = [];
    out.push('| ' + data[0].join(' | ') + ' |');
    out.push('| ' + data[0].map(function(){return '---';}).join(' | ') + ' |');
    for (var i=1;i<data.length;i++) out.push('| ' + data[i].join(' | ') + ' |');
    return out.join('\n');
  }
  function tableToObjects(table) {
    var rows = Array.from(table.querySelectorAll('tr')).filter(function(r){ return r.style.display !== 'none'; });
    if (rows.length < 2) return [];
    var headers = Array.from(rows[0].querySelectorAll('th,td')).map(function(c){ return (c.innerText||'').trim(); });
    var out = [];
    for (var i=1;i<rows.length;i++) {
      var cells = Array.from(rows[i].querySelectorAll('td')).map(function(c){ return (c.innerText||'').trim().replace(/\s+/g,' '); });
      var obj = {};
      for (var j=0;j<headers.length;j++) obj[headers[j]||('col'+j)] = cells[j]||'';
      out.push(obj);
    }
    return out;
  }

  function sectionToText(secId) {
    var sec = document.getElementById(secId);
    if (!sec) return '';
    var title = (sec.querySelector('h2') ? sec.querySelector('h2').innerText : secId).trim();
    var parts = ['## ' + title, ''];
    sec.querySelectorAll('table').forEach(function(t){ parts.push(tableToMarkdown(t)); parts.push(''); });
    var pre = sec.querySelector('pre');
    if (pre && pre.innerText.trim()) { parts.push('\u0060\u0060\u0060'); parts.push(pre.innerText.trim()); parts.push('\u0060\u0060\u0060'); }
    return parts.join('\n').trim();
  }
  function copySection(secId) { copyText(sectionToText(secId)); }

  function buildReportObject() {
    var obj = { title: document.title, generated: new Date().toISOString(), sections: [] };
    document.querySelectorAll('section.section').forEach(function(sec){
      var title = sec.querySelector('h2') ? sec.querySelector('h2').innerText.trim() : sec.id;
      var tables = [];
      sec.querySelectorAll('table').forEach(function(t){ tables.push(tableToObjects(t)); });
      obj.sections.push({ id: sec.id, title: title, tables: tables });
    });
    return obj;
  }
  function copyAll(fmt) {
    if (fmt === 'json') {
      copyText(JSON.stringify(buildReportObject(), null, 2));
    } else {
      var parts = ['# ' + document.title, ''];
      document.querySelectorAll('section.section').forEach(function(sec){ parts.push(sectionToText(sec.id)); parts.push(''); });
      copyText(parts.join('\n'));
    }
  }
  function downloadReport(fmt) {
    var content = fmt === 'json' ? JSON.stringify(buildReportObject(), null, 2) : (function(){ var parts=['# '+document.title,'']; document.querySelectorAll('section.section').forEach(function(sec){ parts.push(sectionToText(sec.id)); parts.push(''); }); return parts.join('\n'); })();
    var blob = new Blob([content], {type: fmt === 'json' ? 'application/json' : 'text/markdown'});
    var a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = 'pc_diagnostics_report.' + (fmt === 'json' ? 'json' : 'md');
    document.body.appendChild(a); a.click(); document.body.removeChild(a);
  }

  function filterTables() {
    var q = (document.getElementById('globalSearch').value || '').toLowerCase().trim();
    document.querySelectorAll('table tbody tr').forEach(function(tr){
      var text = tr.innerText.toLowerCase();
      var matchQ = !q || text.indexOf(q) !== -1;
      var matchP = !onlyProblems || rowIsProblem(tr);
      tr.style.display = (matchQ && matchP) ? '' : 'none';
    });
  }
  function rowIsProblem(tr) {
    var t = tr.innerText.toLowerCase();
    var bad = ['high','critical','error','fail','disabled','deshabilitado','vulnerable','expuesto','inestable','inalcanzable','pendiente','critico','no genuino','sin licencia','at risk','degraded','predictive failure'];
    for (var i=0;i<bad.length;i++) { if (t.indexOf(bad[i]) !== -1) return true; }
    return false;
  }
  function toggleOnlyProblems() {
    onlyProblems = !onlyProblems;
    var btn = document.getElementById('onlyProblemsBtn');
    if (btn) btn.innerHTML = '<svg class="ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M12 3l9 16H3l9-16z"/><path d="M12 9v4M12 16h.01"/></svg> Solo problemas: ' + (onlyProblems ? 'ON' : 'OFF');
    filterTables();
  }

  // AI (Gemini)
  function toggleAiPanel(force) {
    var p = document.getElementById('aiPanel');
    var b = document.getElementById('aiBackdrop');
    if (!p) return;
    var open = (typeof force === 'boolean') ? force : !p.classList.contains('open');
    p.classList.toggle('open', open);
    if (b) b.classList.toggle('open', open);
  }
  function toggleAiExpand(force) {
    var p = document.getElementById('aiPanel');
    var btn = document.getElementById('aiExpandBtn');
    if (!p) return;
    var expanded = (typeof force === 'boolean') ? force : !p.classList.contains('expanded');
    p.classList.toggle('expanded', expanded);
    if (btn) btn.textContent = expanded ? 'Ver configuracion' : 'Ampliar respuesta';
  }
  function escapeHtml(s) {
    return String(s == null ? '' : s).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;').replace(/'/g,'&#39;');
  }
  function renderMarkdown(md) {
    var src = String(md == null ? '' : md).replace(/\r\n?/g, '\n');
    if (!src.trim()) return '';

    // Extract fenced code blocks BEFORE any inline processing.
    var codeBlocks = [];
    src = src.replace(/(^|\n)[ \t]{0,3}(\x60{3,}|~{3,})[ \t]*([^\n\x60]*)\n([\s\S]*?)\n?[ \t]{0,3}\2[ \t]*(?=\n|$)/g, function(m, pre, fence, info, code){
      var idx = codeBlocks.length;
      codeBlocks.push('<pre><code>' + escapeHtml(code.replace(/\n+$/, '')) + '</code></pre>');
      return pre + '\n@@CODEBLOCK' + idx + '@@\n';
    });

    var lines = src.split('\n');
    var out = [];
    var listStack = [];
    var para = [];

    function inl(v) {
      var x = escapeHtml(v);
      x = x.replace(/\x60([^\x60\n]+)\x60/g, function(_, c){ return '<code>' + c + '</code>'; });
      x = x.replace(/\*\*\*([^*]+)\*\*\*/g, function(_, c){ return '<strong><em>' + c + '</em></strong>'; });
      x = x.replace(/\*\*([^*]+)\*\*/g, function(_, c){ return '<strong>' + c + '</strong>'; });
      x = x.replace(/__([^_]+)__/g, function(_, c){ return '<strong>' + c + '</strong>'; });
      x = x.replace(/(^|[^*])\*([^*\n]+)\*(?!\*)/g, function(_, a, b){ return a + '<em>' + b + '</em>'; });
      x = x.replace(/(^|[^_])_([^_\n]+)_(?!_)/g, function(_, a, b){ return a + '<em>' + b + '</em>'; });
      x = x.replace(/~~([^~]+)~~/g, function(_, c){ return '<del>' + c + '</del>'; });
      x = x.replace(/\[([^\]]+)\]\((https?:\/\/[^\s)]+)\)/g, function(_, txt, url){ return '<a href="' + url + '" target="_blank" rel="noopener">' + txt + '</a>'; });
      return x;
    }
    function flushPara() {
      if (para.length) { out.push('<p>' + para.join('<br>') + '</p>'); para = []; }
    }
    function closeLists(toDepth) {
      var d = (toDepth === undefined) ? 0 : toDepth;
      while (listStack.length > d) {
        var lvl = listStack.pop();
        if (lvl.liOpen) out.push('</li>');
        out.push('</' + lvl.type + '>');
      }
    }
    function openItem(type, indent, text, num) {
      while (listStack.length && indent < listStack[listStack.length - 1].indent) {
        var deep = listStack.pop();
        if (deep.liOpen) out.push('</li>');
        out.push('</' + deep.type + '>');
      }
      var top = listStack[listStack.length - 1];
      if (top && top.indent === indent) {
        if (top.liOpen) { out.push('</li>'); top.liOpen = false; }
        if (top.type !== type) {
          out.push('</' + listStack.pop().type + '>');
          top = listStack[listStack.length - 1];
        }
      }
      top = listStack[listStack.length - 1];
      if (!top || top.indent < indent) {
        out.push('<' + type + (type === 'ol' && num && num !== 1 ? ' start="' + num + '"' : '') + '>');
        top = { type: type, indent: indent, liOpen: false };
        listStack.push(top);
      }
      out.push('<li>' + text);
      top.liOpen = true;
    }
    function isTableRow(v) { return /^\s*\|.*\|\s*$/.test(v); }
    function renderTable(rows) {
      var cells = [];
      for (var r = 0; r < rows.length; r++) {
        if (/^\s*\|?\s*:?-{2,}/.test(rows[r]) && !/[a-zA-Z0-9]/.test(rows[r])) continue;
        var row = rows[r].trim().replace(/^\|/, '').replace(/\|$/, '');
        cells.push(row.split('|').map(function(c){ return c.trim(); }));
      }
      if (!cells.length) return '';
      var head = cells[0];
      var html = '<div class="md-table"><table><thead><tr>';
      for (var h = 0; h < head.length; h++) html += '<th>' + inl(head[h]) + '</th>';
      html += '</tr></thead><tbody>';
      for (var b = 1; b < cells.length; b++) {
        html += '<tr>';
        for (var c = 0; c < head.length; c++) html += '<td>' + inl(cells[b][c] || '') + '</td>';
        html += '</tr>';
      }
      html += '</tbody></table></div>';
      return html;
    }

    for (var i = 0; i < lines.length; i++) {
      var raw = lines[i];
      var line = raw.replace(/\s+$/, '');
      var trimmed = line.trim();

      if (!trimmed) { flushPara(); closeLists(); continue; }

      if (/^@@CODEBLOCK\d+@@$/.test(trimmed)) { flushPara(); closeLists(); out.push(trimmed); continue; }

      var mHead = line.match(/^\s{0,3}(#{1,6})\s+(.+?)\s*#*\s*$/);
      if (mHead) {
        flushPara(); closeLists();
        var lvl = Math.min(6, mHead[1].length);
        out.push('<h' + lvl + '>' + inl(mHead[2]) + '</h' + lvl + '>');
        continue;
      }

      if (/^([-*_])(\s*\1){2,}\s*$/.test(trimmed)) { flushPara(); closeLists(); out.push('<hr>'); continue; }

      var mQuote = line.match(/^\s*>\s?(.*)$/);
      if (mQuote) { flushPara(); closeLists(); out.push('<blockquote>' + inl(mQuote[1]) + '</blockquote>'); continue; }

      if (isTableRow(line) && i + 1 < lines.length && /^\s*\|?\s*:?-{3,}/.test(lines[i + 1])) {
        flushPara(); closeLists();
        var tableRows = [];
        while (i < lines.length && isTableRow(lines[i])) { tableRows.push(lines[i]); i++; }
        i--;
        out.push(renderTable(tableRows));
        continue;
      }

      var indent = (line.match(/^\s*/) || [''])[0].replace(/\t/g, '    ').length;
      var mOl = line.match(/^\s*(\d+)[.)]\s+(.*)$/);
      var mUl = line.match(/^\s*[-*+]\s+(.*)$/);
      if (mOl || mUl) {
        flushPara();
        openItem(mOl ? 'ol' : 'ul', indent, inl(mOl ? mOl[2] : mUl[1]), mOl ? parseInt(mOl[1], 10) : 0);
        continue;
      }

      closeLists();
      para.push(inl(trimmed));
    }
    flushPara(); closeLists();

    var html = out.join('\n');
    html = html.replace(/@@CODEBLOCK(\d+)@@/g, function(_, n){ return codeBlocks[Number(n)] || ''; });
    html = html.replace(/<p>\s*<\/p>/g, '');
    html = html.replace(/<li><\/li>/g, '');
    return html;
  }
  function initAi() {
    var fab = document.getElementById('aiFab');
    if (!AI_CONFIG.enabled) {
      if (fab) fab.style.display = 'none';
      return;
    }
    var model = document.getElementById('aiModel');
    if (model) model.value = AI_CONFIG.model || 'gemini-3.5-flash-lite';
    var keyInput = document.getElementById('aiKey');
    var remember = document.getElementById('aiRemember');
    var saved = '';
    try { saved = localStorage.getItem('pcdiag_gemini_key') || ''; } catch(e) {}
    if (AI_CONFIG.embeddedKey) {
      if (keyInput) keyInput.value = AI_CONFIG.embeddedKey;
      setAiStatus('Estado: key embebida para este reporte (uso personal).');
    } else if (saved) {
      if (keyInput) keyInput.value = saved;
      if (remember) remember.checked = true;
      setAiStatus('Estado: key cargada desde localStorage de este navegador.');
    } else {
      setAiStatus('Estado: listo. Ingresa tu API key para enviar, o usa "Copiar prompt".');
    }
  }
  function setAiStatus(msg) {
    var el = document.getElementById('aiStatus');
    if (el) el.textContent = msg;
  }
  function getAiKey() {
    var keyInput = document.getElementById('aiKey');
    var key = keyInput ? keyInput.value.trim() : '';
    var remember = document.getElementById('aiRemember');
    try {
      if (remember && remember.checked && key) localStorage.setItem('pcdiag_gemini_key', key);
      if (remember && !remember.checked) localStorage.removeItem('pcdiag_gemini_key');
    } catch(e) {}
    return key;
  }
  function getMaskedTextFromNode(node) {
    // Use innerText so it respects current privacy masking shown in DOM
    return (node.innerText || '').trim();
  }
  function buildSectionText(secId) {
    var sec = document.getElementById(secId);
    if (!sec) return '';
    var title = sec.querySelector('h2') ? sec.querySelector('h2').innerText.trim() : secId;
    var parts = ['## ' + title];
    sec.querySelectorAll('table').forEach(function(t){ parts.push(tableToMarkdown(t)); });
    sec.querySelectorAll('pre').forEach(function(pre){ var tx = pre.innerText.trim(); if (tx) { parts.push('\u0060\u0060\u0060'); parts.push(tx); parts.push('\u0060\u0060\u0060'); } });
    return parts.join('\n').trim();
  }
  function buildAiContext() {
    var scope = document.getElementById('aiScope').value;
    if (scope === 'custom') {
      return (document.getElementById('aiCustomText').value || '').trim();
    }
    if (scope === 'section') {
      var secId = document.getElementById('aiSectionSelect').value;
      return buildSectionText(secId);
    }
    if (scope === 'alerts') {
      return [buildSectionText('sec-resumen'), buildSectionText('sec-alertas'), buildSectionText('sec-recs')].join('\n\n');
    }
    if (scope === 'summary') {
      return [buildSectionText('sec-resumen'), buildSectionText('sec-alertas'), buildSectionText('sec-recs'), buildSectionText('sec-sistema'), buildSectionText('sec-hardware'), buildSectionText('sec-red')].join('\n\n');
    }
    // full
    var parts = [];
    document.querySelectorAll('section.section').forEach(function(sec){ parts.push(buildSectionText(sec.id)); });
    var full = parts.join('\n\n');
    // limit size to avoid huge payloads
    var maxChars = 120000;
    if (full.length > maxChars) full = full.substring(0, maxChars) + '\n\n[...RECORTADO POR TAMANO...]';
    return full;
  }
  function buildAiPromptText() {
    var userPrompt = (document.getElementById('aiPrompt').value || '').trim();
    var context = buildAiContext();
    return userPrompt + "\n\n---\nCONTEXTO DEL DIAGNOSTICO (PC Diagnostics):\n" + context;
  }
  function copyAiPrompt() {
    var txt = buildAiPromptText();
    copyText(txt);
    setAiStatus('Estado: prompt copiado al portapapeles. Puedes pegarlo en Gemini/ChatGPT.');
  }
  function copyAiResponse() {
    if (!lastAiResponse) { setAiStatus('Estado: no hay respuesta para copiar.'); return; }
    copyText(lastAiResponse);
    setAiStatus('Estado: respuesta copiada al portapapeles.');
  }
  var lastAiResponse = '';
  function clearAiResponse() {
    var r = document.getElementById('aiResponse');
    if (r) r.innerHTML = '<span class="small">La respuesta aparecera aqui...</span>';
    lastAiResponse = '';
    setAiStatus('Estado: respuesta limpiada.');
  }
  async function sendToAi() {
    if (!AI_CONFIG.enabled) { setAiStatus('Estado: IA deshabilitada en este reporte.'); return; }
    var key = getAiKey();
    if (!key) { setAiStatus('Estado: falta la API key. Pegala arriba o usa "Copiar prompt".'); return; }
    var model = (document.getElementById('aiModel').value || AI_CONFIG.model || 'gemini-3.5-flash-lite').trim();
    var promptText = buildAiPromptText();
    if (!promptText || promptText.length < 10) { setAiStatus('Estado: no hay contenido para enviar.'); return; }

    setAiStatus('Estado: enviando a Gemini (' + model + ')...');
    var respBox = document.getElementById('aiResponse');
    if (respBox) respBox.innerHTML = '<span class="small">Consultando IA...</span>';

    try {
      var url = 'https://generativelanguage.googleapis.com/v1beta/models/' + encodeURIComponent(model) + ':generateContent?key=' + encodeURIComponent(key);
      var body = {
        contents: [{ role: 'user', parts: [{ text: promptText }] }],
        generationConfig: { temperature: 0.2, maxOutputTokens: 4096 }
      };
      var res = await fetch(url, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(body)
      });
      var data = await res.json().catch(function(){ return null; });
      if (!res.ok) {
        var errMsg = (data && data.error && data.error.message) ? data.error.message : ('HTTP ' + res.status);
        setAiStatus('Estado: error de Gemini - ' + errMsg);
        if (respBox) respBox.innerHTML = '<p style="color:#ef4444;"><strong>Error:</strong> ' + escapeHtml(errMsg) + '</p>';
        return;
      }
      var text = '';
      try {
        var parts = data.candidates[0].content.parts || [];
        text = parts.map(function(p){ return p.text || ''; }).join('\n').trim();
      } catch(e) { text = ''; }
      if (!text) text = JSON.stringify(data, null, 2);
      lastAiResponse = text;
      if (respBox) respBox.innerHTML = renderMarkdown(text);
      setAiStatus('Estado: respuesta recibida de Gemini.');
    } catch (e) {
      var em = (e && e.message ? e.message : String(e));
      setAiStatus('Estado: error de red/CORS/navegador - ' + em);
      if (respBox) respBox.innerHTML = '<p style="color:#ef4444;"><strong>Error:</strong> ' + escapeHtml(em) + '</p><p class="small">Tip: revisa la API key, el modelo o tu conexion. Tambien puedes usar "Copiar prompt".</p>';
    }
  }
  initAi();
  document.addEventListener('keydown', function(e){ if (e.key === 'Escape') toggleAiPanel(false); });

  // Scrollspy for nav + back to top
  (function(){
    var links = Array.from(document.querySelectorAll('#nav a'));
    var sections = links.map(function(a){ return document.querySelector(a.getAttribute('href')); }).filter(Boolean);
    var topBtn = document.getElementById('toTop');
    window.addEventListener('scroll', function(){
      var pos = window.scrollY + 120;
      var current = null;
      sections.forEach(function(sec){ if (sec.offsetTop <= pos) current = sec; });
      links.forEach(function(a){ a.classList.toggle('active', current && a.getAttribute('href') === '#' + current.id); });
      if (topBtn) topBtn.style.display = window.scrollY > 400 ? 'block' : 'none';
    });
  })();
</script>
</body>
</html>
"@

        return $html
    }

