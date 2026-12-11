    # ---------------------------
    # Menu / configuracion previa
    # ---------------------------
    function Get-DefaultGatewayEarly {
        try {
            $route = Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric,ifMetric | Select-Object -First 1
            if ($route -and $route.NextHop -and $route.NextHop -ne '0.0.0.0') { return [string]$route.NextHop }
        } catch { }
        try {
            $ip = Get-CimInstance Win32_NetworkAdapterConfiguration | Where-Object { $_.IPEnabled -eq $true -and $_.DefaultIPGateway } | Select-Object -First 1
            if ($ip -and $ip.DefaultIPGateway) { return [string](@($ip.DefaultIPGateway)[0]) }
        } catch { }
        return $null
    }

    function Set-Profile([string]$Profile) {
        foreach ($m in $script:Modules) { $m.Enabled = $true }
        # Modulos marcados como lentos/profundos quedan opt-in por defecto
        foreach ($m in $script:Modules) { if ($m.Id -eq 'deep') { $m.Enabled = $false } }
        $script:Config.ProfileName = $Profile
        $script:Config.PingEnabled = $true
        $script:Config.Deep = $true
        $script:Config.EventHours = 24

        switch ($Profile) {
            'Rapido' {
                $script:Config.Deep = $false
                $script:Config.EventHours = 12
                $script:Config.PingCount = 10
                $script:Config.PingDelayMs = 200
                # desactivar modulos mas lentos/menos criticos
                foreach ($id in @('programs','persistence','events')) {
                    $m = $script:Modules | Where-Object { $_.Id -eq $id } | Select-Object -First 1
                    if ($m) { $m.Enabled = $false }
                }
            }
            'Completo' {
                $script:Config.PingCount = 30
                $script:Config.PingDelayMs = 350
                $script:Config.EventHours = 24
            }
            'Esencial' {
                foreach ($m in $script:Modules) { $m.Enabled = $false }
                foreach ($id in @('system','security','storage','network','events','hardware')) {
                    $mm = $script:Modules | Where-Object { $_.Id -eq $id } | Select-Object -First 1
                    if ($mm) { $mm.Enabled = $true }
                }
                $script:Config.PingEnabled = $true
                $script:Config.PingCount = 15
                $script:Config.PingDelayMs = 250
                $script:Config.EventHours = 24
                $script:Config.Deep = $false
            }
            'Solo red' {
                foreach ($m in $script:Modules) { $m.Enabled = $false }
                foreach ($id in @('network','ports')) {
                    $m = $script:Modules | Where-Object { $_.Id -eq $id } | Select-Object -First 1
                    if ($m) { $m.Enabled = $true }
                }
                $script:Config.PingCount = 30
            }
            'Solo seguridad' {
                foreach ($m in $script:Modules) { $m.Enabled = $false }
                foreach ($id in @('system','security','telemetry','accounts','events','persistence')) {
                    $m = $script:Modules | Where-Object { $_.Id -eq $id } | Select-Object -First 1
                    if ($m) { $m.Enabled = $true }
                }
                $script:Config.PingEnabled = $false
            }
            'Solo hardware' {
                foreach ($m in $script:Modules) { $m.Enabled = $false }
                foreach ($id in @('system','hardware','drivers','storage','power')) {
                    $m = $script:Modules | Where-Object { $_.Id -eq $id } | Select-Object -First 1
                    if ($m) { $m.Enabled = $true }
                }
                $script:Config.PingEnabled = $false
            }
            default {
                $script:Config.ProfileName = 'Personalizado'
            }
        }
    }

    function Show-ConfigSummary {
        $enabled = @($script:Modules | Where-Object { $_.Enabled })
        $disabled = @($script:Modules | Where-Object { -not $_.Enabled })
        Write-SectionTitle "Configuracion actual"
        Write-UiLine ("  Perfil          : {0}" -f $script:Config.ProfileName) White
        Write-UiLine ("  Interfaz        : {0}" -f $script:Config.UiMode) Gray
        Write-UiLine ("  Modulos activos : {0} de {1}" -f $enabled.Count, $script:Modules.Count) White
        Write-UiLine ("  Salida HTML     : {0}" -f $(if ($script:Config.OpenHtml) { 'Si (abrir al final)' } else { 'Si (no abrir)' })) Gray
        Write-UiLine ("  Exportar JSON   : {0}" -f $(if ($script:Config.ExportJson) { 'Si' } else { 'No' })) Gray
        Write-UiLine ("  Exportar MD     : {0}" -f $(if ($script:Config.ExportMd) { 'Si' } else { 'No' })) Gray
        $aiStatus = if (-not $script:Config.AiEnabled) { 'Desactivada' } elseif ($script:Config.AiEmbedKey -and $script:Config.AiApiKey) { 'Activada (key embebida en HTML - uso personal)' } else { 'Activada (key manual en HTML)' }
        Write-UiLine ("  IA (Gemini)     : {0}" -f $aiStatus) Gray
        Write-UiLine ("  Modelo IA       : {0}" -f $script:Config.AiModel) DarkGray
        if ($script:Config.PingEnabled) {
            $targets = ($script:Config.PingTargets -join ', ')
            $approx = [Math]::Round((($script:Config.PingCount * ($script:Config.PingTimeoutMs + $script:Config.PingDelayMs)) / 1000.0), 0)
            Write-UiLine ("  Ping            : {0} paquetes x objetivo | timeout {1}ms | intervalo {2}ms" -f $script:Config.PingCount, $script:Config.PingTimeoutMs, $script:Config.PingDelayMs) Gray
            Write-UiLine ("  Objetivos ping  : {0}" -f $targets) Gray
            Write-UiLine ("  Duracion aprox. : ~{0}s por objetivo (solo modulo de red)" -f $approx) DarkGray
        } else {
            Write-UiLine "  Ping            : Desactivado" DarkGray
        }
        Write-UiLine "" DarkGray
        Write-UiLine "  QUE INCLUIRA EL REPORTE:" Green
        foreach ($m in $enabled) { $tag = if ($m.Time -eq 'lento' -and $m.Name -notmatch '\[LENTO\]') { ' [LENTO]' } elseif ($m.Time -eq 'variable') { ' [tiempo variable]' } else { '' }; Write-UiLine ("    [X] {0}{1}" -f $m.Name, $tag) Gray }
        Write-UiLine "  NO INCLUIDO (omitido):" Yellow
        if ($disabled.Count -eq 0) {
            Write-UiLine "    (ninguno)" DarkGray
        } else {
            foreach ($m in $disabled) { $tag = if ($m.Time -eq 'lento' -and $m.Name -notmatch '\[LENTO\]') { ' [LENTO]' } elseif ($m.Time -eq 'variable') { ' [tiempo variable]' } else { '' }; Write-UiLine ("    [ ] {0}{1}" -f $m.Name, $tag) DarkYellow }
        }
    }

    function Show-ModulesMenuClassic {
        while ($true) {
            Write-SectionTitle "Seleccion de modulos (toggle)"
            for ($i=0; $i -lt $script:Modules.Count; $i++) {
                $m = $script:Modules[$i]
                $mark = if ($m.Enabled) { '[X]' } else { '[ ]' }
                $color = if ($m.Enabled) { [ConsoleColor]::White } else { [ConsoleColor]::DarkGray }
                Write-UiLine ("  {0,2}. {1} {2}" -f ($i+1), $mark, $m.Name) $color
            }
            Write-UiLine ''
            Write-UiLine "  A = Activar todos   N = Desactivar todos   0 = Volver" DarkGray
            $sel = Read-Host "  Escribe numero para alternar (o A/N/0)"
            if ($null -eq $sel) { break }
            $sel = $sel.Trim().ToUpperInvariant()
            if ($sel -eq '0' -or $sel -eq '') { $script:Config.ProfileName = 'Personalizado'; break }
            if ($sel -eq 'A') { foreach($m in $script:Modules){ $m.Enabled = $true }; $script:Config.ProfileName='Personalizado'; continue }
            if ($sel -eq 'N') { foreach($m in $script:Modules){ $m.Enabled = $false }; $script:Config.ProfileName='Personalizado'; continue }
            $n = 0
            if ([int]::TryParse($sel, [ref]$n)) {
                if ($n -ge 1 -and $n -le $script:Modules.Count) {
                    $script:Modules[$n-1].Enabled = -not $script:Modules[$n-1].Enabled
                    $script:Config.ProfileName = 'Personalizado'
                }
            }
        }
    }

    function Show-PingMenuClassic {
        while ($true) {
            Write-SectionTitle "Configuracion de ping / estabilidad"
            Write-UiLine ("  1. Activar/Desactivar ping (actual: {0})" -f $(if($script:Config.PingEnabled){'ACTIVO'}else{'DESACTIVADO'})) White
            Write-UiLine ("  2. Paquetes por objetivo (actual: {0})" -f $script:Config.PingCount) White
            Write-UiLine ("  3. Timeout por ping ms (actual: {0})" -f $script:Config.PingTimeoutMs) White
            Write-UiLine ("  4. Intervalo entre pings ms (actual: {0})" -f $script:Config.PingDelayMs) White
            Write-UiLine ("  5. Objetivos (actual: {0})" -f ($script:Config.PingTargets -join ', ')) White
            Write-UiLine "  6. Preset rapido (10 paquetes, 200ms)" DarkGray
            Write-UiLine "  7. Preset normal (30 paquetes, 350ms)" DarkGray
            Write-UiLine "  8. Preset exhaustivo (60 paquetes, 350ms)" DarkGray
            Write-UiLine "  0. Volver" DarkGray
            $sel = Read-Host "  Opcion"
            if ($null -eq $sel -or $sel.Trim() -eq '0' -or $sel.Trim() -eq '') { break }
            switch ($sel.Trim()) {
                '1' { $script:Config.PingEnabled = -not $script:Config.PingEnabled }
                '2' {
                    $v = Read-Host "  Numero de paquetes (5-200)"
                    $n=0; if([int]::TryParse($v,[ref]$n) -and $n -ge 5 -and $n -le 200){ $script:Config.PingCount=$n } else { Write-UiLine "  Valor invalido." Yellow }
                }
                '3' {
                    $v = Read-Host "  Timeout ms (200-5000)"
                    $n=0; if([int]::TryParse($v,[ref]$n) -and $n -ge 200 -and $n -le 5000){ $script:Config.PingTimeoutMs=$n } else { Write-UiLine "  Valor invalido." Yellow }
                }
                '4' {
                    $v = Read-Host "  Intervalo ms (0-2000)"
                    $n=0; if([int]::TryParse($v,[ref]$n) -and $n -ge 0 -and $n -le 2000){ $script:Config.PingDelayMs=$n } else { Write-UiLine "  Valor invalido." Yellow }
                }
                '5' {
                    Write-UiLine "  Escribe objetivos separados por coma (ej: 192.168.1.1,1.1.1.1,8.8.8.8)" DarkGray
                    $v = Read-Host "  Objetivos"
                    if ($v -and $v.Trim()) {
                        $parts = @($v.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
                        if ($parts.Count -gt 0) { $script:Config.PingTargets = $parts }
                    }
                }
                '6' { $script:Config.PingCount=10; $script:Config.PingDelayMs=200; $script:Config.PingTimeoutMs=1000 }
                '7' { $script:Config.PingCount=30; $script:Config.PingDelayMs=350; $script:Config.PingTimeoutMs=1000 }
                '8' { $script:Config.PingCount=60; $script:Config.PingDelayMs=350; $script:Config.PingTimeoutMs=1000 }
            }
        }
    }

    function Show-AiMenuClassic {
        while ($true) {
            Write-SectionTitle "Configuracion IA (Gemini)"
            Write-UiLine ("  1. IA habilitada en reporte (actual: {0})" -f $(if($script:Config.AiEnabled){'Si'}else{'No'})) White
            Write-UiLine ("  2. Modelo Gemini (actual: {0})" -f $script:Config.AiModel) White
            Write-UiLine ("  3. Ingresar API key para embeber en ESTE reporte (uso personal)" -f "") White
            Write-UiLine ("  4. Quitar key embebida (volver a carga manual en HTML)" -f "") White
            $keyState = if ($script:Config.AiApiKey) { 'Cargada (oculta)' } else { 'No cargada (manual en HTML)' }
            Write-UiLine ("  Estado key      : {0}" -f $keyState) DarkGray
            Write-UiLine "  Nota: por defecto la key se carga manualmente en el HTML. No se lee .env automaticamente." DarkYellow
            Write-UiLine "  0. Volver" DarkGray
            $sel = Read-Host "  Opcion"
            if ($null -eq $sel -or $sel.Trim() -eq '0' -or $sel.Trim() -eq '') { break }
            switch ($sel.Trim()) {
                '1' { $script:Config.AiEnabled = -not $script:Config.AiEnabled }
                '2' {
                    $v = Read-Host "  Modelo (ej: gemini-2.0-flash / gemini-1.5-flash)"
                    if ($v -and $v.Trim()) { $script:Config.AiModel = $v.Trim() }
                }
                '3' {
                    Write-UiLine "  La key se embebira SOLO en el HTML generado (no se guarda en src/bat)." DarkYellow
                    $v = Read-Host "  Pega la API key (vacio = cancelar)"
                    if ($v -and $v.Trim()) {
                        $script:Config.AiApiKey = $v.Trim()
                        $script:Config.AiEmbedKey = $true
                        $script:Config.AiEnabled = $true
                        Write-UiLine "  Key cargada para este reporte." Green
                    }
                }
                '4' {
                    $script:Config.AiApiKey = ''
                    $script:Config.AiEmbedKey = $false
                    Write-UiLine "  Key embebida eliminada. El HTML pedira la key manualmente." Green
                }
            }
        }
    }

    function Show-OutputMenuClassic {
        while ($true) {
            Write-SectionTitle "Opciones de salida"
            Write-UiLine ("  1. Abrir HTML al finalizar (actual: {0})" -f $(if($script:Config.OpenHtml){'Si'}else{'No'})) White
            Write-UiLine ("  2. Exportar JSON junto al HTML (actual: {0})" -f $(if($script:Config.ExportJson){'Si'}else{'No'})) White
            Write-UiLine ("  3. Exportar Markdown junto al HTML (actual: {0})" -f $(if($script:Config.ExportMd){'Si'}else{'No'})) White
            Write-UiLine ("  4. Carpeta de salida (actual: {0})" -f $(if($script:Config.OutputFolder){$script:Config.OutputFolder}else{'Escritorio (auto)'})) White
            Write-UiLine "  0. Volver" DarkGray
            $sel = Read-Host "  Opcion"
            if ($null -eq $sel -or $sel.Trim() -eq '0' -or $sel.Trim() -eq '') { break }
            switch ($sel.Trim()) {
                '1' { $script:Config.OpenHtml = -not $script:Config.OpenHtml }
                '2' { $script:Config.ExportJson = -not $script:Config.ExportJson }
                '3' { $script:Config.ExportMd = -not $script:Config.ExportMd }
                '4' {
                    $v = Read-Host "  Ruta de carpeta (vacio = Escritorio)"
                    if ($null -eq $v -or $v.Trim() -eq '') { $script:Config.OutputFolder='' }
                    elseif (Test-Path -LiteralPath $v.Trim() -PathType Container) { $script:Config.OutputFolder=$v.Trim() }
                    else { Write-UiLine "  La carpeta no existe." Yellow }
                }
            }
        }
    }

    function Initialize-MenuDefaults {
        if (-not $script:MenuDefaultsInitialized) {
            $defaultGateway = Get-DefaultGatewayEarly
            $script:DefaultGateway = $defaultGateway
            $targets = @()
            if ($defaultGateway) { $targets += $defaultGateway }
            $targets += '1.1.1.1'
            $script:Config.PingTargets = $targets
            Set-Profile 'Completo'
            $script:MenuDefaultsInitialized = $true
        }
    }

    function Show-MainMenuClassic {
        Initialize-MenuDefaults

        while ($true) {
            Write-UiBanner
            Show-ConfigSummary
            Write-SectionTitle "Menu principal"
            Write-UiLine "  1. Iniciar diagnostico (perfil actual)" Green
            Write-UiLine "  2. Perfil: Completo (recomendado)" White
            Write-UiLine "  3. Perfil: Esencial (rapido, solo lo importante)" White
            Write-UiLine "  4. Perfil: Rapido" White
            Write-UiLine "  5. Perfil: Solo red" White
            Write-UiLine "  6. Perfil: Solo seguridad" White
            Write-UiLine "  7. Perfil: Solo hardware" White
            Write-UiLine "  8. Personalizar modulos (activar/desactivar)" White
            Write-UiLine "  9. Configurar ping / estabilidad" White
            Write-UiLine " 10. Opciones de salida" White
            Write-UiLine " 11. Configurar IA (Gemini)" White
            Write-UiLine (" 12. Interfaz: TUI / Clasica (actual: {0})" -f $script:Config.UiMode) White
            Write-UiLine "  0. Salir" DarkGray
            Write-UiLine ''
            $choice = Read-Host "  Selecciona una opcion [1]"
            if ($null -eq $choice -or $choice.Trim() -eq '') { $choice = '1' }
            $__result = $null
            $__continue = $false
            switch ($choice.Trim()) {
                '1'  { $__result = $true }
                '2'  { Set-Profile 'Completo'; $picked='Completo' }
                '3'  { Set-Profile 'Esencial'; $picked='Esencial' }
                '4'  { Set-Profile 'Rapido'; $picked='Rapido' }
                '5'  { Set-Profile 'Solo red'; $picked='Solo red' }
                '6'  { Set-Profile 'Solo seguridad'; $picked='Solo seguridad' }
                '7'  { Set-Profile 'Solo hardware'; $picked='Solo hardware' }
                '8'  { Show-ModulesMenu; $__continue = $true }
                '9'  { Show-PingMenu; $__continue = $true }
                '10' { Show-OutputMenu; $__continue = $true }
                '11' { Show-AiMenu; $__continue = $true }
                '12' { Show-UiModeMenuClassic; if ((Get-EffectiveUiMode) -eq 'Tui') { $__result = '__SWITCH_UI__' } else { $__continue = $true } }
                '0'  { $__result = $false }
                default { $__result = $true }
            }
            if ($null -ne $__result) { break }
            if ($__continue) { continue }
            if ($choice.Trim() -in @('2','3','4','5','6','7')) {
                Write-UiLine ''
                Write-UiLine ("  Perfil seleccionado: {0}" -f $script:Config.ProfileName) Cyan
                $go = Read-Host "  Iniciar ahora con este perfil? [S/n]"
                if ($null -eq $go -or $go.Trim() -eq '' -or $go.Trim().ToUpperInvariant() -eq 'S' -or $go.Trim().ToUpperInvariant() -eq 'SI' -or $go.Trim().ToUpperInvariant() -eq 'Y') {
                    $__result = $true
                    break
                }
                continue
            }
        }
        return $__result
    }





    function Show-UiModeMenuClassic {
        while ($true) {
            Write-SectionTitle "Interfaz de usuario"
            $effective = Get-EffectiveUiMode
            Write-UiLine ("  Modo configurado: {0}" -f $script:Config.UiMode) White
            Write-UiLine ("  Modo efectivo   : {0}" -f $effective) Gray
            Write-UiLine '' 
            Write-UiLine "  1. Auto (TUI si es compatible, si no clasica)" White
            Write-UiLine "  2. TUI (forzar interfaz TUI)" White
            Write-UiLine "  3. Clasica (menu actual)" White
            Write-UiLine "  0. Volver" DarkGray
            $sel = Read-Host "  Opcion"
            if ($null -eq $sel -or $sel.Trim() -eq '' -or $sel.Trim() -eq '0') { break }
            $__done = $false
            switch ($sel.Trim()) {
                '1' { Set-UiMode -Mode 'Auto'; Write-UiLine "  Modo: Auto" Green; $__done = $true }
                '2' {
                    Set-UiMode -Mode 'Tui'
                    if ((Get-EffectiveUiMode) -ne 'Tui') {
                        Disable-Tui
                        Write-UiLine "  La TUI no es compatible en esta consola. Se mantiene clasica." Yellow
                    } else {
                        Write-UiLine "  Modo: TUI" Green
                    }
                    $__done = $true
                }
                '3' { Set-UiMode -Mode 'Classic'; Disable-Tui; Write-UiLine "  Modo: Clasica" Green; $__done = $true }
            }
            if ($__done) { break }
        }
    }















