@echo off
setlocal EnableExtensions
chcp 65001 >nul 2>&1
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [!] Ejecuta este archivo como Administrador ^(clic derecho ^> Ejecutar como administrador^).
    pause
    exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -Command "$m='###PS_'+'START###'; $c=Get-Content -LiteralPath '%~f0' -Raw -Encoding UTF8; $p=$c.Split([string[]]@($m),2,[StringSplitOptions]::None); if($p.Count -lt 2){Write-Host '[!] No se encontro el bloque PowerShell embebido.' -ForegroundColor Red; exit 2}; $f=Join-Path $env:TEMP ('pc_diag_'+[guid]::NewGuid().ToString('N')+'.ps1'); [System.IO.File]::WriteAllText($f,$p[1],[System.Text.UTF8Encoding]::new($true)); & powershell -NoProfile -ExecutionPolicy Bypass -Sta -File $f; $rc=$LASTEXITCODE; Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue; exit $rc"
set "RC=%errorlevel%"
echo.
if "%RC%"=="0" (
    echo [OK] Sesion finalizada.
    exit /b 0
) else (
    echo [!] Finalizado con codigo de error %RC%.
    pause
    exit /b %RC%
)
###PS_START###

# PC Diagnostics - PowerShell engine
# Generado para Windows 10/11 (PowerShell 5.1+)
$ErrorActionPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

