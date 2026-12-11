    # ---------------------------
    # TUI ligera (opcional) + fallback clasico
    # ---------------------------
    $script:Tui = [pscustomobject]@{
        Supported = $false
        Active    = $false
        LastError = ''
    }

    function Test-TuiSupported {
        try {
            if (-not $Host -or $Host.Name -ne 'ConsoleHost') { return $false }
            if (-not $Host.UI -or -not $Host.UI.RawUI) { return $false }
            $raw = $Host.UI.RawUI
            $null = $raw.WindowSize.Width
            $null = $raw.WindowSize.Height
            $null = $raw.CursorPosition
            # Verificar lectura de tecla (puede fallar en sesiones no interactivas/redirigidas)
            if ([Console]::IsInputRedirected) { return $false }
            if ([Console]::IsOutputRedirected) { return $false }
            return $true
        } catch {
            return $false
        }
    }

    function Get-EffectiveUiMode {
        $mode = [string]$script:Config.UiMode
        if (-not $mode) { $mode = 'Auto' }
        switch ($mode.ToLowerInvariant()) {
            'classic' { return 'Classic' }
            'tui' {
                if (Test-TuiSupported) { return 'Tui' }
                return 'Classic'
            }
            default {
                if (Test-TuiSupported) { return 'Tui' }
                return 'Classic'
            }
        }
    }

    function Set-UiMode([string]$Mode) {
        $script:Config.UiMode = $Mode
        $script:Ui.UseTui = ((Get-EffectiveUiMode) -eq 'Tui')
    }

    function Enable-Tui {
        $script:Tui.Supported = Test-TuiSupported
        $script:Ui.UseTui = ((Get-EffectiveUiMode) -eq 'Tui')
        $script:Tui.Active = $script:Ui.UseTui
        if ($script:Ui.UseTui) {
            try { [Console]::CursorVisible = $false } catch { }
        }
    }

    function Disable-Tui {
        $script:Ui.UseTui = $false
        $script:Tui.Active = $false
        try { [Console]::CursorVisible = $true } catch { }
    }

    function Get-TuiWidth {
        $w = 100
        try { $w = [int][Console]::WindowWidth } catch { $w = 100 }
        if ($w -lt 60) { $w = 60 }
        if ($w -gt 120) { $w = 120 }
        return $w
    }

    function Write-TuiLine([string]$Text='', [ConsoleColor]$Color=[ConsoleColor]::Gray) {
        Write-Host $Text -ForegroundColor $Color
    }

    function Write-TuiBorder([int]$Width, [string]$Char='-', [ConsoleColor]$Color=[ConsoleColor]::DarkCyan) {
        Write-TuiLine ('+' + ($Char * [Math]::Max(2, $Width - 2)) + '+') $Color
    }

    function Write-TuiRow([string]$Text, [int]$Width, [ConsoleColor]$Color=[ConsoleColor]::Gray) {
        $inner = [Math]::Max(2, $Width - 4)
        $t = [string]$Text
        if ($t.Length -gt $inner) { $t = $t.Substring(0, $inner - 3) + '...' }
        $pad = $inner - $t.Length
        if ($pad -lt 0) { $pad = 0 }
        Write-TuiLine ("| " + $t + (' ' * $pad) + " |") $Color
    }

    function Read-TuiKey {
        try {
            return [Console]::ReadKey($true)
        } catch {
            $script:Tui.LastError = $_.Exception.Message
            return $null
        }
    }

    function Invoke-TuiMenu {
        param(
            [string]$Title,
            [string[]]$InfoLines = @(),
            [object[]]$Items = @(),
            [int]$DefaultIndex = 0,
            [string]$Help = 'Flechas mover  Enter seleccionar  Esc volver'
        )
        $selected = $DefaultIndex
        if ($selected -lt 0) { $selected = 0 }
        if ($selected -ge $Items.Count) { $selected = [Math]::Max(0, $Items.Count - 1) }

        while ($true) {
            $width = Get-TuiWidth
            try { Clear-Host } catch { try { [Console]::Clear() } catch { } }
            Write-TuiBorder -Width $width -Char '=' -Color ([ConsoleColor]::DarkCyan)
            Write-TuiRow -Text ("  PC DIAGNOSTICS  v$($script:Version)  |  $Title") -Width $width -Color ([ConsoleColor]::Cyan)
            Write-TuiBorder -Width $width -Char '-' -Color ([ConsoleColor]::DarkCyan)
            foreach ($line in $InfoLines) {
                Write-TuiRow -Text ("  $line") -Width $width -Color ([ConsoleColor]::Gray)
            }
            if ($InfoLines.Count -gt 0) {
                Write-TuiBorder -Width $width -Char '-' -Color ([ConsoleColor]::DarkCyan)
            }

            for ($i = 0; $i -lt $Items.Count; $i++) {
                $item = $Items[$i]
                $label = [string]$item.Label
                $prefix = if ($i -eq $selected) { '> ' } else { '  ' }
                $color = [ConsoleColor]::Gray
                if ($item.Color) { $color = [ConsoleColor]$item.Color }
                if ($i -eq $selected) { $color = [ConsoleColor]::Cyan }
                Write-TuiRow -Text ("  $prefix$label") -Width $width -Color $color
            }

            Write-TuiBorder -Width $width -Char '-' -Color ([ConsoleColor]::DarkCyan)
            Write-TuiRow -Text ("  $Help") -Width $width -Color ([ConsoleColor]::DarkGray)
            Write-TuiBorder -Width $width -Char '=' -Color ([ConsoleColor]::DarkCyan)

            $key = Read-TuiKey
            if ($null -eq $key) { throw "No se pudo leer tecla de consola: $($script:Tui.LastError)" }
            switch ($key.Key) {
                'UpArrow'   { if ($selected -gt 0) { $selected-- } else { $selected = $Items.Count - 1 } }
                'DownArrow' { if ($selected -lt ($Items.Count - 1)) { $selected++ } else { $selected = 0 } }
                'Home'      { $selected = 0 }
                'End'       { $selected = [Math]::Max(0, $Items.Count - 1) }
                'Enter'     { return $Items[$selected].Value }
                'Escape'    { return '__BACK__' }
                default {
                    # permitir seleccionar por numero rapido si el item tiene Hotkey
                    $ch = [string]$key.KeyChar
                    if ($ch) {
                        $ch = $ch.ToUpperInvariant()
                        for ($j = 0; $j -lt $Items.Count; $j++) {
                            if ($Items[$j].Hotkey -and ([string]$Items[$j].Hotkey).ToUpperInvariant() -eq $ch) {
                                return $Items[$j].Value
                            }
                        }
                    }
                }
            }
        }
    }

    function Invoke-TuiPause([string]$Message='Presiona una tecla para continuar...') {
        Write-Host ''
        Write-Host ("  $Message") -ForegroundColor DarkGray
        try {
            $k = Read-TuiKey
            if ($null -eq $k) { throw 'readkey-null' }
        } catch {
            try { [Console]::CursorVisible = $true } catch { }
            Read-Host '  (Enter para continuar)' | Out-Null
        }
    }

    function Invoke-TuiPrompt([string]$Title, [string]$Prompt, [string]$Default='') {
        $width = Get-TuiWidth
        try { Clear-Host } catch { try { [Console]::Clear() } catch { } }
        Write-TuiBorder -Width $width -Char '=' -Color ([ConsoleColor]::DarkCyan)
        Write-TuiRow -Text ("  PC DIAGNOSTICS  v$($script:Version)  |  $Title") -Width $width -Color ([ConsoleColor]::Cyan)
        Write-TuiBorder -Width $width -Char '-' -Color ([ConsoleColor]::DarkCyan)
        Write-TuiRow -Text ("  $Prompt") -Width $width -Color ([ConsoleColor]::Gray)
        if ($Default -ne '') { Write-TuiRow -Text ("  Valor actual: $Default") -Width $width -Color ([ConsoleColor]::DarkGray) }
        Write-TuiRow -Text ("  (Enter = mantener actual / vacio)") -Width $width -Color ([ConsoleColor]::DarkGray)
        Write-TuiBorder -Width $width -Char '=' -Color ([ConsoleColor]::DarkCyan)
        try { [Console]::CursorVisible = $true } catch { }
        $v = Read-Host "  >"
        try { [Console]::CursorVisible = $false } catch { }
        return $v
    }


