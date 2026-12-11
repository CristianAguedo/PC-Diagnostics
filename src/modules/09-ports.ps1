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
