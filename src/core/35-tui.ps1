    # ---------------------------
    # TUI ligera (opcional) + fallback clasico
    # ---------------------------
    $script:Tui = [pscustomobject]@{
        Supported          = $false
        Active             = $false
        LastError          = ''
        MouseApiReady      = $false
        MouseApiTried      = $false
        MouseApiError      = ''
        MouseEnabled       = $false
        MouseDepth         = 0
        OriginalConsoleMode = $null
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

    function Ensure-TuiMouseProp([string]$Name, $Value) {
        try {
            if ($null -eq $script:Tui) { return }
            if ($null -eq $script:Tui.PSObject.Properties[$Name]) {
                Add-Member -InputObject $script:Tui -NotePropertyName $Name -NotePropertyValue $Value -Force
            }
        } catch { }
    }

    function Ensure-TuiMouseApi {
        Ensure-TuiMouseProp 'MouseApiReady' $false
        Ensure-TuiMouseProp 'MouseApiTried' $false
        Ensure-TuiMouseProp 'MouseApiError' ''
        Ensure-TuiMouseProp 'MouseEnabled' $false
        Ensure-TuiMouseProp 'OriginalConsoleMode' $null
        if ($script:Tui.MouseApiReady) { return $true }
        if ($script:Tui.MouseApiTried) { return [bool]$script:Tui.MouseApiReady }
        $script:Tui.MouseApiTried = $true
        try {
            if (-not ("PCDConsoleInput" -as [type])) {
                $src = @"
using System;
using System.Runtime.InteropServices;
public static class PCDConsoleInput {
  const int STD_INPUT_HANDLE = -10;
  const uint ENABLE_MOUSE_INPUT = 0x0010;
  const uint ENABLE_QUICK_EDIT_MODE = 0x0040;
  const uint ENABLE_EXTENDED_FLAGS = 0x0080;
  const ushort KEY_EVENT = 0x0001;
  const ushort MOUSE_EVENT = 0x0002;
  [DllImport("kernel32.dll", SetLastError=true)] static extern IntPtr GetStdHandle(int nStdHandle);
  [DllImport("kernel32.dll", SetLastError=true)] static extern bool GetConsoleMode(IntPtr hConsoleHandle, out uint lpMode);
  [DllImport("kernel32.dll", SetLastError=true)] static extern bool SetConsoleMode(IntPtr hConsoleHandle, uint dwMode);
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)] static extern bool ReadConsoleInput(IntPtr hConsoleInput, [Out] INPUT_RECORD[] lpBuffer, uint nLength, out uint lpNumberOfEventsRead);
  [StructLayout(LayoutKind.Sequential)] public struct COORD { public short X; public short Y; public COORD(short x, short y){X=x;Y=y;} }
  [StructLayout(LayoutKind.Sequential)] public struct KEY_EVENT_RECORD { public uint bKeyDown; public ushort wRepeatCount; public ushort wVirtualKeyCode; public ushort wVirtualScanCode; public char UnicodeChar; public uint dwControlKeyState; }
  [StructLayout(LayoutKind.Sequential)] public struct MOUSE_EVENT_RECORD { public COORD dwMousePosition; public uint dwButtonState; public uint dwControlKeyState; public uint dwEventFlags; }
  [StructLayout(LayoutKind.Explicit)] public struct EVENT_UNION {
    [FieldOffset(0)] public KEY_EVENT_RECORD KeyEvent;
    [FieldOffset(0)] public MOUSE_EVENT_RECORD MouseEvent;
  }
  [StructLayout(LayoutKind.Sequential)] public struct INPUT_RECORD { public ushort EventType; public EVENT_UNION Event; }
  public static uint GetMode() { IntPtr h = GetStdHandle(STD_INPUT_HANDLE); uint mode=0; GetConsoleMode(h, out mode); return mode; }
  public static bool EnableMouse() {
    IntPtr h = GetStdHandle(STD_INPUT_HANDLE); uint mode;
    if (!GetConsoleMode(h, out mode)) return false;
    uint newMode = (mode | ENABLE_MOUSE_INPUT | ENABLE_EXTENDED_FLAGS) & ~ENABLE_QUICK_EDIT_MODE;
    return SetConsoleMode(h, newMode);
  }
  public static bool RestoreMode(uint mode) { IntPtr h = GetStdHandle(STD_INPUT_HANDLE); return SetConsoleMode(h, mode); }
  public class InputEvent {
    public string Kind = "None";
    public string Key = "";
    public char Char = '\0';
    public bool KeyDown = false;
    public int MouseX = -1;
    public int MouseY = -1;
    public int ButtonState = 0;
    public int EventFlags = 0;
  }
  public static InputEvent ReadEvent() {
    IntPtr h = GetStdHandle(STD_INPUT_HANDLE);
    INPUT_RECORD[] buf = new INPUT_RECORD[1]; uint read = 0;
    InputEvent ev = new InputEvent();
    if (!ReadConsoleInput(h, buf, 1, out read) || read == 0) return ev;
    INPUT_RECORD rec = buf[0];
    if (rec.EventType == KEY_EVENT) {
      ev.Kind = "Key"; ev.KeyDown = rec.Event.KeyEvent.bKeyDown != 0;
      ev.Char = rec.Event.KeyEvent.UnicodeChar;
      try { ev.Key = ((ConsoleKey)rec.Event.KeyEvent.wVirtualKeyCode).ToString(); } catch { ev.Key = ""; }
      return ev;
    }
    if (rec.EventType == MOUSE_EVENT) {
      ev.Kind = "Mouse";
      ev.MouseX = rec.Event.MouseEvent.dwMousePosition.X;
      ev.MouseY = rec.Event.MouseEvent.dwMousePosition.Y;
      ev.ButtonState = (int)rec.Event.MouseEvent.dwButtonState;
      ev.EventFlags = (int)rec.Event.MouseEvent.dwEventFlags;
      return ev;
    }
    ev.Kind = "Other";
    return ev;
  }
}
"@
                Add-Type -TypeDefinition $src -Language CSharp -ErrorAction Stop | Out-Null
            }
            $script:Tui.MouseApiReady = $true
        } catch {
            $script:Tui.MouseApiReady = $false
            $script:Tui.MouseApiError = $_.Exception.Message
        }
        return [bool]$script:Tui.MouseApiReady
    }

    function Enable-TuiMouse {
        try {
            if (-not (Ensure-TuiMouseApi)) { return $false }
            Ensure-TuiMouseProp 'MouseDepth' 0
            if (-not $script:Tui.OriginalConsoleMode) {
                try { $script:Tui.OriginalConsoleMode = [PCDConsoleInput]::GetMode() } catch { }
            }
            $ok = [PCDConsoleInput]::EnableMouse()
            if ($ok) {
                $script:Tui.MouseEnabled = $true
                $script:Tui.MouseDepth = [int]$script:Tui.MouseDepth + 1
            }
            return [bool]$ok
        } catch { $script:Tui.MouseEnabled = $false; return $false }
    }

    function Disable-TuiMouse {
        try {
            Ensure-TuiMouseProp 'MouseDepth' 0
            $script:Tui.MouseDepth = [Math]::Max(0, [int]$script:Tui.MouseDepth - 1)
            if ([int]$script:Tui.MouseDepth -gt 0) {
                # Still inside nested TUI menu; keep mouse enabled.
                try { [PCDConsoleInput]::EnableMouse() | Out-Null; $script:Tui.MouseEnabled = $true } catch { }
                return
            }
            if ($script:Tui.MouseApiReady -and $script:Tui.OriginalConsoleMode) {
                [PCDConsoleInput]::RestoreMode([uint32]$script:Tui.OriginalConsoleMode) | Out-Null
            }
        } catch { }
        try { $script:Tui.MouseEnabled = $false } catch {}
    }
    function Read-TuiInputEvent {
        # Returns normalized hashtable: @{ Kind='Key'/'Mouse'; Key=...; Char=...; MouseX=..; MouseY=..; Click=$true/$false; Wheel=1/-1/0 }
        if ($script:Tui.MouseEnabled -and (Ensure-TuiMouseApi)) {
            while ($true) {
                $ev = [PCDConsoleInput]::ReadEvent()
                if ($null -eq $ev) { return @{ Kind='None' } }
                if ($ev.Kind -eq 'Key') {
                    if (-not $ev.KeyDown) { continue }
                    $k = [string]$ev.Key
                    $ch = [char]$ev.Char
                    # Normalizar Enter/Escape/Arrows ya vienen como nombres de ConsoleKey
                    return @{ Kind='Key'; Key=$k; Char=$ch }
                }
                if ($ev.Kind -eq 'Mouse') {
                    $flags = [int]$ev.EventFlags
                    $btn = [int]$ev.ButtonState
                    # Wheel
                    if ($flags -eq 0x0004) {
                        $hi = ([int]$btn -shr 16) -band 0xFFFF
                        $delta = if ($hi -ge 0x8000) { $hi - 0x10000 } else { $hi }
                        if ($delta -gt 0) { return @{ Kind='Mouse'; MouseX=$ev.MouseX; MouseY=$ev.MouseY; Click=$false; Wheel=1 } }
                        if ($delta -lt 0) { return @{ Kind='Mouse'; MouseX=$ev.MouseX; MouseY=$ev.MouseY; Click=$false; Wheel=-1 } }
                        continue
                    }
                    # Left button press (no move, no double click required)
                    if ($flags -eq 0 -and ($btn -band 0x0001) -ne 0) {
                        return @{ Kind='Mouse'; MouseX=$ev.MouseX; MouseY=$ev.MouseY; Click=$true; Wheel=0 }
                    }
                    # ignore move/right/double etc
                    continue
                }
                # Other events: loop
            }
        }

        # Fallback: teclado only (ReadKey)
        $k = Read-TuiKey
        if ($null -eq $k) { return @{ Kind='None' } }
        $ch = $null; try { $ch = $k.KeyChar } catch { $ch = [char]0 }
        $name = ''; try { $name = [string]$k.Key } catch { $name = '' }
        return @{ Kind='Key'; Key=$name; Char=$ch }
    }
    function Invoke-TuiMenu {
        param(
            [string]$Title,
            [string[]]$InfoLines = @(),
            [object[]]$Items = @(),
            [int]$DefaultIndex = 0,
            [string]$Help = ''
        )
        $selected = $DefaultIndex
        if ($selected -lt 0) { $selected = 0 }
        if ($selected -ge $Items.Count) { $selected = [Math]::Max(0, $Items.Count - 1) }

        $mouseOn = Enable-TuiMouse
        $helpText = $Help
        if (-not $helpText) {
            $helpText = if ($mouseOn) { 'Flechas/Wheel mover  Enter/Click seleccionar  Esc volver' } else { 'Flechas mover  Enter seleccionar  Esc volver' }
        }

        $__result = $null
        try {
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

                $itemRows = @()
                for ($i = 0; $i -lt $Items.Count; $i++) {
                    $item = $Items[$i]
                    $label = [string]$item.Label
                    $prefix = if ($i -eq $selected) { ' > ' } else { '   ' }
                    $display = " $prefix$label"
                    $color = [ConsoleColor]::Gray
                    if ($item.Color) { $color = [ConsoleColor]$item.Color }
                    if ($i -eq $selected) { $color = [ConsoleColor]::Black; $bg = [ConsoleColor]::Cyan } else { $bg = $null }
                    $rowY = -1
                    try { $rowY = [Console]::CursorTop } catch { $rowY = -1 }
                    $itemRows += $rowY
                    if ($null -ne $bg) {
                        try {
                            $text = $display
                            if ($text.Length -gt ($width - 2)) { $text = $text.Substring(0, [Math]::Max(0, $width - 5)) + '...' }
                            $pad = [Math]::Max(0, $width - 2 - $text.Length)
                            [Console]::Write('|' )
                            $oldFg = [Console]::ForegroundColor; $oldBg = [Console]::BackgroundColor
                            [Console]::ForegroundColor = $color; [Console]::BackgroundColor = $bg
                            [Console]::Write($text + (' ' * $pad))
                            [Console]::ForegroundColor = $oldFg; [Console]::BackgroundColor = $oldBg
                            [Console]::WriteLine('|')
                        } catch {
                            Write-TuiRow -Text ("  $prefix$label") -Width $width -Color $color
                        }
                    } else {
                        Write-TuiRow -Text ("  $prefix$label") -Width $width -Color $color
                    }
                }

                Write-TuiBorder -Width $width -Char '-' -Color ([ConsoleColor]::DarkCyan)
                Write-TuiRow -Text ("  $helpText") -Width $width -Color ([ConsoleColor]::DarkGray)
                Write-TuiBorder -Width $width -Char '=' -Color ([ConsoleColor]::DarkCyan)

                $ev = Read-TuiInputEvent
                if ($null -eq $ev -or $ev.Kind -eq 'None') { continue }

                $__picked = $null
                if ($ev.Kind -eq 'Key') {
                    switch ([string]$ev.Key) {
                        'UpArrow'   { if ($selected -gt 0) { $selected-- } else { $selected = $Items.Count - 1 } }
                        'DownArrow' { if ($selected -lt ($Items.Count - 1)) { $selected++ } else { $selected = 0 } }
                        'Home'      { $selected = 0 }
                        'End'       { $selected = [Math]::Max(0, $Items.Count - 1) }
                        'Enter'     { $__picked = $Items[$selected].Value }
                        'Escape'    { $__picked = '__BACK__' }
                        default {
                            $ch = [string]$ev.Char
                            if ($ch) {
                                $u = $ch.ToUpperInvariant()
                                for ($j = 0; $j -lt $Items.Count; $j++) {
                                    if ($Items[$j].Hotkey -and ([string]$Items[$j].Hotkey).ToUpperInvariant() -eq $u) {
                                        $__picked = $Items[$j].Value
                                        break
                                    }
                                }
                            }
                        }
                    }
                } elseif ($ev.Kind -eq 'Mouse') {
                    if ($ev.Wheel -gt 0) {
                        if ($selected -gt 0) { $selected-- } else { $selected = $Items.Count - 1 }
                    } elseif ($ev.Wheel -lt 0) {
                        if ($selected -lt ($Items.Count - 1)) { $selected++ } else { $selected = 0 }
                    } elseif ($ev.Click) {
                        $clickedIndex = -1
                        for ($j = 0; $j -lt $itemRows.Count; $j++) {
                            if ([int]$itemRows[$j] -eq [int]$ev.MouseY) { $clickedIndex = $j; break }
                        }
                        if ($clickedIndex -ge 0) {
                            $selected = $clickedIndex
                            $__picked = $Items[$selected].Value
                        }
                    }
                }

                if ($null -ne $__picked) { $__result = $__picked; break }
            }
        } finally {
            if ($mouseOn) { Disable-TuiMouse }
        }
        return $__result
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


