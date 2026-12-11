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

