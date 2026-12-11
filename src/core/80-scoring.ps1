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
