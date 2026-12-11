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
