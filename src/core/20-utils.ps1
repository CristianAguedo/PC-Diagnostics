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
