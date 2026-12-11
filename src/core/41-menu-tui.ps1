    # ---------------------------
    # Menus TUI (alternativa a la clasica)
    # ---------------------------

    function Get-UiModeLabel {
        $mode = [string]$script:Config.UiMode
        if (-not $mode) { $mode = 'Auto' }
        $effective = Get-EffectiveUiMode
        if ($mode -eq 'Auto') { return "Auto ($effective)" }
        return $mode
    }

    function Show-ModulesMenuTui {
        $selected = 0
        $mouseOn = Enable-TuiMouse
        try {
            while ($true) {
                $width = Get-TuiWidth
                try { Clear-Host } catch { try { [Console]::Clear() } catch { } }
                Write-TuiBorder -Width $width -Char '=' -Color ([ConsoleColor]::DarkCyan)
                Write-TuiRow -Text ("  PC DIAGNOSTICS  v$($script:Version)  |  Seleccion de modulos") -Width $width -Color ([ConsoleColor]::Cyan)
                Write-TuiBorder -Width $width -Char '-' -Color ([ConsoleColor]::DarkCyan)
                $hint = if ($mouseOn) { '  Click: activar/desactivar   Espacio: toggle   A: todos   N: ninguno   Enter/Esc: volver' } else { '  Espacio: activar/desactivar   A: todos   N: ninguno   Enter/Esc: volver' }
                Write-TuiRow -Text $hint -Width $width -Color ([ConsoleColor]::DarkGray)
                Write-TuiBorder -Width $width -Char '-' -Color ([ConsoleColor]::DarkCyan)
                $itemRows = @()
                for ($i = 0; $i -lt $script:Modules.Count; $i++) {
                    $m = $script:Modules[$i]
                    $mark = if ($m.Enabled) { '[X]' } else { '[ ]' }
                    $prefix = if ($i -eq $selected) { ' > ' } else { '   ' }
                    $label = "{0}{1} {2}" -f $prefix, $mark, $m.Name
                    $rowY = -1; try { $rowY = [Console]::CursorTop } catch { $rowY = -1 }
                    $itemRows += $rowY
                    $color = if ($m.Enabled) { [ConsoleColor]::White } else { [ConsoleColor]::DarkGray }
                    if ($i -eq $selected) { $color = [ConsoleColor]::Cyan }
                    Write-TuiRow -Text ("  $label") -Width $width -Color $color
                }
                Write-TuiBorder -Width $width -Char '-' -Color ([ConsoleColor]::DarkCyan)
                $enabledCount = @($script:Modules | Where-Object { $_.Enabled }).Count
                Write-TuiRow -Text ("  Activos: $enabledCount / $($script:Modules.Count)   Perfil: $($script:Config.ProfileName)") -Width $width -Color ([ConsoleColor]::Gray)
                Write-TuiBorder -Width $width -Char '=' -Color ([ConsoleColor]::DarkCyan)

                $ev = Read-TuiInputEvent
                if ($null -eq $ev -or $ev.Kind -eq 'None') { continue }
                $__done = $false
                if ($ev.Kind -eq 'Key') {
                    switch ([string]$ev.Key) {
                        'UpArrow'   { if ($selected -gt 0) { $selected-- } else { $selected = $script:Modules.Count - 1 } }
                        'DownArrow' { if ($selected -lt ($script:Modules.Count - 1)) { $selected++ } else { $selected = 0 } }
                        'Spacebar'  { $script:Modules[$selected].Enabled = -not $script:Modules[$selected].Enabled; $script:Config.ProfileName = 'Personalizado' }
                        'Enter'     { $__done = $true }
                        'Escape'    { $__done = $true }
                        default {
                            $ch = [string]$ev.Char
                            if ($ch) {
                                $u = $ch.ToUpperInvariant()
                                if ($u -eq 'A') { foreach($m in $script:Modules){ $m.Enabled = $true }; $script:Config.ProfileName='Personalizado' }
                                elseif ($u -eq 'N') { foreach($m in $script:Modules){ $m.Enabled = $false }; $script:Config.ProfileName='Personalizado' }
                            }
                        }
                    }
                } elseif ($ev.Kind -eq 'Mouse') {
                    if ($ev.Wheel -gt 0) {
                        if ($selected -gt 0) { $selected-- } else { $selected = $script:Modules.Count - 1 }
                    } elseif ($ev.Wheel -lt 0) {
                        if ($selected -lt ($script:Modules.Count - 1)) { $selected++ } else { $selected = 0 }
                    } elseif ($ev.Click) {
                        $clickedIndex = -1
                        for ($j = 0; $j -lt $itemRows.Count; $j++) {
                            if ([int]$itemRows[$j] -eq [int]$ev.MouseY) { $clickedIndex = $j; break }
                        }
                        if ($clickedIndex -ge 0) {
                            $selected = $clickedIndex
                            $script:Modules[$selected].Enabled = -not $script:Modules[$selected].Enabled
                            $script:Config.ProfileName = 'Personalizado'
                        }
                    }
                }
                if ($__done) { break }
            }
        } finally {
            if ($mouseOn) { Disable-TuiMouse }
        }
    }
    function Show-PingMenuTui {
        while ($true) {
            $targets = ($script:Config.PingTargets -join ', ')
            $items = @(
                [pscustomobject]@{ Label = "Activar/Desactivar ping (actual: $(if($script:Config.PingEnabled){'ACTIVO'}else{'DESACTIVADO'}))"; Value='toggle' }
                [pscustomobject]@{ Label = "Paquetes por objetivo (actual: $($script:Config.PingCount))"; Value='count' }
                [pscustomobject]@{ Label = "Timeout por ping ms (actual: $($script:Config.PingTimeoutMs))"; Value='timeout' }
                [pscustomobject]@{ Label = "Intervalo entre pings ms (actual: $($script:Config.PingDelayMs))"; Value='delay' }
                [pscustomobject]@{ Label = "Objetivos (actual: $targets)"; Value='targets' }
                [pscustomobject]@{ Label = "Preset rapido (10 paquetes, 200ms)"; Value='pfast' }
                [pscustomobject]@{ Label = "Preset normal (30 paquetes, 350ms)"; Value='pnormal' }
                [pscustomobject]@{ Label = "Preset exhaustivo (60 paquetes, 350ms)"; Value='pfull' }
                [pscustomobject]@{ Label = "Volver"; Value='__BACK__'; Color=[ConsoleColor]::DarkGray }
            )
            $choice = Invoke-TuiMenu -Title 'Configuracion de ping / estabilidad' -InfoLines @(
                "Perfil: $($script:Config.ProfileName)",
                "Duracion aproximada por objetivo: ~$( [Math]::Round((($script:Config.PingCount * ($script:Config.PingTimeoutMs + $script:Config.PingDelayMs)) / 1000.0), 0) )s"
            ) -Items $items -DefaultIndex 0
            if ($null -eq $choice -or $choice -eq '__BACK__') { return }
            $__back = $false
            switch ($choice) {
                'toggle'  { $script:Config.PingEnabled = -not $script:Config.PingEnabled }
                'count'   {
                    $v = Invoke-TuiPrompt -Title 'Ping' -Prompt 'Numero de paquetes (5-200)' -Default ([string]$script:Config.PingCount)
                    $n=0; if([int]::TryParse($v,[ref]$n) -and $n -ge 5 -and $n -le 200){ $script:Config.PingCount=$n } else { Invoke-TuiPause 'Valor invalido.' }
                }
                'timeout' {
                    $v = Invoke-TuiPrompt -Title 'Ping' -Prompt 'Timeout ms (200-5000)' -Default ([string]$script:Config.PingTimeoutMs)
                    $n=0; if([int]::TryParse($v,[ref]$n) -and $n -ge 200 -and $n -le 5000){ $script:Config.PingTimeoutMs=$n } else { Invoke-TuiPause 'Valor invalido.' }
                }
                'delay'   {
                    $v = Invoke-TuiPrompt -Title 'Ping' -Prompt 'Intervalo ms (0-2000)' -Default ([string]$script:Config.PingDelayMs)
                    $n=0; if([int]::TryParse($v,[ref]$n) -and $n -ge 0 -and $n -le 2000){ $script:Config.PingDelayMs=$n } else { Invoke-TuiPause 'Valor invalido.' }
                }
                'targets' {
                    $v = Invoke-TuiPrompt -Title 'Ping' -Prompt 'Objetivos separados por coma (ej: 192.168.1.1,1.1.1.1)' -Default $targets
                    if ($v -and $v.Trim()) {
                        $parts = @($v.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
                        if ($parts.Count -gt 0) { $script:Config.PingTargets = $parts }
                    }
                }
                'pfast'   { $script:Config.PingCount=10; $script:Config.PingDelayMs=200; $script:Config.PingTimeoutMs=1000 }
                'pnormal' { $script:Config.PingCount=30; $script:Config.PingDelayMs=350; $script:Config.PingTimeoutMs=1000 }
                'pfull'   { $script:Config.PingCount=60; $script:Config.PingDelayMs=350; $script:Config.PingTimeoutMs=1000 }
            }
            if ($__back) { break }
        }
    }

    function Show-OutputMenuTui {
        while ($true) {
            $items = @(
                [pscustomobject]@{ Label = "Abrir HTML al finalizar (actual: $(if($script:Config.OpenHtml){'Si'}else{'No'}))"; Value='open' }
                [pscustomobject]@{ Label = "Exportar JSON junto al HTML (actual: $(if($script:Config.ExportJson){'Si'}else{'No'}))"; Value='json' }
                [pscustomobject]@{ Label = "Exportar Markdown junto al HTML (actual: $(if($script:Config.ExportMd){'Si'}else{'No'}))"; Value='md' }
                [pscustomobject]@{ Label = "Carpeta de salida (actual: $(if($script:Config.OutputFolder){$script:Config.OutputFolder}else{'Escritorio (auto)'}))"; Value='folder' }
                [pscustomobject]@{ Label = "Volver"; Value='__BACK__'; Color=[ConsoleColor]::DarkGray }
            )
            $choice = Invoke-TuiMenu -Title 'Opciones de salida' -InfoLines @("Perfil: $($script:Config.ProfileName)") -Items $items
            if ($null -eq $choice -or $choice -eq '__BACK__') { return }
            $__back = $false
            switch ($choice) {
                'open'   { $script:Config.OpenHtml = -not $script:Config.OpenHtml }
                'json'   { $script:Config.ExportJson = -not $script:Config.ExportJson }
                'md'     { $script:Config.ExportMd = -not $script:Config.ExportMd }
                'folder' {
                    $v = Invoke-TuiPrompt -Title 'Salida' -Prompt 'Ruta de carpeta (vacio = Escritorio)' -Default $script:Config.OutputFolder
                    if ($null -eq $v -or $v.Trim() -eq '') { $script:Config.OutputFolder='' }
                    elseif (Test-Path -LiteralPath $v.Trim() -PathType Container) { $script:Config.OutputFolder=$v.Trim() }
                    else { Invoke-TuiPause 'La carpeta no existe.' }
                }
            }
            if ($__back) { break }
        }
    }

    function Show-AiMenuTui {
        while ($true) {
            $keyState = if ($script:Config.AiApiKey) { 'Cargada (oculta)' } else { 'No cargada (manual en HTML)' }
            $items = @(
                [pscustomobject]@{ Label = "IA habilitada en reporte (actual: $(if($script:Config.AiEnabled){'Si'}else{'No'}))"; Value='toggle' }
                [pscustomobject]@{ Label = "Modelo Gemini (actual: $($script:Config.AiModel))"; Value='model' }
                [pscustomobject]@{ Label = "Ingresar API key para embeber en ESTE reporte (uso personal)"; Value='setkey' }
                [pscustomobject]@{ Label = "Quitar key embebida (volver a carga manual en HTML)"; Value='clearkey' }
                [pscustomobject]@{ Label = "Volver"; Value='__BACK__'; Color=[ConsoleColor]::DarkGray }
            )
            $choice = Invoke-TuiMenu -Title 'Configuracion IA (Gemini)' -InfoLines @(
                "Estado key: $keyState",
                "Por defecto la key se carga manualmente en el HTML. No se lee .env automaticamente."
            ) -Items $items
            if ($null -eq $choice -or $choice -eq '__BACK__') { return }
            $__back = $false
            switch ($choice) {
                'toggle'   { $script:Config.AiEnabled = -not $script:Config.AiEnabled }
                'model'    {
                    $v = Invoke-TuiPrompt -Title 'IA' -Prompt 'Modelo (ej: gemini-2.0-flash / gemini-1.5-flash)' -Default $script:Config.AiModel
                    if ($v -and $v.Trim()) { $script:Config.AiModel = $v.Trim() }
                }
                'setkey'   {
                    $v = Invoke-TuiPrompt -Title 'IA' -Prompt 'Pega la API key (vacio = cancelar). Se embebe SOLO en este HTML' -Default ''
                    if ($v -and $v.Trim()) {
                        $script:Config.AiApiKey = $v.Trim()
                        $script:Config.AiEmbedKey = $true
                        $script:Config.AiEnabled = $true
                        Invoke-TuiPause 'Key cargada para este reporte.'
                    }
                }
                'clearkey' {
                    $script:Config.AiApiKey = ''
                    $script:Config.AiEmbedKey = $false
                    Invoke-TuiPause 'Key embebida eliminada. El HTML pedira la key manualmente.'
                }
            }
            if ($__back) { break }
        }
    }

    function Show-MainMenuTui {
        $selected = 0
        $mouseOn = Enable-TuiMouse
        try {
            while ($true) {
                $enabled = @($script:Modules | Where-Object { $_.Enabled })
                $disabled = @($script:Modules | Where-Object { -not $_.Enabled })
                $targets = ($script:Config.PingTargets -join ', ')
                $aiStatus = if (-not $script:Config.AiEnabled) { 'Desactivada' } elseif ($script:Config.AiEmbedKey -and $script:Config.AiApiKey) { 'Embebida (solo HTML)' } else { 'Manual en HTML' }
                $items = @(
                    [pscustomobject]@{ Label = "Iniciar diagnostico (perfil actual)"; Value='run'; Color=[ConsoleColor]::Green }
                    [pscustomobject]@{ Label = "Perfil: Completo (recomendado)"; Value='p_full' }
                    [pscustomobject]@{ Label = "Perfil: Esencial (rapido, solo lo importante)"; Value='p_ess' }
                    [pscustomobject]@{ Label = "Perfil: Rapido"; Value='p_fast' }
                    [pscustomobject]@{ Label = "Perfil: Solo red"; Value='p_net' }
                    [pscustomobject]@{ Label = "Perfil: Solo seguridad"; Value='p_sec' }
                    [pscustomobject]@{ Label = "Perfil: Solo hardware"; Value='p_hw' }
                    [pscustomobject]@{ Label = "Personalizar modulos (activos: $($enabled.Count)/$($script:Modules.Count))"; Value='modules' }
                    [pscustomobject]@{ Label = "Configurar ping / estabilidad"; Value='ping' }
                    [pscustomobject]@{ Label = "Opciones de salida"; Value='output' }
                    [pscustomobject]@{ Label = "Configurar IA (Gemini)"; Value='ai' }
                    [pscustomobject]@{ Label = "Interfaz: $(Get-UiModeLabel) (cambiar)"; Value='uimode' }
                    [pscustomobject]@{ Label = "Salir"; Value='exit'; Color=[ConsoleColor]::DarkGray }
                )
                if ($selected -lt 0) { $selected = 0 }
                if ($selected -ge $items.Count) { $selected = $items.Count - 1 }

                $width = [Math]::Max(60, (Get-TuiWidth) - 1) # evitar wrap en ultima columna
                $leftW = [Math]::Max(38, [Math]::Min(56, [int]($width * 0.52)))
                $rightW = $width - $leftW - 7
                if ($rightW -lt 18) {
                    $leftW = [Math]::Max(28, $width - 25)
                    $rightW = [Math]::Max(10, $width - $leftW - 7)
                }

                $rightLines = @()
                $rightColors = @()
                $rightLines += "QUE INCLUIRA EL REPORTE"; $rightColors += [ConsoleColor]::Green
                foreach ($m in $enabled) { $tag = if ($m.Time -eq 'lento' -and $m.Name -notmatch '\[LENTO\]') { " [LENTO]" } elseif ($m.Time -eq 'variable') { " [var]" } else { "" }; $rightLines += ("[X] " + $m.Name + $tag); $rightColors += [ConsoleColor]::Gray }
                $rightLines += ""; $rightColors += [ConsoleColor]::DarkGray
                $rightLines += "NO INCLUIDO (omitido)"; $rightColors += [ConsoleColor]::Yellow
                if ($disabled.Count -eq 0) {
                    $rightLines += "(ninguno)"; $rightColors += [ConsoleColor]::DarkGray
                } else {
                    foreach ($m in $disabled) { $tag = if ($m.Time -eq 'lento' -and $m.Name -notmatch '\[LENTO\]') { " [LENTO]" } elseif ($m.Time -eq 'variable') { " [var]" } else { "" }; $rightLines += ("[ ] " + $m.Name + $tag); $rightColors += [ConsoleColor]::DarkYellow }
                }
                $rightLines += ""; $rightColors += [ConsoleColor]::DarkGray
                $rightLines += "Perfil: $($script:Config.ProfileName)"; $rightColors += [ConsoleColor]::Cyan
                $rightLines += "Ping: $(if($script:Config.PingEnabled){"$($script:Config.PingCount) pkts"}else{'OFF'})"; $rightColors += [ConsoleColor]::DarkGray

                try { Clear-Host } catch { try { [Console]::Clear() } catch { } }
                Write-TuiBorder -Width $width -Char '=' -Color ([ConsoleColor]::DarkCyan)
                Write-TuiRow -Text ("  PC DIAGNOSTICS  v$($script:Version)  |  Menu principal") -Width $width -Color ([ConsoleColor]::Cyan)
                Write-TuiBorder -Width $width -Char '-' -Color ([ConsoleColor]::DarkCyan)
                $info = @(
                    "Equipo: $($script:HostName)   Usuario: $($script:UserName)",
                    "Perfil: $($script:Config.ProfileName)   Modulos: $($enabled.Count)/$($script:Modules.Count)   IA: $aiStatus",
                    "Salida: $(if($script:Config.OutputFolder){$script:Config.OutputFolder}else{'Escritorio (auto)'})   Ping: $(if($script:Config.PingEnabled){"$($script:Config.PingCount) pkts -> $targets"}else{'OFF'})"
                )
                foreach ($line in $info) { Write-TuiRow -Text ("  $line") -Width $width -Color ([ConsoleColor]::Gray) }
                Write-TuiBorder -Width $width -Char '-' -Color ([ConsoleColor]::DarkCyan)

                $totalRows = [Math]::Max($items.Count, $rightLines.Count)
                $itemRows = @()
                for ($i = 0; $i -lt $totalRows; $i++) {
                    $leftText = ''
                    $leftColor = [ConsoleColor]::Gray
                    $leftSelected = $false
                    $rowY = -1
                    if ($i -lt $items.Count) {
                        $prefix = if ($i -eq $selected) { ' > ' } else { '   ' }
                        $leftText = "$prefix$($items[$i].Label)"
                        $leftColor = if ($items[$i].Color) { [ConsoleColor]$items[$i].Color } else { [ConsoleColor]::Gray }
                        if ($i -eq $selected) { $leftSelected = $true }
                    } else {
                        $leftText = ''
                    }

                    $rightText = if ($i -lt $rightLines.Count) { [string]$rightLines[$i] } else { '' }
                    $rightColor = if ($i -lt $rightColors.Count) { [ConsoleColor]$rightColors[$i] } else { [ConsoleColor]::DarkGray }

                    $l = $leftText
                    if ($l.Length -gt ($leftW - 1)) { $l = $l.Substring(0, [Math]::Max(0, $leftW - 4)) + '...' }
                    $lPad = [Math]::Max(0, $leftW - $l.Length)
                    $r = $rightText
                    if ($r.Length -gt ($rightW - 1)) { $r = $r.Substring(0, [Math]::Max(0, $rightW - 4)) + '...' }
                    $rPad = [Math]::Max(0, $rightW - $r.Length)

                    try { $rowY = [Console]::CursorTop } catch { $rowY = -1 }
                    $itemRows += $rowY

                    try {
                        [Console]::Write('| ')
                        $oldFg = [Console]::ForegroundColor; $oldBg = [Console]::BackgroundColor
                        if ($leftSelected) {
                            [Console]::ForegroundColor = [ConsoleColor]::Black
                            [Console]::BackgroundColor = [ConsoleColor]::Cyan
                        } else {
                            [Console]::ForegroundColor = $leftColor
                            [Console]::BackgroundColor = $oldBg
                        }
                        [Console]::Write($l + (' ' * $lPad))
                        [Console]::ForegroundColor = $oldFg; [Console]::BackgroundColor = $oldBg
                        [Console]::Write(' | ')
                        [Console]::ForegroundColor = $rightColor
                        [Console]::Write($r + (' ' * $rPad))
                        [Console]::ForegroundColor = $oldFg
                        [Console]::WriteLine(' |')
                    } catch {
                        Write-UiLine ("  " + $l + "  |  " + $r) Gray
                    }
                }

                Write-TuiBorder -Width $width -Char '-' -Color ([ConsoleColor]::DarkCyan)
                $helpText = if ($mouseOn) { 'Flechas/Wheel mover  Enter/Click seleccionar  Esc salir  (panel derecho = que incluye/omite el reporte)' } else { 'Flechas mover  Enter seleccionar  Esc salir  (panel derecho = que incluye/omite el reporte)' }
                Write-TuiRow -Text ("  $helpText") -Width $width -Color ([ConsoleColor]::DarkGray)
                Write-TuiBorder -Width $width -Char '=' -Color ([ConsoleColor]::DarkCyan)

                $ev = Read-TuiInputEvent
                if ($null -eq $ev -or $ev.Kind -eq 'None') { continue }

                $__picked = $null
                if ($ev.Kind -eq 'Key') {
                    switch ([string]$ev.Key) {
                        'UpArrow'   { if ($selected -gt 0) { $selected-- } else { $selected = $items.Count - 1 } }
                        'DownArrow' { if ($selected -lt ($items.Count - 1)) { $selected++ } else { $selected = 0 } }
                        'Home'      { $selected = 0 }
                        'End'       { $selected = $items.Count - 1 }
                        'Enter'     { $__picked = $items[$selected].Value }
                        'Escape'    { $__picked = 'exit' }
                        default { }
                    }
                } elseif ($ev.Kind -eq 'Mouse') {
                    if ($ev.Wheel -gt 0) {
                        if ($selected -gt 0) { $selected-- } else { $selected = $items.Count - 1 }
                    } elseif ($ev.Wheel -lt 0) {
                        if ($selected -lt ($items.Count - 1)) { $selected++ } else { $selected = 0 }
                    } elseif ($ev.Click) {
                        $clickedIndex = -1
                        for ($j = 0; $j -lt $items.Count -and $j -lt $itemRows.Count; $j++) {
                            if ([int]$itemRows[$j] -eq [int]$ev.MouseY) { $clickedIndex = $j; break }
                        }
                        if ($clickedIndex -ge 0) {
                            $selected = $clickedIndex
                            $__picked = $items[$selected].Value
                        }
                    }
                }

                if ($null -ne $__picked) {
                    $choice = $__picked
                    if ($choice -eq 'exit' -or $choice -eq '__BACK__') { return $false }
                    $__result = $null
                    switch ($choice) {
                        'run'     { $__result = $true }
                        'p_full'  { Set-Profile 'Completo'; if (Confirm-TuiStartProfile) { $__result = $true } }
                        'p_ess'   { Set-Profile 'Esencial'; if (Confirm-TuiStartProfile) { $__result = $true } }
                        'p_fast'  { Set-Profile 'Rapido'; if (Confirm-TuiStartProfile) { $__result = $true } }
                        'p_net'   { Set-Profile 'Solo red'; if (Confirm-TuiStartProfile) { $__result = $true } }
                        'p_sec'   { Set-Profile 'Solo seguridad'; if (Confirm-TuiStartProfile) { $__result = $true } }
                        'p_hw'    { Set-Profile 'Solo hardware'; if (Confirm-TuiStartProfile) { $__result = $true } }
                        'modules' { Show-ModulesMenuTui }
                        'ping'    { Show-PingMenuTui }
                        'output'  { Show-OutputMenuTui }
                        'ai'      { Show-AiMenuTui }
                        'uimode'  {
                            Show-UiModeMenuTui
                            if ((Get-EffectiveUiMode) -ne 'Tui') { Disable-Tui; $__result = '__SWITCH_UI__' }
                        }
                    }
                    if ($null -ne $__result) { return $__result }
                }
            }
        } finally {
            if ($mouseOn) { Disable-TuiMouse }
        }
    }
    function Confirm-TuiStartProfile {
        $items = @(
            [pscustomobject]@{ Label = "Iniciar ahora con perfil '$($script:Config.ProfileName)'"; Value='yes'; Color=[ConsoleColor]::Green }
            [pscustomobject]@{ Label = "Volver al menu (no iniciar)"; Value='no' }
        )
        $r = Invoke-TuiMenu -Title 'Perfil seleccionado' -InfoLines @("Perfil activo: $($script:Config.ProfileName)") -Items $items -DefaultIndex 0
        return ($r -eq 'yes')
    }

    function Show-UiModeMenuTui {
        $items = @(
            [pscustomobject]@{ Label = "Auto (TUI si es compatible, si no clasica)"; Value='Auto' }
            [pscustomobject]@{ Label = "TUI (forzar interfaz TUI)"; Value='Tui' }
            [pscustomobject]@{ Label = "Clasica (menu actual con Read-Host)"; Value='Classic' }
            [pscustomobject]@{ Label = "Volver"; Value='__BACK__'; Color=[ConsoleColor]::DarkGray }
        )
        $choice = Invoke-TuiMenu -Title 'Interfaz' -InfoLines @(
            "Modo actual: $(Get-UiModeLabel)",
            "Si TUI no es compatible, se usa clasica automaticamente."
        ) -Items $items
        if ($null -eq $choice -or $choice -eq '__BACK__') { return }
        Set-UiMode -Mode $choice
        if ((Get-EffectiveUiMode) -eq 'Classic' -and $choice -ne 'Classic') {
            Disable-Tui
            Invoke-TuiPause "La TUI no es compatible en esta consola. Se usara la interfaz clasica."
        }
    }

    function Show-PostRunMenuTui {
        param([object]$Score, [string[]]$SkippedModules)
        while ($true) {
            $items = @(
                [pscustomobject]@{ Label = "Abrir reporte HTML"; Value='open' }
                [pscustomobject]@{ Label = "Abrir carpeta del reporte"; Value='folder' }
                [pscustomobject]@{ Label = "Exportar JSON ahora"; Value='json' }
                [pscustomobject]@{ Label = "Exportar Markdown ahora"; Value='md' }
                [pscustomobject]@{ Label = "Ejecutar otro diagnostico (volver al menu)"; Value='rerun'; Color=[ConsoleColor]::Green }
                [pscustomobject]@{ Label = "Salir"; Value='exit'; Color=[ConsoleColor]::DarkGray }
            )
            $info = @(
                "Reporte: $($script:OutHtml)",
                "Score: $($Score.Score)/100 ($($Score.Label))   Alertas: $(@($script:Alerts | Where-Object { $_.Severity -eq 'HIGH' }).Count) HIGH / $(@($script:Alerts | Where-Object { $_.Severity -eq 'MEDIUM' }).Count) MEDIUM / $(@($script:Alerts | Where-Object { $_.Severity -eq 'LOW' }).Count) LOW"
            )
            $choice = Invoke-TuiMenu -Title 'Diagnostico finalizado' -InfoLines $info -Items $items
            if ($null -eq $choice -or $choice -eq 'exit' -or $choice -eq '__BACK__') { return 0 }
            $__result = $null
            switch ($choice) {
                'open' {
                    try { Start-Process $script:OutHtml | Out-Null } catch { Invoke-TuiPause "No se pudo abrir el reporte: $($_.Exception.Message)" }
                }
                'folder' {
                    try { Start-Process explorer.exe "/select,`"$($script:OutHtml)`"" | Out-Null } catch { Invoke-TuiPause "No se pudo abrir la carpeta: $($_.Exception.Message)" }
                }
                'json' {
                    try {
                        $jsonObj = Build-JsonReport -Score $Score -SkippedModules $SkippedModules
                        $json = $jsonObj | ConvertTo-Json -Depth 8
                        [System.IO.File]::WriteAllText($script:OutJson, $json, [System.Text.UTF8Encoding]::new($false))
                        Invoke-TuiPause "JSON exportado: $($script:OutJson)"
                    } catch { Invoke-TuiPause "Error exportando JSON: $($_.Exception.Message)" }
                }
                'md' {
                    try {
                        $mdOut = Build-MarkdownReport -Score $Score -SkippedModules $SkippedModules
                        [System.IO.File]::WriteAllText($script:OutMd, $mdOut, [System.Text.UTF8Encoding]::new($false))
                        Invoke-TuiPause "Markdown exportado: $($script:OutMd)"
                    } catch { Invoke-TuiPause "Error exportando MD: $($_.Exception.Message)" }
                }
                'rerun' {
                    $script:Alerts.Clear()
                    $script:Recommendations.Clear()
                    $script:StepResults.Clear()
                    $script:StartTime = Get-Date
                    $__result = 2
                }
            }
            if ($null -ne $__result) { break }
        }
        return $__result
    }

    # ---------------------------
    # Dispatchers (mantienen ambas opciones)
    # ---------------------------
    function Show-ModulesMenu {
        if ((Get-EffectiveUiMode) -eq 'Tui') {
            try { return Show-ModulesMenuTui } catch { Disable-Tui; Write-UiLine "  TUI no disponible, usando menu clasico..." DarkYellow; Write-UiLine ("  Motivo: {0}" -f (Short-Text $_.Exception.Message 120)) DarkGray }
        }
        return Show-ModulesMenuClassic
    }

    function Show-PingMenu {
        if ((Get-EffectiveUiMode) -eq 'Tui') {
            try { return Show-PingMenuTui } catch { Disable-Tui; Write-UiLine "  TUI no disponible, usando menu clasico..." DarkYellow; Write-UiLine ("  Motivo: {0}" -f (Short-Text $_.Exception.Message 120)) DarkGray }
        }
        return Show-PingMenuClassic
    }

    function Show-OutputMenu {
        if ((Get-EffectiveUiMode) -eq 'Tui') {
            try { return Show-OutputMenuTui } catch { Disable-Tui; Write-UiLine "  TUI no disponible, usando menu clasico..." DarkYellow; Write-UiLine ("  Motivo: {0}" -f (Short-Text $_.Exception.Message 120)) DarkGray }
        }
        return Show-OutputMenuClassic
    }

    function Show-AiMenu {
        if ((Get-EffectiveUiMode) -eq 'Tui') {
            try { return Show-AiMenuTui } catch { Disable-Tui; Write-UiLine "  TUI no disponible, usando menu clasico..." DarkYellow; Write-UiLine ("  Motivo: {0}" -f (Short-Text $_.Exception.Message 120)) DarkGray }
        }
        return Show-AiMenuClassic
    }

    function Show-MainMenu {
        # Inicializar UI/TUI si aun no se hizo (Show-MainMenu se llama despues de Initialize-Ui en Invoke-Main, pero por seguridad)
        if (-not $script:Ui) { Initialize-Ui }
        Initialize-MenuDefaults
        while ($true) {
            $mode = Get-EffectiveUiMode
            if ($mode -eq 'Tui') {
                try {
                    $r = Show-MainMenuTui
                } catch {
                    Disable-Tui
                    Write-UiLine "  TUI no disponible, usando menu clasico..." DarkYellow; Write-UiLine ("  Motivo: {0}" -f (Short-Text $_.Exception.Message 120)) DarkGray
                    $r = Show-MainMenuClassic
                }
            } else {
                $r = Show-MainMenuClassic
            }
            if ($r -is [string] -and $r -eq '__SWITCH_UI__') { continue }
            return $r
        }
    }










