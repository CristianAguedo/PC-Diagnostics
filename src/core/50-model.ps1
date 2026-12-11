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