try {
    $script:Version = '2.0'
    $script:StartTime = Get-Date
    $script:HostName = $env:COMPUTERNAME
    $script:UserName = $env:USERNAME
    # ---------------------------
    # Configuracion por defecto
    # ---------------------------
    $script:Config = [ordered]@{
        ProfileName   = 'Completo'
        OpenHtml      = $true
        ExportJson    = $false
        ExportMd      = $false
        OutputFolder  = ''
        PingEnabled   = $true
        PingTargets   = @()   # se llena luego con gateway + 1.1.1.1
        PingCount     = 30
        PingTimeoutMs = 1000
        PingDelayMs   = 350
        EventHours    = 24
        Deep          = $true
        UiMode        = 'Auto'  # Auto | Tui | Classic
        AiEnabled     = $true
        AiProvider    = 'gemini'
        AiModel       = 'gemini-3.5-flash-lite'
        AiApiKey      = ''      # por defecto vacio (carga manual en HTML). No se lee de .env automaticamente.
        AiEmbedKey    = $false  # si true, incrusta la key en el HTML generado (solo uso personal)
    }

    # Definicion de modulos (orden = orden de ejecucion)
    $script:Modules = @(
        [pscustomobject]@{ Id='system';      Name='Sistema, BIOS y sensores termicos';      Area='Sistema';      Enabled=$true;  Time='rapido' }
        [pscustomobject]@{ Id='licenses';    Name='Licencias y activacion';                Area='Sistema';      Enabled=$true;  Time='rapido' }
        [pscustomobject]@{ Id='security';    Name='Seguridad y vulnerabilidades';          Area='Seguridad';    Enabled=$true;  Time='medio'  }
        [pscustomobject]@{ Id='telemetry';   Name='Telemetria, privacidad y servicios';    Area='Privacidad';   Enabled=$true;  Time='rapido' }
        [pscustomobject]@{ Id='hardware';    Name='CPU, RAM, pagefile y GPU';              Area='Rendimiento';  Enabled=$true;  Time='rapido' }
        [pscustomobject]@{ Id='drivers';     Name='Drivers y errores de dispositivos';     Area='Hardware';     Enabled=$true;  Time='rapido' }
        [pscustomobject]@{ Id='storage';     Name='Discos, SMART, TRIM y limpieza';        Area='Almacenamiento';Enabled=$true; Time='medio'  }
        [pscustomobject]@{ Id='network';     Name='Red, Wi-Fi y prueba de estabilidad';    Area='Red';          Enabled=$true;  Time='variable'}
        [pscustomobject]@{ Id='ports';       Name='Puertos y conexiones activas';          Area='Red';          Enabled=$true;  Time='rapido' }
        [pscustomobject]@{ Id='processes';   Name='Procesos, inicio y servicios';          Area='Rendimiento';  Enabled=$true;  Time='medio'  }
        [pscustomobject]@{ Id='accounts';    Name='Usuarios, admins, updates y PATH';      Area='Sistema';      Enabled=$true;  Time='rapido' }
        [pscustomobject]@{ Id='power';       Name='Energia, bateria, dumps y crashes';     Area='Estabilidad';  Enabled=$true;  Time='medio'  }
        [pscustomobject]@{ Id='programs';    Name='Inventario de programas';               Area='Sistema';      Enabled=$true;  Time='medio'  }
        [pscustomobject]@{ Id='events';      Name='Eventos criticos y reinicio pendiente'; Area='Estabilidad';  Enabled=$true;  Time='medio'  }
        [pscustomobject]@{ Id='persistence'; Name='Tareas programadas, shares y hosts';    Area='Seguridad';    Enabled=$true;  Time='medio'  }
    )
    # ---------------------------
    # Utilidades generales
    # ---------------------------
    function Esc([string]$s) {
        if ($null -eq $s) { return '' }
        return [System.Net.WebUtility]::HtmlEncode($s)
    }

    function Mask-Secret([string]$val, [int]$keepLast = 5, [switch]$IsKey) {
        if ([string]::IsNullOrWhiteSpace($val)) { return 'N/A' }
        $clean = $val.Trim()
        if ($clean -match '^(Default string|To be filled|None|N/A|0+)$') { return $clean }
        if ($IsKey) {
            $tail = if ($clean.Length -ge $keepLast) { $clean.Substring($clean.Length - $keepLast) } else { $clean }
            return "XXXXX-XXXXX-XXXXX-XXXXX-$tail"
        }
        if ($clean.Length -le $keepLast) { return ('*' * $clean.Length) }
        return ('*' * ($clean.Length - $keepLast)) + $clean.Substring($clean.Length - $keepLast)
    }

    function Make-SecretHtml([string]$rawVal, [string]$maskedVal) {
        if ($rawVal -eq $maskedVal -or [string]::IsNullOrWhiteSpace($rawVal)) {
            return (Esc $rawVal)
        }
        $eRaw  = Esc $rawVal
        $eMask = Esc $maskedVal
        return "<span class='secret-val' data-raw=`"$eRaw`" data-masked=`"$eMask`">$eRaw</span> <button type='button' class='mini-copy no-export' data-cmd=`"$eRaw`" onclick='copyCmd(this)' title='Copiar valor sin mascara'>Copiar</button>"
    }

    function New-EmptyResult {
        return [pscustomobject]@{ Status='OK'; Warning=$false; Note='' }
    }

    function Get-Prop($obj, [string]$name, $default='') {
        if ($null -eq $obj) { return $default }
        $p = $obj.PSObject.Properties[$name]
        if ($null -eq $p -or $null -eq $p.Value) { return $default }
        return $p.Value
    }

    function Convert-ToArray($x) {
        if ($null -eq $x) { return @() }
        return @($x)
    }

    function Short-Text([string]$s, [int]$max=120) {
        if ($null -eq $s) { return '' }
        if ($s.Length -le $max) { return $s }
        return $s.Substring(0, $max - 3) + '...'
    }
    # ---------------------------
    # UI de consola (colores + subpasos que se limpian)
    # ---------------------------
    $script:Ui = [pscustomobject]@{
        SupportsCursor = $false
        Width          = 100
        StepIndex      = 0
        StepCount      = 0
        SubStepLines   = 0
        StepName       = ''
        StepWatch      = $null
        StepStartTop   = 0
        Enabled        = $true
        UseTui         = $false
    }

    function Initialize-Ui {
        $supports = $false
        try {
            if ($Host.Name -eq 'ConsoleHost' -and $Host.UI -and $Host.UI.RawUI) {
                $raw = $Host.UI.RawUI
                $null = $raw.CursorPosition
                $script:Ui.Width = [Math]::Max(60, [Math]::Min(140, [int]$raw.WindowSize.Width))
                $supports = $true
            }
        } catch { $supports = $false }
        $script:Ui.SupportsCursor = $supports
        if (-not $supports) { $script:Ui.Width = 100 }
        try { Enable-Tui } catch { $script:Ui.UseTui = $false }
    }

    function Get-UiWidth {
        try {
            if ($script:Ui.SupportsCursor -and $Host.UI.RawUI) {
                $w = [int]$Host.UI.RawUI.WindowSize.Width
                if ($w -gt 40) { return [Math]::Min(160, $w) }
            }
        } catch { }
        return $script:Ui.Width
    }

    function Write-UiLine([string]$Text='', [ConsoleColor]$Color=[ConsoleColor]::Gray, [switch]$NoNewline) {
        if ($NoNewline) {
            Write-Host $Text -ForegroundColor $Color -NoNewline
        } else {
            Write-Host $Text -ForegroundColor $Color
        }
    }

    function Write-UiBanner {
        $w = Get-UiWidth
        $line = ('=' * [Math]::Min($w - 1, 110))
        $title = "  PC DIAGNOSTICS  v$($script:Version)"
        Write-UiLine ''
        Write-UiLine $line ([ConsoleColor]::DarkCyan)
        Write-UiLine $title ([ConsoleColor]::Cyan)
        Write-UiLine $line ([ConsoleColor]::DarkCyan)
        Write-UiLine ("  Equipo : {0}" -f $script:HostName) ([ConsoleColor]::Gray)
        Write-UiLine ("  Usuario: {0}" -f $script:UserName) ([ConsoleColor]::Gray)
        Write-UiLine ("  Fecha  : {0}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')) ([ConsoleColor]::Gray)
        Write-UiLine ("  Perfil : {0}" -f $script:Config.ProfileName) ([ConsoleColor]::Gray)
        Write-UiLine $line ([ConsoleColor]::DarkCyan)
        Write-UiLine ''
    }

    function Write-SectionTitle([string]$Text) {
        Write-UiLine ''
        Write-UiLine ("--- {0} ---" -f $Text) ([ConsoleColor]::Cyan)
    }

    function Format-StepPrefix([int]$Index, [int]$Total) {
        return ('[{0:D2}/{1:D2}]' -f $Index, $Total)
    }

    function Clear-CurrentLine {
        try {
            if ($script:Ui.SupportsCursor -and $Host.UI.RawUI) {
                $raw = $Host.UI.RawUI
                $top = [int]$raw.CursorPosition.Y
                $width = [Math]::Max(20, [int]$raw.BufferSize.Width - 1)
                $raw.CursorPosition = [System.Management.Automation.Host.Coordinates]::new(0, $top)
                Write-Host (' ' * $width) -NoNewline
                $raw.CursorPosition = [System.Management.Automation.Host.Coordinates]::new(0, $top)
                return
            }
        } catch { }
    }

    function Write-StepStart([int]$Index, [int]$Total, [string]$Name) {
        $script:Ui.StepIndex = $Index
        $script:Ui.StepCount = $Total
        $script:Ui.StepName = $Name
        $script:Ui.SubStepLines = 0
        $script:Ui.StepWatch = [System.Diagnostics.Stopwatch]::StartNew()
        $prefix = Format-StepPrefix $Index $Total
        $line = "{0} [..] {1}" -f $prefix, $Name
        try {
            if ($script:Ui.SupportsCursor -and $Host.UI.RawUI) {
                $script:Ui.StepStartTop = [int]$Host.UI.RawUI.CursorPosition.Y
            }
        } catch { }
        Write-UiLine $line ([ConsoleColor]::Cyan)
    }

    function Write-SubStep([string]$Text) {
        # Subpaso visible durante el step; se limpiara al finalizar el step.
        $safe = Short-Text $Text 180
        Write-UiLine ("       - {0}" -f $safe) ([ConsoleColor]::DarkGray)
        $script:Ui.SubStepLines++
    }

    function Write-SubStepWarn([string]$Text) {
        $safe = Short-Text $Text 180
        Write-UiLine ("       ! {0}" -f $safe) ([ConsoleColor]::DarkYellow)
        $script:Ui.SubStepLines++
    }

    function Complete-Step([string]$Status='OK', [string]$Note='') {
        $elapsed = 0.0
        try { if ($script:Ui.StepWatch) { $script:Ui.StepWatch.Stop(); $elapsed = [Math]::Round($script:Ui.StepWatch.Elapsed.TotalSeconds, 1) } } catch { }
        $prefix = Format-StepPrefix $script:Ui.StepIndex $script:Ui.StepCount
        $statusTag = '[OK]'
        $color = [ConsoleColor]::Green
        if ($Status -eq 'WARN') { $statusTag = '[!!]'; $color = [ConsoleColor]::Yellow }
        elseif ($Status -eq 'FAIL') { $statusTag = '[XX]'; $color = [ConsoleColor]::Red }
        elseif ($Status -eq 'SKIP') { $statusTag = '[--]'; $color = [ConsoleColor]::DarkGray }

        $noteText = ''
        if ($Note) { $noteText = " - $Note" }
        $final = "{0} {1} {2} ({3:N1}s){4}" -f $prefix, $statusTag, $script:Ui.StepName, $elapsed, $noteText

        # Borrar subpasos y reescribir la linea del step
        $cleared = $false
        try {
            if ($script:Ui.SupportsCursor -and $script:Ui.SubStepLines -gt 0 -and $Host.UI.RawUI) {
                $raw = $Host.UI.RawUI
                $currentTop = [int]$raw.CursorPosition.Y
                # Queremos volver a la linea del step (1 linea arriba de los subpasos)
                $stepLineTop = $currentTop - $script:Ui.SubStepLines - 1
                if ($stepLineTop -lt 0) { $stepLineTop = 0 }
                $width = [Math]::Max(20, [int]$raw.BufferSize.Width - 1)
                # Limpiar desde la linea del step hasta la linea actual
                $linesToClear = $script:Ui.SubStepLines + 1
                for ($i = 0; $i -lt $linesToClear; $i++) {
                    $y = $stepLineTop + $i
                    try {
                        $raw.CursorPosition = [System.Management.Automation.Host.Coordinates]::new(0, $y)
                        Write-Host (' ' * $width) -NoNewline
                    } catch { }
                }
                # Volver a la linea del step y escribir resultado final
                $raw.CursorPosition = [System.Management.Automation.Host.Coordinates]::new(0, $stepLineTop)
                Write-Host (' ' * $width) -NoNewline
                $raw.CursorPosition = [System.Management.Automation.Host.Coordinates]::new(0, $stepLineTop)
                Write-UiLine $final $color
                # Dejar cursor en la linea siguiente a la final
                $raw.CursorPosition = [System.Management.Automation.Host.Coordinates]::new(0, $stepLineTop + 1)
                $cleared = $true
            }
        } catch { $cleared = $false }

        if (-not $cleared) {
            # Fallback: no mover cursor, solo imprimir la linea final
            if ($script:Ui.SubStepLines -gt 0) {
                # si no pudimos limpiar, al menos dejamos una marca clara
            }
            Write-UiLine $final $color
        }

        $script:Ui.SubStepLines = 0
        $script:Ui.StepWatch = $null
    }

    function Invoke-Step([int]$Index, [int]$Total, [string]$Name, [scriptblock]$Action) {
        Write-StepStart -Index $Index -Total $Total -Name $Name
        $result = $null
        try {
            $result = & $Action
        } catch {
            $msg = $_.Exception.Message
            Add-Alert 'HIGH' 'Error de modulo' "Fallo en '$Name': $msg"
            Complete-Step -Status 'FAIL' -Note (Short-Text $msg 80)
            return [pscustomobject]@{ Status='FAIL'; Warning=$false; Note=$msg }
        }

        $status = 'OK'
        $note = ''
        if ($null -ne $result) {
            if (Get-Prop $result 'Status' '') { $status = [string](Get-Prop $result 'Status' 'OK') }
            if (Get-Prop $result 'Note' '') { $note = [string](Get-Prop $result 'Note' '') }
        }
        Complete-Step -Status $status -Note $note
        return $result
    }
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
        if ($disabled.Count -gt 0) {
            Write-UiLine ("  Omitidos        : {0}" -f (($disabled | ForEach-Object { $_.Name }) -join ', ')) DarkYellow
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
            if ($null -eq $sel) { return }
            $sel = $sel.Trim().ToUpperInvariant()
            if ($sel -eq '0' -or $sel -eq '') { $script:Config.ProfileName = 'Personalizado'; return }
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
            if ($null -eq $sel -or $sel.Trim() -eq '0' -or $sel.Trim() -eq '') { return }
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
            if ($null -eq $sel -or $sel.Trim() -eq '0' -or $sel.Trim() -eq '') { return }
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
            if ($null -eq $sel -or $sel.Trim() -eq '0' -or $sel.Trim() -eq '') { return }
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
            Write-UiLine "  3. Perfil: Rapido" White
            Write-UiLine "  4. Perfil: Solo red" White
            Write-UiLine "  5. Perfil: Solo seguridad" White
            Write-UiLine "  6. Perfil: Solo hardware" White
            Write-UiLine "  7. Personalizar modulos (activar/desactivar)" White
            Write-UiLine "  8. Configurar ping / estabilidad" White
            Write-UiLine "  9. Opciones de salida" White
            Write-UiLine " 10. Configurar IA (Gemini)" White
            Write-UiLine (" 11. Interfaz: TUI / Clasica (actual: {0})" -f $script:Config.UiMode) White
            Write-UiLine "  0. Salir" DarkGray
            Write-UiLine ''
            $choice = Read-Host "  Selecciona una opcion [1]"
            if ($null -eq $choice -or $choice.Trim() -eq '') { $choice = '1' }
            switch ($choice.Trim()) {
                '1' { return $true }
                '2' { Set-Profile 'Completo'; $picked='Completo' }
                '3' { Set-Profile 'Rapido'; $picked='Rapido' }
                '4' { Set-Profile 'Solo red'; $picked='Solo red' }
                '5' { Set-Profile 'Solo seguridad'; $picked='Solo seguridad' }
                '6' { Set-Profile 'Solo hardware'; $picked='Solo hardware' }
                '7' { Show-ModulesMenu; continue }
                '8' { Show-PingMenu; continue }
                '9' { Show-OutputMenu; continue }
                '10' { Show-AiMenu; continue }
                '11' { Show-UiModeMenuClassic; if ((Get-EffectiveUiMode) -eq 'Tui') { return '__SWITCH_UI__' }; continue }
                '0' { return $false }
                default { return $true }
            }
            if ($choice.Trim() -in @('2','3','4','5','6')) {
                Write-UiLine ''
                Write-UiLine ("  Perfil seleccionado: {0}" -f $script:Config.ProfileName) Cyan
                $go = Read-Host "  Iniciar ahora con este perfil? [S/n]"
                if ($null -eq $go -or $go.Trim() -eq '' -or $go.Trim().ToUpperInvariant() -eq 'S' -or $go.Trim().ToUpperInvariant() -eq 'SI' -or $go.Trim().ToUpperInvariant() -eq 'Y') {
                    return $true
                }
                continue
            }
        }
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
            if ($null -eq $sel -or $sel.Trim() -eq '' -or $sel.Trim() -eq '0') { return }
            switch ($sel.Trim()) {
                '1' { Set-UiMode -Mode 'Auto'; Write-UiLine "  Modo: Auto" Green; return }
                '2' {
                    Set-UiMode -Mode 'Tui'
                    if ((Get-EffectiveUiMode) -ne 'Tui') {
                        Disable-Tui
                        Write-UiLine "  La TUI no es compatible en esta consola. Se mantiene clasica." Yellow
                    } else {
                        Write-UiLine "  Modo: TUI" Green
                    }
                    return
                }
                '3' { Set-UiMode -Mode 'Classic'; Disable-Tui; Write-UiLine "  Modo: Clasica" Green; return }
            }
        }
    }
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
        while ($true) {
            $width = Get-TuiWidth
            try { Clear-Host } catch { try { [Console]::Clear() } catch { } }
            Write-TuiBorder -Width $width -Char '=' -Color ([ConsoleColor]::DarkCyan)
            Write-TuiRow -Text ("  PC DIAGNOSTICS  v$($script:Version)  |  Seleccion de modulos") -Width $width -Color ([ConsoleColor]::Cyan)
            Write-TuiBorder -Width $width -Char '-' -Color ([ConsoleColor]::DarkCyan)
            Write-TuiRow -Text "  Espacio: activar/desactivar   A: todos   N: ninguno   Enter/Esc: volver" -Width $width -Color ([ConsoleColor]::DarkGray)
            Write-TuiBorder -Width $width -Char '-' -Color ([ConsoleColor]::DarkCyan)
            for ($i = 0; $i -lt $script:Modules.Count; $i++) {
                $m = $script:Modules[$i]
                $mark = if ($m.Enabled) { '[X]' } else { '[ ]' }
                $prefix = if ($i -eq $selected) { '> ' } else { '  ' }
                $label = "{0}{1} {2}" -f $prefix, $mark, $m.Name
                $color = if ($m.Enabled) { [ConsoleColor]::White } else { [ConsoleColor]::DarkGray }
                if ($i -eq $selected) { $color = [ConsoleColor]::Cyan }
                Write-TuiRow -Text ("  $label") -Width $width -Color $color
            }
            Write-TuiBorder -Width $width -Char '-' -Color ([ConsoleColor]::DarkCyan)
            $enabledCount = @($script:Modules | Where-Object { $_.Enabled }).Count
            Write-TuiRow -Text ("  Activos: $enabledCount / $($script:Modules.Count)   Perfil: $($script:Config.ProfileName)") -Width $width -Color ([ConsoleColor]::Gray)
            Write-TuiBorder -Width $width -Char '=' -Color ([ConsoleColor]::DarkCyan)

            $key = Read-TuiKey
            if ($null -eq $key) { throw "No se pudo leer tecla de consola: $($script:Tui.LastError)" }
            switch ($key.Key) {
                'UpArrow'   { if ($selected -gt 0) { $selected-- } else { $selected = $script:Modules.Count - 1 } }
                'DownArrow' { if ($selected -lt ($script:Modules.Count - 1)) { $selected++ } else { $selected = 0 } }
                'Spacebar'  { $script:Modules[$selected].Enabled = -not $script:Modules[$selected].Enabled; $script:Config.ProfileName = 'Personalizado' }
                'Enter'     { return }
                'Escape'    { return }
                default {
                    $ch = [string]$key.KeyChar
                    if ($ch) {
                        $u = $ch.ToUpperInvariant()
                        if ($u -eq 'A') { foreach($m in $script:Modules){ $m.Enabled = $true }; $script:Config.ProfileName='Personalizado' }
                        elseif ($u -eq 'N') { foreach($m in $script:Modules){ $m.Enabled = $false }; $script:Config.ProfileName='Personalizado' }
                    }
                }
            }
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
        }
    }

    function Show-MainMenuTui {
        while ($true) {
            $enabled = @($script:Modules | Where-Object { $_.Enabled })
            $targets = ($script:Config.PingTargets -join ', ')
            $aiStatus = if (-not $script:Config.AiEnabled) { 'Desactivada' } elseif ($script:Config.AiEmbedKey -and $script:Config.AiApiKey) { 'Embebida (solo HTML)' } else { 'Manual en HTML' }
            $items = @(
                [pscustomobject]@{ Label = "Iniciar diagnostico (perfil actual)"; Value='run'; Color=[ConsoleColor]::Green }
                [pscustomobject]@{ Label = "Perfil: Completo (recomendado)"; Value='p_full' }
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
            $info = @(
                "Equipo: $($script:HostName)   Usuario: $($script:UserName)",
                "Perfil: $($script:Config.ProfileName)   Modulos: $($enabled.Count)/$($script:Modules.Count)   Ping: $(if($script:Config.PingEnabled){"$($script:Config.PingCount) pkts -> $targets"}else{'OFF'})",
                "IA: $aiStatus   Modelo: $($script:Config.AiModel)   Salida: $(if($script:Config.OutputFolder){$script:Config.OutputFolder}else{'Escritorio (auto)'})"
            )
            $choice = Invoke-TuiMenu -Title 'Menu principal' -InfoLines $info -Items $items -DefaultIndex 0
            if ($null -eq $choice -or $choice -eq 'exit' -or $choice -eq '__BACK__') { return $false }
            switch ($choice) {
                'run'     { return $true }
                'p_full'  { Set-Profile 'Completo'; if (Confirm-TuiStartProfile) { return $true } }
                'p_fast'  { Set-Profile 'Rapido'; if (Confirm-TuiStartProfile) { return $true } }
                'p_net'   { Set-Profile 'Solo red'; if (Confirm-TuiStartProfile) { return $true } }
                'p_sec'   { Set-Profile 'Solo seguridad'; if (Confirm-TuiStartProfile) { return $true } }
                'p_hw'    { Set-Profile 'Solo hardware'; if (Confirm-TuiStartProfile) { return $true } }
                'modules' { Show-ModulesMenuTui }
                'ping'    { Show-PingMenuTui }
                'output'  { Show-OutputMenuTui }
                'ai'      { Show-AiMenuTui }
                'uimode'  {
                    Show-UiModeMenuTui
                    if ((Get-EffectiveUiMode) -ne 'Tui') { Disable-Tui; return '__SWITCH_UI__' }
                }
            }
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
                    return 2
                }
            }
        }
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
            if ($r -eq '__SWITCH_UI__') { continue }
            return $r
        }
    }
    # ---------------------------
    # Modelo de hallazgos y render de tablas
    # ---------------------------
    $script:Alerts = [System.Collections.Generic.List[object]]::new()
    $script:Recommendations = [System.Collections.Generic.List[object]]::new()
    $script:StepResults = [System.Collections.Generic.List[object]]::new()

    function Add-Alert([string]$Severity, [string]$Category, [string]$Details, [string]$FixCommand = 'N/A') {
        $script:Alerts.Add([PSCustomObject]@{
            Severity   = $Severity
            Category   = $Category
            Details    = $Details
            FixCommand = $FixCommand
        })
    }

    function Add-Rec([string]$Priority, [string]$Area, [string]$Issue, [string]$Action, [string]$FixCommand = 'N/A') {
        $script:Recommendations.Add([PSCustomObject]@{
            Priority   = $Priority
            Area       = $Area
            Issue      = $Issue
            Action     = $Action
            FixCommand = $FixCommand
        })
    }

    function Format-Cell([string]$colName, [string]$rawVal) {
        if ($null -eq $rawVal) { $rawVal = '' }
        if ($rawVal -match "class='secret-val'") {
            return $rawVal
        }
        $v = Esc $rawVal
        if ($colName -in @('Severity','Priority','Severidad','Prioridad')) {
            if ($rawVal -match '^(HIGH|CRITICAL|ALTA|CRITICA)') { return "<span class='badge b-high'>$v</span>" }
            if ($rawVal -match '^(MEDIUM|OPTIMIZE|MEDIA|OPTIMIZAR)') { return "<span class='badge b-med'>$v</span>" }
            if ($rawVal -match '^(LOW|INFO|BAJA)') { return "<span class='badge b-ok'>$v</span>" }
        }
        if ($colName -in @('Status','Health','Role','Estado','Salud','Rol')) {
            if ($rawVal -match '^(Healthy|OK|Enabled|Licensed|Yes \(Admin\)|Up|Secure|Active|Stable|Habilitado|Activo|Seguro|Estable|Si \(Admin\)|Licenciado|Correcto)') {
                return "<span class='badge b-ok'>$v</span>"
            }
            if ($rawVal -match '^(DISABLED|Error|Unlicensed|Non-Genuine|CONFIGURED|VULNERABLE|Exposed|Unstable|Unreachable|Deshabilitado|No licenciado|Expuesto|Inestable|Inalcanzable|VULNERABLE)') {
                return "<span class='badge b-high'>$v</span>"
            }
            if ($rawVal -match '^(Minor Fluctuations|Fluctuaciones menores|Warning|Advertencia|Degraded|Predictive Failure|At Risk)') {
                return "<span class='badge b-med'>$v</span>"
            }
        }
        if (($colName -eq 'CommandLine' -or $colName -eq 'Comando' -or $colName -eq 'Ruta' -or $colName -eq 'Path') -and $rawVal.Length -gt 110) {
            $short = Esc ($rawVal.Substring(0, 107) + '...')
            return "<span class='cmd-trunc' title=`"$v`">$short</span>"
        }
        return $v
    }

    function Render-Table($data, [string[]]$props, [string]$emptyMsg = 'Sin elementos para mostrar.', $actions = @()) {
        $items = @($data)
        if ($items.Count -eq 0) { return "<p class='ok'>$(Esc $emptyMsg)</p>" }
        $sb = [System.Text.StringBuilder]::new()
        [void]$sb.Append('<div class="table-wrap"><table><thead><tr>')
        foreach ($p in $props) { [void]$sb.Append("<th>$(Esc $p)</th>") }
        if ($actions.Count -gt 0) { [void]$sb.Append('<th class="no-export">Acciones</th>') }
        [void]$sb.Append('</tr></thead><tbody>')
        foreach ($item in $items) {
            [void]$sb.Append('<tr>')
            foreach ($p in $props) {
                $val = $null
                try { $val = $item.$p } catch { $val = '' }
                if ($null -eq $val) { $val = '' }
                if ($val -is [System.Array]) { $val = ($val -join ', ') }
                $cellHtml = Format-Cell $p ([string]$val)
                [void]$sb.Append("<td>$cellHtml</td>")
            }
            if ($actions.Count -gt 0) {
                [void]$sb.Append('<td class="no-export cmd-cell">')
                foreach ($act in $actions) {
                    $cmdStr = [string]$act.Template
                    foreach ($p in $props) {
                        $pval = ''
                        try { $pval = [string]$item.$p } catch { $pval = '' }
                        $cmdStr = $cmdStr.Replace("{$p}", $pval)
                    }
                    if ($cmdStr -and $cmdStr -ne 'N/A') {
                        $escCmd = Esc $cmdStr
                        $escLbl = Esc ([string]$act.Label)
                        [void]$sb.Append("<button type='button' class='cmd-btn' data-cmd=`"$escCmd`" onclick='copyCmd(this)' title=`"$escCmd`">$escLbl</button> ")
                    }
                }
                [void]$sb.Append('</td>')
            }
            [void]$sb.Append('</tr>')
        }
        [void]$sb.Append('</tbody></table></div>')
        return $sb.ToString()
    }

    function Section-Header([string]$id, [string]$title, [string]$badgeText = '') {
        $bHtml = if ($badgeText) { "<span class='sec-count'>$(Esc $badgeText)</span>" } else { '' }
        return @"
<div class="sec-hdr" id="$id" onclick="toggleSection('$id', event)">
  <div class="sec-title-wrap">
    <span class="chev" id="chev-$id">&#9662;</span>
    <h2>$(Esc $title)</h2>
    $bHtml
  </div>
  <div class="sec-actions no-export" onclick="event.stopPropagation()">
    <button type="button" class="copy-btn" onclick="copySection('$id','md')">Copiar MD</button>
    <button type="button" class="copy-btn" onclick="copySection('$id','json')">Copiar JSON</button>
  </div>
</div>
"@
    }

    function New-HtmlNote([string]$text) {
        return "<div class='note'>$(Esc $text)</div>"
    }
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
    function Invoke-Module-System {
        Write-SubStep "Indexando procesos activos y lineas de comando..."
        $map = @{}
        Get-CimInstance Win32_Process | ForEach-Object { $map[[int]$_.ProcessId] = $_ }
        $script:ProcMap = $map

        Write-SubStep "Leyendo sistema, BIOS, placa base y TPM..."
        $script:CS   = Get-CimInstance Win32_ComputerSystem
        $script:BB   = Get-CimInstance Win32_BaseBoard
        $script:BIOS = Get-CimInstance Win32_BIOS
        $script:OS   = Get-CimInstance Win32_OperatingSystem
        $script:DG   = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard
        $script:TPM  = Get-CimInstance -Namespace root\cimv2\security\microsofttpm -ClassName Win32_Tpm

        $script:SecBoot = $(try { Confirm-SecureBootUEFI } catch { 'No soportado / Legacy' })
        $secServices = ($script:DG.SecurityServicesRunning -join ', ')
        $script:Hvci = if ($script:DG -and $script:DG.SecurityServicesRunning -contains 2) { "Habilitado ($secServices)" } else { "Deshabilitado ($secServices)" }
        $biosDate = if ($script:BIOS.ReleaseDate) { $script:BIOS.ReleaseDate.ToString('yyyy-MM-dd') } else { '' }
        $script:Uptime = (Get-Date) - $script:OS.LastBootUpTime
        $script:UptimeStr = "{0}d {1}h {2}m" -f $script:Uptime.Days, $script:Uptime.Hours, $script:Uptime.Minutes

        if ($script:Uptime -and $script:Uptime.TotalDays -gt 14) {
            Add-Alert 'MEDIUM' 'Sistema' "El sistema lleva $([math]::Round($script:Uptime.TotalDays,1)) dias sin reiniciar." 'shutdown /r /t 60'
            Add-Rec 'OPTIMIZE' 'Estabilidad' "Uptime de $([math]::Round($script:Uptime.TotalDays,1)) dias" 'Reinicia Windows para limpiar memoria del kernel y aplicar actualizaciones pendientes.' 'shutdown /r /t 60'
        }

        Write-SubStep "Leyendo sensores termicos (si estan disponibles)..."
        $temps = @()
        $maxTempC = 0
        $thermalZones = Get-CimInstance -Namespace root\wmi -ClassName MSAcpi_ThermalZoneTemperature
        foreach ($tz in $thermalZones) {
            $celsius = [math]::Round(($tz.CurrentTemperature / 10.0) - 273.15, 1)
            if ($celsius -gt $maxTempC) { $maxTempC = $celsius }
            $crit = if ($tz.CriticalTripPoint) { "$([math]::Round(($tz.CriticalTripPoint / 10.0) - 273.15, 1)) C" } else { 'N/A' }
            $temps += [PSCustomObject]@{ Sensor = $tz.InstanceName; TempC = "$celsius C"; CriticoC = $crit }
            if ($celsius -ge 85) {
                Add-Alert 'HIGH' 'Temperatura' "El sensor termico $($tz.InstanceName) reporta $celsius C."
                Add-Rec 'CRITICAL' 'Termicas' "Temperatura alta ($celsius C)" 'Limpia ventilacion, revisa pasta termica y drivers de gestion termica (Intel DPTF/AMD chipset).' 'N/A'
            } elseif ($celsius -ge 70) {
                Add-Alert 'MEDIUM' 'Temperatura' "Sensor termico elevado $($tz.InstanceName): $celsius C."
                Add-Rec 'OPTIMIZE' 'Termicas' "Zona termica elevada ($celsius C)" 'Revisa carga en segundo plano y ventilacion; confirma drivers de plataforma termica.' 'N/A'
            }
        }
        $script:Temps = $temps
        $script:MaxTempC = $maxTempC

        $bbSerialRaw    = "$($script:BB.SerialNumber)"
        $bbSerialMask   = Mask-Secret $bbSerialRaw 4
        $biosSerialRaw  = "$($script:BIOS.SerialNumber)"
        $biosSerialMask = Mask-Secret $biosSerialRaw 4

        $script:SysRows = @(
            [PSCustomObject]@{ Item = 'Fabricante / Modelo'; Valor = "$($script:CS.Manufacturer) $($script:CS.Model) (SKU: $($script:CS.SystemSKUNumber))" }
            [PSCustomObject]@{ Item = 'Placa base'; Valor = "$($script:BB.Manufacturer) $($script:BB.Product)" }
            [PSCustomObject]@{ Item = 'Serial placa base'; Valor = (Make-SecretHtml $bbSerialRaw $bbSerialMask) }
            [PSCustomObject]@{ Item = 'BIOS Version / Fecha'; Valor = "$($script:BIOS.SMBIOSBIOSVersion) ($biosDate)" }
            [PSCustomObject]@{ Item = 'Serial del sistema'; Valor = (Make-SecretHtml $biosSerialRaw $biosSerialMask) }
            [PSCustomObject]@{ Item = 'Edicion de Windows'; Valor = "$($script:OS.Caption) $($script:OS.DisplayVersion) (Build $($script:OS.BuildNumber)) | $($script:OS.OSArchitecture)" }
            [PSCustomObject]@{ Item = 'Fecha de instalacion'; Valor = "$($script:OS.InstallDate)" }
            [PSCustomObject]@{ Item = 'Ultimo arranque / Uptime'; Valor = "$($script:OS.LastBootUpTime) ($($script:UptimeStr))" }
            [PSCustomObject]@{ Item = 'Secure Boot / TPM'; Valor = "SecureBoot: $($script:SecBoot) | TPM activo: $($script:TPM.IsActivated_InitialValue) (Spec: $($script:TPM.SpecVersion))" }
            [PSCustomObject]@{ Item = 'Integridad de memoria (HVCI)'; Valor = $script:Hvci }
        )

        $tempTxt = if ($maxTempC -gt 0) { "$maxTempC C" } else { 'N/A' }
        $note = "Temp max: $tempTxt"
        return [pscustomobject]@{ Status='OK'; Warning=$false; Note=$note }
    }
    function Invoke-Module-Licenses {
        Write-SubStep "Buscando clave OEM embebida..."
        $licenseRows = @()
        $oemKey = (Get-CimInstance -ClassName SoftwareLicensingService).OA3xOriginalProductKey
        if ($oemKey) {
            $maskedOem = Mask-Secret $oemKey 5 -IsKey
            $licenseRows += [PSCustomObject]@{
                Producto = 'Windows (BIOS/UEFI OEM)'
                Estado   = 'Embebida en placa'
                Canal    = 'OEM'
                Clave    = (Make-SecretHtml $oemKey $maskedOem)
            }
        }

        Write-SubStep "Consultando licencias Windows/Office..."
        $slp = Get-CimInstance -ClassName SoftwareLicensingProduct | Where-Object {
            $_.PartialProductKey -and $_.Name -match '(Windows|Office)'
        }
        foreach ($lic in $slp) {
            $statusTxt = switch ($lic.LicenseStatus) {
                0 { 'Sin licencia' }
                1 { 'Licenciado (Activo)' }
                2 { 'Periodo de gracia OOB' }
                3 { 'Periodo de gracia OOT' }
                4 { 'No genuino' }
                5 { 'Notificacion' }
                6 { 'Periodo extendido' }
                default { "Codigo $($lic.LicenseStatus)" }
            }
            if ($lic.LicenseStatus -ne 1 -and $lic.Name -match 'Windows') {
                Add-Alert 'MEDIUM' 'Licencia' "La licencia '$($lic.Name)' no esta activa ($statusTxt)." 'slmgr /ato'
            }
            $licenseRows += [PSCustomObject]@{
                Producto = $lic.Name
                Estado   = $statusTxt
                Canal    = $lic.Description
                Clave    = "XXXXX-XXXXX-XXXXX-XXXXX-$($lic.PartialProductKey)"
            }
        }

        Write-SubStep "Verificando servidor KMS configurado..."
        $kmsServer = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SoftwareProtectionPlatform' -Name 'KeyManagementServiceName' -ErrorAction SilentlyContinue).KeyManagementServiceName
        if ($kmsServer) {
            Add-Alert 'HIGH' 'Licencia / KMS' "Servidor KMS configurado manualmente: $kmsServer" 'slmgr /ckms'
            Add-Rec 'CRITICAL' 'Licencias' "Servidor KMS personalizado ($kmsServer)" 'Elimina el host KMS no autorizado si no es un entorno corporativo.' 'slmgr /ckms'
            $licenseRows += [PSCustomObject]@{
                Producto = 'Servidor KMS registrado'
                Estado   = 'Configurado manualmente'
                Canal    = 'KMS'
                Clave    = $kmsServer
            }
        }

        $script:LicenseRows = $licenseRows
        return [pscustomobject]@{ Status='OK'; Warning=$false; Note="$($licenseRows.Count) entradas" }
    }
    function Invoke-Module-Security {
        $secRows = @()

        Write-SubStep "Comprobando Microsoft Defender..."
        $mp = Get-MpComputerStatus
        if ($mp) {
            $secRows += [PSCustomObject]@{ Control = 'Windows Defender Antivirus'; Estado = "Habilitado ($($mp.RealTimeProtectionEnabled))"; Detalle = "Firmas: $($mp.AntivirusSignatureLastUpdated)" }
            $secRows += [PSCustomObject]@{ Control = 'Proteccion contra manipulacion'; Estado = if ($mp.IsTamperProtected) { 'Habilitado' } else { 'DESHABILITADO' }; Detalle = 'Evita que malware desactive Defender' }
            $secRows += [PSCustomObject]@{ Control = 'Proteccion en la nube / comportamiento'; Estado = "Cloud: $($mp.IoavProtectionEnabled) / Behavior: $($mp.BehaviorMonitorEnabled)"; Detalle = 'Deteccion heuristica en tiempo real' }
            if (-not $mp.RealTimeProtectionEnabled) {
                Add-Alert 'HIGH' 'Seguridad' 'La proteccion en tiempo real de Windows Defender esta DESACTIVADA.' 'Set-MpPreference -DisableRealtimeMonitoring $false'
                Add-Rec 'CRITICAL' 'Antivirus' 'Proteccion en tiempo real desactivada' 'Reactiva Defender inmediatamente.' 'Set-MpPreference -DisableRealtimeMonitoring $false'
            }
            if (-not $mp.IsTamperProtected) {
                Add-Alert 'MEDIUM' 'Seguridad' 'La proteccion contra manipulacion de Defender esta desactivada.' 'start windowsdefender://threatsettings'
                Add-Rec 'CRITICAL' 'Hardening' 'Tamper Protection desactivado' 'Activa Tamper Protection en Seguridad de Windows.' 'start windowsdefender://threatsettings'
            }
        } else {
            $secRows += [PSCustomObject]@{ Control = 'Windows Defender Antivirus'; Estado = 'No disponible'; Detalle = 'No se pudo consultar Get-MpComputerStatus' }
        }

        Write-SubStep "Consultando productos antivirus registrados..."
        $avList = Get-CimInstance -Namespace root\SecurityCenter2 -ClassName AntiVirusProduct
        foreach ($av in $avList) {
            $secRows += [PSCustomObject]@{ Control = "AV registrado: $($av.displayName)"; Estado = "Estado (0x$($av.productState.ToString('X')))"; Detalle = $av.pathToSignedProductExe }
        }

        Write-SubStep "Revisando exclusiones de Defender..."
        $mpPref = Get-MpPreference
        $exclList = @($mpPref.ExclusionPath) + @($mpPref.ExclusionProcess) + @($mpPref.ExclusionExtension) | Where-Object { $_ -and $_.Trim() -ne '' }
        if ($exclList.Count -gt 0) {
            $excl = ($exclList -join ', ')
            $secRows += [PSCustomObject]@{ Control = 'Exclusiones de Defender'; Estado = 'CONFIGURADO'; Detalle = $excl }
            Add-Alert 'HIGH' 'Exclusiones Defender' "Exclusiones configuradas en Defender: $excl"
            Add-Rec 'CRITICAL' 'Antivirus' 'Existen exclusiones en Defender' 'Revisa y elimina exclusiones no necesarias (riesgo comun de malware).' 'N/A'
        } else {
            $secRows += [PSCustomObject]@{ Control = 'Exclusiones de Defender'; Estado = 'Ninguna'; Detalle = 'Sin rutas/procesos/extensiones excluidos' }
        }

        Write-SubStep "Comprobando firewall por perfil..."
        $fwProfiles = Get-NetFirewallProfile
        foreach ($fw in $fwProfiles) {
            $secRows += [PSCustomObject]@{
                Control = "Firewall de Windows ($($fw.Name))"
                Estado  = if ($fw.Enabled) { 'Habilitado' } else { 'DESHABILITADO' }
                Detalle = "Inbound: $($fw.DefaultInboundAction) | Outbound: $($fw.DefaultOutboundAction)"
            }
            if (-not $fw.Enabled) {
                Add-Alert 'HIGH' 'Firewall' "El firewall esta DESHABILITADO en perfil $($fw.Name)." "Set-NetFirewallProfile -Profile $($fw.Name) -Enabled True"
                Add-Rec 'CRITICAL' 'Firewall' "Firewall desactivado en $($fw.Name)" "Activa el firewall en perfil $($fw.Name)." "Set-NetFirewallProfile -Profile $($fw.Name) -Enabled True"
            }
        }

        Write-SubStep "Verificando SMBv1, PowerShell v2, RDP y UAC..."
        $smb1 = Get-SmbServerConfiguration
        $smb1Enabled = if ($smb1) { [bool]$smb1.EnableSMB1Protocol } else { $false }
        $secRows += [PSCustomObject]@{
            Control = 'Protocolo SMBv1'
            Estado  = if ($smb1Enabled) { 'VULNERABLE' } else { 'Seguro (Deshabilitado)' }
            Detalle = 'Protocolo legado explotado por EternalBlue/WannaCry'
        }
        if ($smb1Enabled) {
            Add-Alert 'HIGH' 'Vulnerabilidad' 'SMBv1 esta HABILITADO (vulnerabilidad critica de red).' 'Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force'
            Add-Rec 'CRITICAL' 'Vulnerabilidad' 'SMBv1 activo' 'Deshabilita SMBv1 inmediatamente.' 'Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force'
        }

        $ps2 = Get-WindowsOptionalFeature -Online -FeatureName MicrosoftWindowsPowerShellV2Root
        $ps2Enabled = ($ps2 -and $ps2.State -eq 'Enabled')
        $secRows += [PSCustomObject]@{
            Control = 'PowerShell v2 (motor legado)'
            Estado  = if ($ps2Enabled) { 'Expuesto' } else { 'Seguro (Deshabilitado)' }
            Detalle = 'Motor legado que evita logging moderno (downgrade attacks)'
        }
        if ($ps2Enabled) {
            Add-Alert 'MEDIUM' 'Vulnerabilidad' 'PowerShell v2 esta habilitado.' 'Disable-WindowsOptionalFeature -Online -FeatureName MicrosoftWindowsPowerShellV2Root -NoRestart'
            Add-Rec 'OPTIMIZE' 'Hardening' 'PowerShell 2.0 habilitado' 'Deshabilita el motor legado PowerShell v2.' 'Disable-WindowsOptionalFeature -Online -FeatureName MicrosoftWindowsPowerShellV2Root -NoRestart'
        }

        $rdpDeny = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' -Name 'fDenyTSConnections' -ErrorAction SilentlyContinue).fDenyTSConnections
        $rdpNla  = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp' -Name 'UserAuthentication' -ErrorAction SilentlyContinue).UserAuthentication
        $rdpStatus = if ($rdpDeny -eq 0) { if ($rdpNla -eq 1) { 'Habilitado (NLA activo)' } else { 'VULNERABLE (sin NLA)' } } else { 'Deshabilitado' }
        $secRows += [PSCustomObject]@{
            Control = 'Escritorio remoto (RDP)'
            Estado  = $rdpStatus
            Detalle = "fDenyTSConnections=$rdpDeny | NLA=$rdpNla"
        }
        if ($rdpDeny -eq 0 -and $rdpNla -ne 1) {
            Add-Alert 'HIGH' 'Vulnerabilidad' 'RDP habilitado SIN NLA.' 'Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp" -Name "UserAuthentication" -Value 1'
            Add-Rec 'CRITICAL' 'RDP' 'RDP sin NLA' 'Activa NLA o deshabilita RDP si no se usa.' 'Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp" -Name "UserAuthentication" -Value 1'
        }

        $uacVal = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -Name 'EnableLUA' -ErrorAction SilentlyContinue).EnableLUA
        $smartScreen = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer' -Name 'SmartScreenEnabled' -ErrorAction SilentlyContinue).SmartScreenEnabled
        $secRows += [PSCustomObject]@{ Control = 'UAC (Control de cuentas)'; Estado = if ($uacVal -eq 1) { 'Habilitado' } else { 'DESHABILITADO' }; Detalle = "EnableLUA=$uacVal" }
        $secRows += [PSCustomObject]@{ Control = 'SmartScreen'; Estado = if ($smartScreen) { $smartScreen } else { 'Activo/Defender' }; Detalle = 'Filtro para descargas y apps desconocidas' }
        if ($uacVal -ne 1) {
            Add-Alert 'HIGH' 'Seguridad' 'UAC esta deshabilitado.' 'Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "EnableLUA" -Value 1'
            Add-Rec 'CRITICAL' 'Hardening' 'UAC deshabilitado' 'Habilita UAC para reducir escalado de privilegios silencioso.' 'Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "EnableLUA" -Value 1'
        }

        Write-SubStep "Comprobando BitLocker, SMB signing y LSA..."
        $blVols = Get-BitLockerVolume
        foreach ($bl in $blVols) {
            $secRows += [PSCustomObject]@{
                Control = "BitLocker ($($bl.MountPoint))"
                Estado  = "$($bl.ProtectionStatus) ($($bl.VolumeStatus))"
                Detalle = "Metodo: $($bl.EncryptionMethod) | Cifrado: $($bl.EncryptionPercentage)%"
            }
        }

        $smbClientSign = (Get-SmbClientConfiguration).RequireSecuritySignature
        $smbServerSign = (Get-SmbServerConfiguration).RequireSecuritySignature
        $secRows += [PSCustomObject]@{ Control = 'Firma SMB (cliente/servidor)'; Estado = if ($smbClientSign -or $smbServerSign) { 'Parcial/Activa' } else { 'No requerida' }; Detalle = "Cliente=$smbClientSign | Servidor=$smbServerSign" }
        if (-not $smbServerSign) {
            Add-Rec 'OPTIMIZE' 'Hardening' 'Firma SMB del servidor no requerida' 'Considera exigir firma SMB en redes no confiables.' 'Set-SmbServerConfiguration -RequireSecuritySignature $true -Force'
        }

        $lsa = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' -Name 'RunAsPPL' -ErrorAction SilentlyContinue).RunAsPPL
        $secRows += [PSCustomObject]@{ Control = 'LSA Protection (RunAsPPL)'; Estado = if ($lsa -eq 1) { 'Habilitado' } else { 'No habilitado' }; Detalle = "RunAsPPL=$lsa" }
        if ($lsa -ne 1) {
            Add-Rec 'OPTIMIZE' 'Hardening' 'LSA Protection no habilitado' 'Habilita LSA Protection para proteger credenciales (si es compatible).' 'N/A'
        }

        $execPolicy = Get-ExecutionPolicy -List | Select-Object Scope,ExecutionPolicy
        $epText = ($execPolicy | ForEach-Object { "$($_.Scope)=$($_.ExecutionPolicy)" }) -join '; '
        $secRows += [PSCustomObject]@{ Control = 'Politica de ejecucion PowerShell'; Estado = 'Informativo'; Detalle = $epText }

        Write-SubStep "Auditando certificados raiz no estandar..."
        $customRoots = Get-ChildItem Cert:\LocalMachine\Root | Where-Object {
            $_.Issuer -notmatch '(Microsoft|DigiCert|VeriSign|GlobalSign|Entrust|GeoTrust|Thawte|Baltimore|COMODO|USERTrust|Sectigo|Let''s Encrypt|Google|Apple|Amazon|Starfield|Go Daddy|IdenTrust|QuoVadis|SwissSign|Certum|Actalis|Buypass|HARICA|SSL\.com|TWCA|XRamp|AffirmTrust|ISRG Root|D-TRUST|T-TeleSec|e-Szigno|ACCV|ANF|Certigna|NetLock|Microsec|Trustwave|SecureTrust)'
        } | Select-Object @{n='Subject';e={$_.Subject}}, @{n='Issuer';e={$_.Issuer}}, @{n='NotAfter';e={$_.NotAfter.ToString('yyyy-MM-dd')}}, Thumbprint

        if ($customRoots.Count -gt 0) {
            Add-Alert 'MEDIUM' 'Certificados' "Se encontraron $($customRoots.Count) certificados raiz no estandar (verifica si son de proxy/AV corporativo)."
        }

        Write-SubStep "Listando reglas de firewall entrantes permitidas (resumen)..."
        $fwAllowRules = Get-NetFirewallRule -Direction Inbound -Action Allow -Enabled True |
            Where-Object {
                $_.Name -notmatch '^\{' -and
                $_.DisplayName -notmatch '^(Core Networking|Network Discovery|File and Printer Sharing|Delivery Optimization|Connected Devices|WFD|Cast to Device|DIAL|mDNS|Wireless Display|AllJoyn|Windows Defender|xbox|Cortana|Microsoft Store|Desktop App Web Viewer)'
            } |
            Select-Object -First 40 | ForEach-Object {
                $pf = $_ | Get-NetFirewallPortFilter
                [PSCustomObject]@{
                    Regla    = $_.DisplayName
                    Perfil   = $_.Profile
                    Protocolo= $pf.Protocol
                    Puerto   = ($pf.LocalPort -join ', ')
                    Programa = ($_ | Get-NetFirewallApplicationFilter).Program
                }
            }

        $script:SecRows = $secRows
        $script:CustomRoots = $customRoots
        $script:FwAllowRules = $fwAllowRules
        return [pscustomobject]@{ Status='OK'; Warning=$false; Note="$($secRows.Count) controles" }
    }
    function Invoke-Module-Telemetry {
        $telemetryRows = @()
        Write-SubStep "Consultando servicios de telemetria..."
        $telServices = @('DiagTrack', 'dmwappushservice', 'WerSvc', 'PcaSvc')
        foreach ($svcName in $telServices) {
            $svc = Get-CimInstance Win32_Service -Filter "Name='$svcName'"
            if ($svc) {
                $telemetryRows += [PSCustomObject]@{
                    Servicio = $svcName
                    Nombre   = $svc.DisplayName
                    Estado   = "$($svc.State) ($($svc.StartMode))"
                    Detalle  = switch ($svcName) {
                        'DiagTrack'        { 'Experiencias de usuario y telemetria conectada' }
                        'dmwappushservice' { 'Servicio de enrutamiento WAP Push (telemetria)' }
                        'WerSvc'           { 'Servicio de informe de errores de Windows' }
                        'PcaSvc'           { 'Asistente de compatibilidad de programas' }
                    }
                }
            }
        }

        Write-SubStep "Consultando servicios Windows core..."
        $coreSvcRows = @()
        foreach ($cName in @('wuauserv','BITS','CryptSvc','Dhcp','Dnscache','EventLog','Schedule','WinDefend')) {
            $s = Get-CimInstance Win32_Service -Filter "Name='$cName'"
            if ($s) {
                $coreSvcRows += [PSCustomObject]@{
                    Servicio  = $s.Name
                    Nombre    = $s.DisplayName
                    Estado    = $s.State
                    Inicio    = $s.StartMode
                }
            }
        }

        Write-SubStep "Leyendo configuracion de privacidad..."
        $allowTelPol = (Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' -Name 'AllowTelemetry' -ErrorAction SilentlyContinue).AllowTelemetry
        $allowTelPref = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection' -Name 'AllowTelemetry' -ErrorAction SilentlyContinue).AllowTelemetry
        $telLevelRaw = if ($null -ne $allowTelPol) { $allowTelPol } else { $allowTelPref }
        $telLevelDesc = switch ($telLevelRaw) {
            0 { '0 - Seguridad / Off (Enterprise/Edu)' }
            1 { '1 - Basico / Diagnostico requerido' }
            2 { '2 - Mejorado' }
            3 { '3 - Completo / Diagnostico opcional' }
            default { 'Por defecto de Windows (diagnostico requerido activo)' }
        }
        $privacyRows = @(
            [PSCustomObject]@{ Item = 'Nivel de telemetria (AllowTelemetry)'; Estado = "$telLevelDesc"; Detalle = 'Politica de recopilacion de diagnosticos' }
        )
        $advId = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' -Name 'Enabled' -ErrorAction SilentlyContinue).Enabled
        $privacyRows += [PSCustomObject]@{ Item = 'ID de publicidad'; Estado = if ($advId -eq 1) { 'Habilitado' } else { 'Deshabilitado' }; Detalle = 'Seguimiento para anuncios personalizados' }
        $actFeed = (Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' -Name 'EnableActivityFeed' -ErrorAction SilentlyContinue).EnableActivityFeed
        $privacyRows += [PSCustomObject]@{ Item = 'Historial de actividad (Timeline)'; Estado = if ($actFeed -eq 0) { 'Deshabilitado' } else { 'Habilitado / Por defecto' }; Detalle = 'Registra apps y archivos abiertos' }
        $tailored = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' -Name 'TailoredExperiencesWithDiagnosticDataEnabled' -ErrorAction SilentlyContinue).TailoredExperiencesWithDiagnosticDataEnabled
        $privacyRows += [PSCustomObject]@{ Item = 'Experiencias personalizadas'; Estado = if ($tailored -eq 1) { 'Habilitado' } else { 'Deshabilitado' }; Detalle = 'Usa diagnosticos para sugerencias/anuncios' }
        $location = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location' -Name 'Value' -ErrorAction SilentlyContinue).Value
        $privacyRows += [PSCustomObject]@{ Item = 'Ubicacion del dispositivo'; Estado = if ($location -eq 'Deny') { 'Deshabilitado' } else { 'Permitido / Por defecto' }; Detalle = 'Acceso global a ubicacion' }

        $script:TelemetryRows = $telemetryRows
        $script:CoreSvcRows = $coreSvcRows
        $script:PrivacyRows = $privacyRows
        $script:TelLevelDesc = $telLevelDesc
        return [pscustomobject]@{ Status='OK'; Warning=$false; Note="Telemetria: $telLevelDesc" }
    }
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
    function Invoke-Module-Drivers {
        Write-SubStep "Buscando dispositivos con error o driver faltante..."
        $pnpErr = Get-CimInstance Win32_PnPEntity | Where-Object { $_.ConfigManagerErrorCode -ne 0 } | ForEach-Object {
            $errDesc = switch ([int]$_.ConfigManagerErrorCode) {
                1  { 'No configurado correctamente' }
                3  { 'Driver da?ado o faltante' }
                10 { 'No puede iniciar' }
                12 { 'Conflicto de recursos' }
                18 { 'Reinstalar drivers' }
                19 { 'Registro corrupto' }
                22 { 'Deshabilitado' }
                28 { 'Drivers no instalados' }
                29 { 'Deshabilitado por firmware (BIOS)' }
                31 { 'No funciona correctamente' }
                43 { 'Detenido por errores (Codigo 43)' }
                45 { 'No conectado fisicamente' }
                default { "Codigo de error $($_.ConfigManagerErrorCode)" }
            }
            $issue = $errDesc
            $fix = 'Actualizar driver desde el fabricante'
            $link = "https://www.google.com/search?q=$([Uri]::EscapeDataString($_.Name + ' ' + $script:CS.Manufacturer + ' driver download'))"
            if ($_.ConfigManagerErrorCode -eq 29) {
                $issue = "Deshabilitado en BIOS/firmware (generalmente no critico si no se usa). $errDesc"
                $fix = 'Opcional: habilitar en BIOS o ignorar si no se usa (I2C/INT33D5)'
                $link = 'https://www.intel.com/content/www/us/en/support/articles/000005657/software/chipset-software.html'
            }
            if ($_.ConfigManagerErrorCode -eq 28) {
                $fix = 'Descargar/instalar driver (Intel DTT/Chipset/GPU suelen resolverlo)'
                $link = "https://www.google.com/search?q=$([Uri]::EscapeDataString($script:CS.Manufacturer + ' ' + $script:CS.Model + ' drivers support'))"
            }
            [PSCustomObject]@{
                Dispositivo = $_.Name
                Estado      = $errDesc
                Issue       = $issue
                Fix         = $fix
                HardwareID  = ($_.HardwareID -join ', ')
                Link        = $link
            }
        }

        if ($pnpErr.Count -gt 0) {
            Add-Alert 'HIGH' 'Drivers' "Se detectaron $($pnpErr.Count) dispositivos con errores/faltantes en Device Manager." 'devmgmt.msc'
            Add-Rec 'CRITICAL' 'Drivers' "$($pnpErr.Count) dispositivos con error/faltante" 'Instala drivers faltantes (prioriza chipset/plataforma termica/GPU).' 'devmgmt.msc'
        }
        $script:PnpErr = $pnpErr
        $status = if ($pnpErr.Count -gt 0) { 'WARN' } else { 'OK' }
        return [pscustomobject]@{ Status=$status; Warning=($pnpErr.Count -gt 0); Note="$($pnpErr.Count) con error" }
    }
    function Invoke-Module-Storage {
        Write-SubStep "Consultando discos fisicos y SMART..."
        $phys = Get-PhysicalDisk | Sort-Object DeviceId
        $diskRows = @()
        foreach ($d in $phys) {
            $rel = $d | Get-StorageReliabilityCounter
            $temp = $null
            if ($rel -and $rel.Temperature) { $temp = "$($rel.Temperature) C" }
            $readErr = if ($rel) { $rel.ReadErrorsTotal } else { $null }
            $wear = if ($rel) { $rel.Wear } else { $null }
            $hours = if ($rel) { $rel.PowerOnHours } else { $null }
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
                Desgaste   = $wear
                HorasEnc   = $hours
                Motivo     = $reason
            }
            if ($d.HealthStatus -ne 'Healthy') {
                Add-Alert 'HIGH' 'Almacenamiento' "Disco '$($d.FriendlyName)' reporta estado $($d.HealthStatus) ($($d.OperationalStatus))." 'chkdsk C: /scan'
                Add-Rec 'CRITICAL' 'Almacenamiento' "Disco '$($d.FriendlyName)' en riesgo ($($d.HealthStatus))" 'Haz backup inmediato y ejecuta diagnostico del fabricante / CHKDSK.' 'chkdsk C: /scan'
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
    function Invoke-Module-Ports {
        Write-SubStep "Obteniendo conexiones TCP (LISTEN/ESTABLISHED)..."
        $netstat = Get-NetTCPConnection -ErrorAction SilentlyContinue
        $listeners = $netstat | Where-Object { $_.State -eq 'Listen' } |
            Select-Object LocalAddress,LocalPort,OwningProcess,@{n='Proceso';e={(Get-Prop $script:ProcMap[[int]$_.OwningProcess] 'Name' '')}} |
            Sort-Object LocalPort -Unique | Select-Object -First 60
        $established = $netstat | Where-Object { $_.State -eq 'Established' } |
            Select-Object LocalAddress,LocalPort,RemoteAddress,RemotePort,OwningProcess,@{n='Proceso';e={(Get-Prop $script:ProcMap[[int]$_.OwningProcess] 'Name' '')}} |
            Sort-Object RemoteAddress,RemotePort -Unique | Select-Object -First 60

        $listenRows = @()
        foreach ($l in $listeners) {
            $pname = if ($l.Proceso) { $l.Proceso } else { (Get-Prop $script:ProcMap[[int]$l.OwningProcess] 'Name' '') }
            $listenRows += [PSCustomObject]@{ Proto='TCP'; Local="$($l.LocalAddress):$($l.LocalPort)"; PID=$l.OwningProcess; Proceso=$pname }
        }
        $estRows = @()
        foreach ($e in $established) {
            $pname = if ($e.Proceso) { $e.Proceso } else { (Get-Prop $script:ProcMap[[int]$e.OwningProcess] 'Name' '') }
            $estRows += [PSCustomObject]@{ Proto='TCP'; Local="$($e.LocalAddress):$($e.LocalPort)"; Remoto="$($e.RemoteAddress):$($e.RemotePort)"; PID=$e.OwningProcess; Proceso=$pname }
        }
        $script:ListenRows = $listenRows
        $script:EstRows = $estRows
        return [pscustomobject]@{ Status='OK'; Warning=$false; Note="Escucha: $($listenRows.Count) | Activas: $($estRows.Count)" }
    }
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
    function Invoke-Module-Accounts {
        Write-SubStep "Consultando usuarios locales y administradores..."
        $users = Get-LocalUser | Select-Object Name,Enabled,LastLogon,PasswordRequired
        $script:LocalUsers = @($users)

        $admins = @()
        $group = Get-LocalGroupMember -SID 'S-1-5-32-544'
        foreach ($g in $group) {
            $type = if ($g.ObjectClass -eq 'User') { 'Cuenta local' } else { 'Grupo/Dominio' }
            $admins += [PSCustomObject]@{ Nombre = $g.Name; Tipo = $type; Origen = $g.PrincipalSource }
            if ($g.Name -match '\\Administrator$') {
                $adm = $users | Where-Object { $_.Name -eq 'Administrator' }
                if ($adm -and $adm.Enabled) {
                    Add-Alert 'HIGH' 'Seguridad' "La cuenta Administrador integrada esta HABILITADA." 'net user Administrator /active:no'
                    Add-Rec 'CRITICAL' 'Hardening' 'Cuenta Administrator integrada habilitada' 'Deshabilita la cuenta Administrator integrada para reducir superficie de ataque.' 'net user Administrator /active:no'
                }
            }
        }
        $script:LocalAdmins = $admins

        Write-SubStep "Revisando actualizaciones recientes y hotfixes..."
        $hotfix = Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 12
        $updateRows = @()
        foreach ($h in $hotfix) {
            $updateRows += [PSCustomObject]@{ KB = $h.HotFixID; Instalado = $h.InstalledOn; Por = $h.InstalledBy; Tipo = $h.Description }
        }
        $script:UpdateRows = $updateRows
        $last = $hotfix | Select-Object -First 1
        if ($last -and $last.InstalledOn) {
            $days = ((Get-Date) - ([datetime]$last.InstalledOn)).Days
            if ($days -gt 45) {
                Add-Alert 'MEDIUM' 'Windows Update' "La ultima actualizacion (hotfix) registrada tiene $days dias." 'UsoCliente'
                Add-Rec 'OPTIMIZE' 'Actualizaciones' "Ultima actualizacion hace $days dias" 'Busca e instala actualizaciones de Windows pendientes.' 'start ms-settings:windowsupdate'
            }
        }

        Write-SubStep "Leyendo variables PATH..."
        $script:PathUser = [Environment]::GetEnvironmentVariable('Path','User')
        $script:PathSystem = [Environment]::GetEnvironmentVariable('Path','Machine')

        return [pscustomobject]@{ Status='OK'; Warning=$false; Note="Usuarios: $(@($users).Count) | Admins: $(@($admins).Count) | Hotfix: $(@($updateRows).Count)" }
    }
    function Invoke-Module-Power {
        Write-SubStep "Consultando plan de energia activo..."
        $plan = (powercfg /GETACTIVESCHEME 2>&1 | Out-String).Trim()
        $sleep = (powercfg /A 2>&1 | Out-String).Trim()
        $hiber = (powercfg /AVAILSLEEPSTATES 2>&1 | Out-String).Trim()
        $powerRows = @(
            [PSCustomObject]@{ Item = 'Plan activo'; Valor = $plan }
            [PSCustomObject]@{ Item = 'Estados de suspension disponibles'; Valor = $sleep }
            [PSCustomObject]@{ Item = 'Hibernacion / estados'; Valor = $hiber }
        )
        $script:PowerRows = $powerRows

        Write-SubStep "Generando reporte de bateria (si aplica)..."
        $batSummaryRows = @()
        $batHtmlPath = ''
        $kpiBattery = 'N/A'
        $kpiBatColor = '#64748b'
        $battery = Get-CimInstance Win32_Battery
        if ($battery) {
            try {
                & powercfg /batteryreport /output "$($script:BatFile)" 2>&1 | Out-Null
                if (Test-Path -LiteralPath $script:BatFile) {
                    $batHtmlPath = $script:BatFile
                    $batContent = Get-Content -LiteralPath $script:BatFile -Raw
                    $design = [regex]::Match($batContent, 'DESIGN CAPACITY</span>.*?<td[^>]*>(.*?)</td>', 'Singleline').Groups[1].Value -replace '<.*?>','' -replace '\s+',' '
                    $full   = [regex]::Match($batContent, 'FULL CHARGE CAPACITY</span>.*?<td[^>]*>(.*?)</td>', 'Singleline').Groups[1].Value -replace '<.*?>','' -replace '\s+',' '
                    $cycle  = [regex]::Match($batContent, 'CYCLE COUNT</span>.*?<td[^>]*>(.*?)</td>', 'Singleline').Groups[1].Value -replace '<.*?>','' -replace '\s+',' '
                    $batSummaryRows += [PSCustomObject]@{ Item='Capacidad de diseno'; Valor=$design.Trim() }
                    $batSummaryRows += [PSCustomObject]@{ Item='Capacidad carga completa'; Valor=$full.Trim() }
                    $batSummaryRows += [PSCustomObject]@{ Item='Ciclos'; Valor=$cycle.Trim() }
                    $batSummaryRows += [PSCustomObject]@{ Item='Reporte HTML'; Valor=$batHtmlPath }

                    $dNum = [double]([regex]::Match($design, '([\d\.,]+)').Groups[1].Value -replace ',', '')
                    $fNum = [double]([regex]::Match($full, '([\d\.,]+)').Groups[1].Value -replace ',', '')
                    if ($dNum -gt 0 -and $fNum -gt 0) {
                        $health = [math]::Round(($fNum / $dNum) * 100, 0)
                        $kpiBattery = "$health%"
                        $kpiBatColor = if ($health -ge 80) { '#22c55e' } elseif ($health -ge 60) { '#f59e0b' } else { '#ef4444' }
                        $batSummaryRows += [PSCustomObject]@{ Item='Salud estimada'; Valor="$health%" }
                        if ($health -lt 70) {
                            Add-Alert 'MEDIUM' 'Bateria' "Salud de bateria baja ($health%)." 'powercfg /batteryreport'
                            Add-Rec 'OPTIMIZE' 'Bateria' "Bateria al $health% de capacidad de diseno" 'Considera reemplazo de bateria si la autonomia es insuficiente.' 'powercfg /batteryreport'
                        }
                    }
                }
            } catch { }
        } else {
            $batSummaryRows += [PSCustomObject]@{ Item='Bateria'; Valor='No detectada (equipo de escritorio o no disponible)' }
        }
        $script:BatSummaryRows = $batSummaryRows
        $script:BatHtmlPath = $batHtmlPath
        $script:KpiBattery = $kpiBattery
        $script:KpiBatColor = $kpiBatColor

        Write-SubStep "Consultando configuracion de volcado de memoria..."
        $crash = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\CrashControl'
        $memDiag = (Get-CimInstance Win32_ComputerSystem).AutomaticManagedPagefile
        $script:MemDiagRows = @(
            [PSCustomObject]@{ Item='Volcado (CrashDumpEnabled)'; Valor=$crash.CrashDumpEnabled; Detalle='3=Minidump, 1=Completo, 7=Automatico, 0=Ninguno' }
            [PSCustomObject]@{ Item='Ruta DumpFile'; Valor=$crash.DumpFile; Detalle='Ubicacion del volcado' }
            [PSCustomObject]@{ Item='MinidumpDir'; Valor=$crash.MinidumpDir; Detalle='Carpeta de minidumps' }
            [PSCustomObject]@{ Item='AutoReboot'; Valor=$crash.AutoReboot; Detalle='Reiniciar tras BSOD' }
            [PSCustomObject]@{ Item='Pagefile administrado por Windows'; Valor=$memDiag; Detalle='Recomendado en la mayoria de casos' }
        )

        Write-SubStep "Buscando minidumps y reportes WER..."
        $dmpPath = 'C:\Windows\Minidump'
        $dumpRows = @()
        if (Test-Path $dmpPath) {
            $dumps = Get-ChildItem -LiteralPath $dmpPath -Filter *.dmp | Sort-Object LastWriteTime -Descending | Select-Object -First 10
            foreach ($d in $dumps) { $dumpRows += [PSCustomObject]@{ Archivo=$d.Name; Fecha=$d.LastWriteTime.ToString('yyyy-MM-dd HH:mm'); Tamano_KB=[math]::Round($d.Length/1KB,0); Ruta=$d.FullName } }
        }
        $script:DumpRows = $dumpRows

        $werPath = 'C:\ProgramData\Microsoft\Windows\WER\ReportQueue'
        $crashRows = @()
        if (Test-Path $werPath) {
            $reports = Get-ChildItem -LiteralPath $werPath -Directory | Sort-Object LastWriteTime -Descending | Select-Object -First 10
            foreach ($r in $reports) {
                $name = $r.Name
                $faulting = ''
                if ($name -match '^(AppCrash|AppHang)_([^_]+)') { $faulting = $Matches[2] }
                $crashRows += [PSCustomObject]@{ Tipo=if($name -match '^AppCrash'){'AppCrash'}elseif($name -match '^AppHang'){'AppHang'}else{'Reporte'}; AppFault=$faulting; Carpeta=$name; Fecha=$r.LastWriteTime.ToString('yyyy-MM-dd HH:mm') }
            }
        }
        $script:CrashRows = $crashRows

        if ($dumpRows.Count -gt 0 -or $crashRows.Count -gt 0) {
            Add-Alert 'MEDIUM' 'Estabilidad' "Se encontraron minidumps ($($dumpRows.Count)) y/o reportes WER ($($crashRows.Count))."
            Add-Rec 'OPTIMIZE' 'Estabilidad' "Hay evidencias de crashes recientes" 'Revisa los minidumps con WinDbg/AppCrashView y actualiza drivers/app causante.' 'N/A'
        }

        return [pscustomobject]@{ Status='OK'; Warning=$false; Note="Bateria: $kpiBattery | Dumps: $($dumpRows.Count) | WER: $($crashRows.Count)" }
    }
    function Invoke-Module-Programs {
        Write-SubStep "Leyendo programas instalados (registro)..."
        $progRows = @()
        $paths = @(
            'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
            'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
            'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
        )
        $seen = @{}
        foreach ($p in $paths) {
            Get-ItemProperty -Path $p -ErrorAction SilentlyContinue | ForEach-Object {
                $name = [string]$_.DisplayName
                if (-not $name) { return }
                $key = "$name|$($_.DisplayVersion)"
                if ($seen.ContainsKey($key)) { return }
                $seen[$key] = $true
                $sizeMb = $null
                if ($_.EstimatedSize) { $sizeMb = [math]::Round(([double]$_.EstimatedSize / 1024), 1) }
                $progRows += [PSCustomObject]@{
                    Nombre    = $name
                    Version   = [string]$_.DisplayVersion
                    Editor    = [string]$_.Publisher
                    Tamano_MB = $sizeMb
                    Instalado = [string]$_.InstallDate
                }
            }
        }
        $progRows = @($progRows | Sort-Object Nombre | Select-Object -First 250)
        $script:ProgRows = $progRows
        return [pscustomobject]@{ Status='OK'; Warning=$false; Note="$($progRows.Count) programas (max 250)" }
    }
    function Invoke-Module-Events {
        Write-SubStep "Verificando indicadores de reinicio pendiente..."
        $pending = @()
        $checks = @(
            @{ Name='Component Based Servicing (CBS)'; Path='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'; Type='Key' },
            @{ Name='Windows Update RebootRequired'; Path='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'; Type='Key' },
            @{ Name='Pending File Rename Operations'; Path='HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager'; Value='PendingFileRenameOperations'; Type='Value' }
        )
        foreach ($c in $checks) {
            $exists = $false
            if ($c.Type -eq 'Key') { $exists = Test-Path -LiteralPath $c.Path }
            else {
                $v = (Get-ItemProperty -Path $c.Path -Name $c.Value -ErrorAction SilentlyContinue).$($c.Value)
                if ($v) { $exists = $true }
            }
            $pending += [PSCustomObject]@{
                Indicador = $c.Name
                Estado    = if ($exists) { 'PENDIENTE' } else { 'OK' }
                Detalle   = if ($exists) { 'Se requiere reinicio para completar cambios/actualizaciones' } else { 'Sin pendiente' }
            }
            if ($exists) {
                Add-Alert 'MEDIUM' 'Sistema' "Reinicio pendiente detectado: $($c.Name)." 'shutdown /r /t 120'
            }
        }
        $script:PendingRebootRows = $pending
        $pendingCount = @($pending | Where-Object { $_.Estado -eq 'PENDIENTE' }).Count
        if ($pendingCount -gt 0) {
            Add-Rec 'OPTIMIZE' 'Estabilidad' "Hay $pendingCount indicador(es) de reinicio pendiente" 'Reinicia el equipo para completar actualizaciones/cambios.' 'shutdown /r /t 120'
        }

        Write-SubStep "Leyendo eventos criticos recientes (Sistema/Aplicacion)..."
        $hours = [int]$script:Config.EventHours
        $since = (Get-Date).AddHours(-$hours)
        $eventRows = @()
        try {
            $events = Get-WinEvent -FilterHashtable @{ LogName='System','Application'; Level=1,2; StartTime=$since } -MaxEvents 40 -ErrorAction SilentlyContinue
            foreach ($ev in $events) {
                $msg = ($ev.Message -replace "\s+", ' ').Trim()
                $eventRows += [PSCustomObject]@{
                    Fecha   = $ev.TimeCreated.ToString('yyyy-MM-dd HH:mm')
                    Nivel   = $ev.LevelDisplayName
                    Origen  = $ev.ProviderName
                    Id      = $ev.Id
                    Mensaje = (Short-Text $msg 220)
                }
            }
        } catch { }
        $script:EventErrorRows = $eventRows
        $critCount = @($eventRows | Where-Object { $_.Nivel -match 'Critical|Critico' }).Count
        if ($critCount -gt 0) {
            Add-Alert 'MEDIUM' 'Eventos' "Se encontraron $critCount eventos criticos en las ultimas ${hours}h (System/Application)."
            Add-Rec 'OPTIMIZE' 'Estabilidad' "$critCount eventos criticos recientes" 'Revisa Visor de eventos para identificar origen (drivers, disco, servicios).' 'eventvwr.msc'
        }

        return [pscustomobject]@{ Status='OK'; Warning=($pendingCount -gt 0); Note="Pendiente reinicio: $pendingCount | Eventos crit/error: $($eventRows.Count)" }
    }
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
    # ---------------------------
    # Scoring / resumen
    # ---------------------------
    function Get-HealthScore {
        $score = 100
        foreach ($a in $script:Alerts) {
            switch ($a.Severity) {
                'HIGH'   { $score -= 10 }
                'MEDIUM' { $score -= 4 }
                'LOW'    { $score -= 1 }
                default  { $score -= 2 }
            }
        }
        if ($score -lt 0) { $score = 0 }
        $label = if ($score -ge 85) { 'Bueno' } elseif ($score -ge 65) { 'Regular' } else { 'Critico' }
        $color = if ($score -ge 85) { '#22c55e' } elseif ($score -ge 65) { '#f59e0b' } else { '#ef4444' }
        return [pscustomobject]@{ Score=$score; Label=$label; Color=$color }
    }

    function Get-GradeFromAlerts([object[]]$items) {
        $h = @($items | Where-Object { $_.Severity -eq 'HIGH' }).Count
        $m = @($items | Where-Object { $_.Severity -eq 'MEDIUM' }).Count
        if ($h -gt 0) { return [pscustomobject]@{ Text='Atencion'; Color='#ef4444' } }
        if ($m -gt 0) { return [pscustomobject]@{ Text='Revisar';  Color='#f59e0b' } }
        return [pscustomobject]@{ Text='OK'; Color='#22c55e' }
    }
    # ---------------------------
    # Export JSON / Markdown (sidecar)
    # ---------------------------
    function Build-JsonReport($Score, [string[]]$SkippedModules) {
        return [ordered]@{
            meta = [ordered]@{
                version = $script:Version
                generated = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
                computer = $script:HostName
                user = $script:UserName
                profile = $script:Config.ProfileName
                durationSeconds = [Math]::Round(((Get-Date)-$script:StartTime).TotalSeconds,1)
                score = $Score.Score
                scoreLabel = $Score.Label
                skippedModules = @($SkippedModules)
            }
            alerts = @($script:Alerts)
            recommendations = @($script:Recommendations)
            system = @($script:SysRows)
            temperatures = @($script:Temps)
            security = @($script:SecRows)
            network = [ordered]@{ adapters=@($script:AdapterRows); ip=@($script:IpRows); ping=@($script:LinkRows) }
            storage = [ordered]@{ disks=@($script:DiskRows); volumes=@($script:VolRows) }
            events = @($script:EventErrorRows)
        }
    }

    function Build-MarkdownReport($Score, [string[]]$SkippedModules) {
        $sb = [System.Text.StringBuilder]::new()
        [void]$sb.AppendLine("# PC Diagnostics - $($script:HostName)")
        [void]$sb.AppendLine("")
        [void]$sb.AppendLine("- Generado: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
        [void]$sb.AppendLine("- Perfil: $($script:Config.ProfileName)")
        [void]$sb.AppendLine("- Score: $($Score.Score)/100 ($($Score.Label))")
        [void]$sb.AppendLine("- Alertas: HIGH=$(@($script:Alerts|?{$_.Severity -eq 'HIGH'}).Count) MEDIUM=$(@($script:Alerts|?{$_.Severity -eq 'MEDIUM'}).Count) LOW=$(@($script:Alerts|?{$_.Severity -eq 'LOW'}).Count)")
        if ($SkippedModules.Count -gt 0) { [void]$sb.AppendLine("- Modulos omitidos: $($SkippedModules -join ', ')") }
        [void]$sb.AppendLine("")
        [void]$sb.AppendLine("## Alertas")
        foreach($a in $script:Alerts){ [void]$sb.AppendLine("- [$($a.Severity)] $($a.Category): $($a.Details)") }
        [void]$sb.AppendLine("")
        [void]$sb.AppendLine("## Recomendaciones")
        foreach($r in $script:Recommendations){ [void]$sb.AppendLine("- [$($r.Priority)] $($r.Area): $($r.Action)") }
        return $sb.ToString()
    }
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
        $skippedHtml = if ($SkippedModules.Count -gt 0) { "<span class='meta-warn'>Omitidos: $(Esc ($SkippedModules -join ', '))</span>" } else { "<span class='meta-ok'>Todos los modulos ejecutados</span>" }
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

        $diskHtml = Render-Table $script:DiskRows @('Disco','Tipo','Bus','Tamano','Salud','Temp','ErroresLec','Desgaste','HorasEnc','Motivo') 'Sin datos de discos.'
        $volHtml = Render-Table $script:VolRows @('Letra','Etiqueta','FileSystem','Tamano_GB','Libre_GB','Usado_Pct','Salud','TRIM') 'Sin volumenes.'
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
  .ai-row { display:grid; gap:6px; }
  .ai-row.grow { height:100%; }
  .ai-row label { font-size:12px; color:var(--muted); font-weight:700; letter-spacing:.2px; }
  .ai-row input, .ai-row select, .ai-row textarea { width:100%; background:var(--bg2); color:var(--text); border:1px solid var(--border); border-radius:10px; padding:10px 12px; font-size:13px; font-family:inherit; }
  .ai-row input:focus, .ai-row select:focus, .ai-row textarea:focus { outline:none; border-color:var(--accent); }
  .ai-row textarea { min-height:110px; resize:vertical; line-height:1.5; }
  .ai-actions { display:flex; flex-wrap:wrap; gap:8px; }
  .ai-status { font-size:12px; color:var(--muted); padding:10px 12px; background:var(--bg2); border:1px solid var(--border); border-radius:10px; white-space:pre-wrap; }
  .ai-response { background:var(--bg2); border:1px solid var(--border); border-radius:12px; padding:20px 22px; overflow:auto; font-size:14.5px; line-height:1.75; }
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
      <a href="#sec-resumen">$($ico.info) Resumen</a>
      <a href="#sec-alertas">$($ico.alert) Alertas ($($script:Alerts.Count))</a>
      <a href="#sec-recs">$($ico.check) Recomendaciones ($($script:Recommendations.Count))</a>
      <a href="#sec-sistema">$($ico.cpu) Sistema / BIOS</a>
      <a href="#sec-licencias">$($ico.key) Licencias</a>
      <a href="#sec-seguridad">$($ico.shield) Seguridad</a>
      <a href="#sec-privacidad">$($ico.user) Privacidad / Servicios</a>
      <a href="#sec-hardware">$($ico.cpu) Hardware</a>
      <a href="#sec-drivers">$($ico.tool) Drivers / PnP</a>
      <a href="#sec-storage">$($ico.disk) Discos / Almacenamiento</a>
      <a href="#sec-red">$($ico.net) Red / Ping</a>
      <a href="#sec-puertos">$($ico.plug) Puertos / Conexiones</a>
      <a href="#sec-procesos">$($ico.proc) Procesos / Inicio</a>
      <a href="#sec-cuentas">$($ico.user) Cuentas / Updates</a>
      <a href="#sec-energia">$($ico.bolt) Energia / Bateria / Dumps</a>
      <a href="#sec-eventos">$($ico.clock) Eventos / Reinicio</a>
      <a href="#sec-persistencia">$($ico.bug) Tareas / Shares / Hosts</a>
      <a href="#sec-programas">$($ico.doc) Programas</a>
      <a href="#sec-config">$($ico.tool) Config / Ejecucion</a>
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
      <div class="kpi" style="--k:$tempColor" onclick="jumpTo('sec-sistema')">
        <div class="kpi-head"><div class="kpi-label">Temperatura max</div><div class="kpi-icon">$($ico.temp)</div></div>
        <div class="kpi-value">$kpiTemp</div>
        <div class="kpi-sub">Sensores ACPI/termicos</div>
      </div>
      <div class="kpi" style="--k:$ramColor" onclick="jumpTo('sec-hardware')">
        <div class="kpi-head"><div class="kpi-label">Uso de RAM</div><div class="kpi-icon">$($ico.cpu)</div></div>
        <div class="kpi-value">$($script:RamUsedPct)%</div>
        <div class="kpi-sub">$($script:RamUsedGB) / $($script:RamTotalGB) GB</div>
      </div>
      <div class="kpi" style="--k:$($script:KpiNetColor)" onclick="jumpTo('sec-red')">
        <div class="kpi-head"><div class="kpi-label">Red / Ping</div><div class="kpi-icon">$($ico.net)</div></div>
        <div class="kpi-value">$($script:KpiNetStatus)</div>
        <div class="kpi-sub">Gateway: $(Esc $gw)</div>
      </div>
      <div class="kpi" style="--k:$($script:KpiBatColor)" onclick="jumpTo('sec-energia')">
        <div class="kpi-head"><div class="kpi-label">Bateria</div><div class="kpi-icon">$($ico.bolt)</div></div>
        <div class="kpi-value">$($script:KpiBattery)</div>
        <div class="kpi-sub">Salud estimada</div>
      </div>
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

    <section class="section" id="sec-sistema">
      <div class="sec-hdr" onclick="toggleSection('sec-sistema')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-sistema">&#9660;</span><div class="sec-icon">$($ico.cpu)</div><h2>Sistema, BIOS y termicas</h2><span class="sec-count">info</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-sistema')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-sistema">
        $sysHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Sensores termicos</h3>
        $tempsHtml
      </div>
    </section>

    <section class="section" id="sec-licencias">
      <div class="sec-hdr" onclick="toggleSection('sec-licencias')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-licencias">&#9660;</span><div class="sec-icon">$($ico.key)</div><h2>Licencias y activacion</h2><span class="sec-count">$($script:LicenseRows.Count)</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-licencias')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-licencias">
        <div class="note">Las claves se muestran enmascaradas/ocultables. La copia puede respetar el modo privacidad.</div>
        $licHtml
      </div>
    </section>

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

    <section class="section" id="sec-drivers">
      <div class="sec-hdr" onclick="toggleSection('sec-drivers')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-drivers">&#9660;</span><div class="sec-icon">$($ico.tool)</div><h2>Drivers y dispositivos (PnP)</h2><span class="sec-count">$($script:PnpErr.Count) errores</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-drivers')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-drivers">
        $pnpHtml
      </div>
    </section>

    <section class="section" id="sec-storage">
      <div class="sec-hdr" onclick="toggleSection('sec-storage')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-storage">&#9660;</span><div class="sec-icon">$($ico.disk)</div><h2>Discos, SMART, volumenes y limpieza</h2><span class="sec-count">$($script:DiskRows.Count) discos</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-storage')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-storage">
        <h3 style="margin:0 0 8px;font-size:13px;color:var(--accent);">Discos fisicos</h3>
        $diskHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Volumenes</h3>
        $volHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Espacio temporal (estimado)</h3>
        $junkHtml
      </div>
    </section>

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

    <section class="section" id="sec-puertos">
      <div class="sec-hdr" onclick="toggleSection('sec-puertos')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-puertos">&#9660;</span><div class="sec-icon">$($ico.plug)</div><h2>Puertos y conexiones</h2><span class="sec-count">$($script:ListenRows.Count) listen</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-puertos')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-puertos">
        <h3 style="margin:0 0 8px;font-size:13px;color:var(--accent);">Puertos en escucha (TCP)</h3>
        $listenHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Conexiones establecidas (TCP)</h3>
        $estHtml
      </div>
    </section>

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

    <section class="section" id="sec-eventos">
      <div class="sec-hdr" onclick="toggleSection('sec-eventos')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-eventos">&#9660;</span><div class="sec-icon">$($ico.clock)</div><h2>Eventos criticos y reinicio pendiente</h2><span class="sec-count">$($script:EventErrorRows.Count) eventos</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-eventos')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-eventos">
        <h3 style="margin:0 0 8px;font-size:13px;color:var(--accent);">Reinicio pendiente</h3>
        $pendingHtml
        <h3 style="margin:14px 0 8px;font-size:13px;color:var(--accent);">Eventos criticos/error recientes</h3>
        $eventsHtml
      </div>
    </section>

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

    <section class="section" id="sec-programas">
      <div class="sec-hdr" onclick="toggleSection('sec-programas')"><div class="sec-title-wrap"><span class="chev" id="chev-sec-programas">&#9660;</span><div class="sec-icon">$($ico.doc)</div><h2>Programas instalados</h2><span class="sec-count">$($script:ProgRows.Count)</span></div><div class="sec-actions"><button class="copy-btn" onclick="event.stopPropagation();copySection('sec-programas')">Copiar</button></div></div>
      <div class="sec-body" id="body-sec-programas">
        $progHtml
      </div>
    </section>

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
    # ---------------------------
    # Ejecucion principal
    # ---------------------------
    function Invoke-Main {
        Initialize-Ui
        $run = Show-MainMenu
        if (-not $run) {
            Write-UiLine "Operacion cancelada por el usuario." Yellow
            return 1
        }

        # Reset de estado para permitir re-ejecuciones en la misma sesion
        $script:Alerts.Clear()
        $script:Recommendations.Clear()
        $script:StepResults.Clear()
        $script:StartTime = Get-Date
        $script:Stamp = Get-Date -Format 'yyyy-MM-dd_HH-mm'
        $script:OutFolder = Resolve-OutputFolder
        $script:OutHtml = Join-Path $script:OutFolder "PC_Diagnostics_$($script:Stamp).html"
        $script:OutJson = Join-Path $script:OutFolder "PC_Diagnostics_$($script:Stamp).json"
        $script:OutMd   = Join-Path $script:OutFolder "PC_Diagnostics_$($script:Stamp).md"
        $script:BatFile = Join-Path $env:TEMP "battery_$($script:Stamp).html"
        $script:ProcMap = @{}
        $script:Temps = @(); $script:MaxTempC = 0; $script:SysRows = @(); $script:LicenseRows = @()
        $script:SecRows = @(); $script:CustomRoots = @(); $script:FwAllowRules = @()
        $script:TelemetryRows = @(); $script:CoreSvcRows = @(); $script:PrivacyRows = @()
        $script:CpuRows = @(); $script:RamRows = @(); $script:PagefileRows = @(); $script:GpuRows = @()
        $script:PnpErr = @(); $script:DiskRows = @(); $script:VolRows = @(); $script:JunkRows = @(); $script:TotalJunkMB = 0
        $script:AdapterRows = @(); $script:IpRows = @(); $script:RouteRows = @(); $script:WifiProfiles = @(); $script:NetDiag = ''
        $script:LinkRows = @(); $script:KpiNetStatus = 'N/A'; $script:KpiNetColor = '#64748b'
        $script:ListenRows = @(); $script:EstRows = @(); $script:TopProc = @(); $script:StartupRows = @(); $script:SvcRows = @()
        $script:LocalUsers = @(); $script:LocalAdmins = @(); $script:UpdateRows = @(); $script:PathUser=''; $script:PathSystem=''
        $script:PowerRows = @(); $script:BatSummaryRows = @(); $script:BatHtmlPath=''; $script:KpiBattery='N/A'; $script:KpiBatColor='#64748b'; $script:MemDiagRows=@()
        $script:DumpRows = @(); $script:CrashRows = @(); $script:EventErrorRows = @(); $script:ProgRows = @()
        $script:ScheduledRows = @(); $script:ShareRows = @(); $script:HostsRows = @(); $script:ProxyRows = @(); $script:PendingRebootRows = @()

        # Preparar lista de modulos activos
        $selected = @($script:Modules | Where-Object { $_.Enabled })
        if ($selected.Count -eq 0) {
            try { Clear-Host } catch { }
            Write-UiLine ''
            Write-UiLine '  =====================================================' Yellow
            Write-UiLine '  NO HAY MODULOS SELECCIONADOS' Yellow
            Write-UiLine '  =====================================================' Yellow
            Write-UiLine ''
            Write-UiLine '  Activa al menos un modulo antes de iniciar.' White
            Write-UiLine '  - Opcion 2: Perfil Completo (reactiva todo)' Gray
            Write-UiLine '  - Opcion 7: Personalizar modulos (A = activar todos)' Gray
            Write-UiLine ''
            try { [Console]::CursorVisible = $true } catch { }
            try { Read-Host '  Presiona Enter para volver al menu' | Out-Null } catch { Start-Sleep -Seconds 2 }
            return 2
        }

        # Si el usuario desactivo el modulo de red, forzar ping off para coherencia
        $netSelected = @($selected | Where-Object { $_.Id -eq 'network' }).Count -gt 0
        if (-not $netSelected) { $script:Config.PingEnabled = $false }

        Write-UiBanner
        Show-ConfigSummary
        Write-SectionTitle "Ejecutando diagnostico"
        Write-UiLine ("  Iniciando {0} modulo(s)..." -f $selected.Count) Gray
        Write-UiLine ''

        $total = $selected.Count
        $index = 0
        $script:StepResults.Clear()

        foreach ($mod in $selected) {
            $index++
            $name = $mod.Name
            $result = $null
            switch ($mod.Id) {
                'system'      { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-System } }
                'licenses'    { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Licenses } }
                'security'    { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Security } }
                'telemetry'   { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Telemetry } }
                'hardware'    { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Hardware } }
                'drivers'     { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Drivers } }
                'storage'     { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Storage } }
                'network'     { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Network } }
                'ports'       { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Ports } }
                'processes'   { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Processes } }
                'accounts'    { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Accounts } }
                'power'       { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Power } }
                'programs'    { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Programs } }
                'events'      { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Events } }
                'persistence' { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-Persistence } }
                default       { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { return [pscustomobject]@{ Status='SKIP'; Note='Modulo desconocido' } } }
            }
            $script:StepResults.Add([pscustomobject]@{
                Id=$mod.Id; Nombre=$name; Estado=(Get-Prop $result 'Status' 'OK'); Nota=(Get-Prop $result 'Note' '')
            })
        }

        # Modulos omitidos (para el reporte)
        $skipped = @($script:Modules | Where-Object { -not $_.Enabled } | ForEach-Object { $_.Name })

        Write-UiLine ''
        Write-SectionTitle "Generando reporte"

        $score = Get-HealthScore
        $html = Build-HtmlReport -Score $score -SkippedModules $skipped
        [System.IO.File]::WriteAllText($script:OutHtml, $html, [System.Text.UTF8Encoding]::new($false))

        if ($script:Config.ExportJson) {
            $jsonObj = Build-JsonReport -Score $score -SkippedModules $skipped
            $json = $jsonObj | ConvertTo-Json -Depth 8
            [System.IO.File]::WriteAllText($script:OutJson, $json, [System.Text.UTF8Encoding]::new($false))
        }
        if ($script:Config.ExportMd) {
            $md = Build-MarkdownReport -Score $score -SkippedModules $skipped
            [System.IO.File]::WriteAllText($script:OutMd, $md, [System.Text.UTF8Encoding]::new($false))
        }

        $elapsed = [Math]::Round(((Get-Date) - $script:StartTime).TotalSeconds, 1)
        $high = @($script:Alerts | Where-Object { $_.Severity -eq 'HIGH' }).Count
        $med  = @($script:Alerts | Where-Object { $_.Severity -eq 'MEDIUM' }).Count
        $low  = @($script:Alerts | Where-Object { $_.Severity -eq 'LOW' }).Count

        Write-UiLine ("  Reporte HTML: {0}" -f $script:OutHtml) Green
        if ($script:Config.ExportJson) { Write-UiLine ("  Reporte JSON: {0}" -f $script:OutJson) Gray }
        if ($script:Config.ExportMd)   { Write-UiLine ("  Reporte MD  : {0}" -f $script:OutMd) Gray }
        Write-UiLine ''
        Write-UiLine ("  Resumen: Score {0}/100 ({1}) | Alertas: {2} HIGH, {3} MEDIUM, {4} LOW | Tiempo: {5}s" -f $score.Score, $score.Label, $high, $med, $low, $elapsed) White
        Write-UiLine ''

        if ($script:Config.OpenHtml) {
            try { Start-Process $script:OutHtml | Out-Null } catch { }
        }

        # Menu post-ejecucion (mantener ventana interactiva)
        if ((Get-EffectiveUiMode) -eq 'Tui') {
            try {
                $postResult = Show-PostRunMenuTui -Score $score -SkippedModules $skipped
                return $postResult
            } catch {
                Disable-Tui
                Write-UiLine "  TUI no disponible, usando menu clasico..." DarkYellow; Write-UiLine ("  Motivo: {0}" -f (Short-Text $_.Exception.Message 120)) DarkGray
            }
        }

        while ($true) {
            Write-SectionTitle "Que deseas hacer ahora?"
            Write-UiLine "  1. Abrir reporte HTML" White
            Write-UiLine "  2. Abrir carpeta del reporte" White
            Write-UiLine "  3. Exportar JSON ahora" White
            Write-UiLine "  4. Exportar Markdown ahora" White
            Write-UiLine "  5. Ejecutar otro diagnostico (volver al menu)" Green
            Write-UiLine "  0. Salir" DarkGray
            $post = Read-Host "  Selecciona una opcion [0]"
            if ($null -eq $post -or $post.Trim() -eq '' -or $post.Trim() -eq '0') { break }
            switch ($post.Trim()) {
                '1' {
                    try { Start-Process $script:OutHtml | Out-Null; Write-UiLine "  Abriendo reporte..." Gray } catch { Write-UiLine "  No se pudo abrir el reporte." Yellow }
                }
                '2' {
                    try { Start-Process explorer.exe "/select,`"$($script:OutHtml)`"" | Out-Null } catch { Write-UiLine "  No se pudo abrir la carpeta." Yellow }
                }
                '3' {
                    try {
                        $jsonObj = Build-JsonReport -Score $score -SkippedModules $skipped
                        $json = $jsonObj | ConvertTo-Json -Depth 8
                        [System.IO.File]::WriteAllText($script:OutJson, $json, [System.Text.UTF8Encoding]::new($false))
                        Write-UiLine ("  JSON exportado: {0}" -f $script:OutJson) Green
                    } catch { Write-UiLine "  Error exportando JSON: $($_.Exception.Message)" Yellow }
                }
                '4' {
                    try {
                        $md = Build-MarkdownReport -Score $score -SkippedModules $skipped
                        [System.IO.File]::WriteAllText($script:OutMd, $md, [System.Text.UTF8Encoding]::new($false))
                        Write-UiLine ("  Markdown exportado: {0}" -f $script:OutMd) Green
                    } catch { Write-UiLine "  Error exportando MD: $($_.Exception.Message)" Yellow }
                }
                '5' {
                    Write-UiLine ''
                    Write-UiLine "  Reiniciando..." Cyan
                    # reset estado
                    $script:Alerts.Clear()
                    $script:Recommendations.Clear()
                    $script:StepResults.Clear()
                    $script:StartTime = Get-Date
                    return 2
                }
                default { break }
            }
        }
        try { [Console]::CursorVisible = $true } catch { }
        return 0
    }
    # ---------------------------
    # Punto de entrada
    # ---------------------------
    $exitCode = 0
    do {
        $exitCode = Invoke-Main
    } while ($exitCode -eq 2)
    exit $exitCode
}
catch {
    Write-Host ""
    Write-Host "[ERROR CRITICO] $($_.Exception.Message)" -ForegroundColor Red
    Write-Host $_.ScriptStackTrace -ForegroundColor DarkGray
    try {
        $errPath = Join-Path $env:TEMP ("pc_diag_error_" + (Get-Date -Format 'yyyyMMdd_HHmmss') + ".log")
        "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $($_.Exception.Message)`r`n$($_.ScriptStackTrace)" | Out-File -LiteralPath $errPath -Encoding UTF8
        Write-Host "Log: $errPath" -ForegroundColor DarkYellow
    } catch { }
    exit 1
}
