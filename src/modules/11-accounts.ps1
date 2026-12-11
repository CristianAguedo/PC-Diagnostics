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

        Write-SubStep "Comprobando servicio Windows Update y políticas básicas..."
        try {
            $wua = Get-Service -Name wuauserv -ErrorAction SilentlyContinue
            if ($wua) {
                $status = [string]$wua.Status
                $start = [string]$wua.StartType
                $script:UpdateRows += [PSCustomObject]@{ KB = 'Servicio wuauserv'; Instalado = $status; Por = "Inicio: $start"; Tipo = 'Estado Windows Update' }
                if ($wua.Status -ne 'Running' -and $wua.StartType -eq 'Disabled') {
                    Add-Alert 'MEDIUM' 'Windows Update' 'El servicio Windows Update (wuauserv) esta deshabilitado.' 'Set-Service -Name wuauserv -StartupType Manual; Start-Service wuauserv'
                    Add-Rec 'OPTIMIZE' 'Actualizaciones' 'Servicio Windows Update deshabilitado' 'Habilita wuauserv para recibir parches de seguridad.' 'Set-Service -Name wuauserv -StartupType Manual; Start-Service wuauserv'
                }
            }
        } catch { }

        Write-SubStep "Buscando actualizaciones pendientes (Windows Update API)..."
        try {
            $session = New-Object -ComObject Microsoft.Update.Session
            $searcher = $session.CreateUpdateSearcher()
            $result = $searcher.Search("IsInstalled=0 and IsHidden=0")
            $pendingCount = 0
            try { $pendingCount = [int]$result.Updates.Count } catch { $pendingCount = 0 }
            $pendingTitles = @()
            for ($i=0; $i -lt $pendingCount -and $i -lt 8; $i++) {
                try { $pendingTitles += [string]$result.Updates.Item($i).Title } catch { }
            }
            $detail = if ($pendingTitles.Count -gt 0) { ($pendingTitles -join ' | ') } else { 'Sin títulos disponibles' }
            $script:UpdateRows += [PSCustomObject]@{ KB = 'Pendientes (WU API)'; Instalado = "$pendingCount pendiente(s)"; Por = 'Windows Update'; Tipo = $detail }
            if ($pendingCount -gt 0) {
                Add-Alert 'MEDIUM' 'Windows Update' "Hay $pendingCount actualizacion(es) pendiente(s) según Windows Update." 'start ms-settings:windowsupdate'
                Add-Rec 'OPTIMIZE' 'Actualizaciones' "$pendingCount actualizacion(es) pendiente(s)" 'Instala actualizaciones pendientes desde Windows Update.' 'start ms-settings:windowsupdate'
            }
        } catch {
            $script:UpdateRows += [PSCustomObject]@{ KB = 'Pendientes (WU API)'; Instalado = 'No disponible'; Por = 'Windows Update'; Tipo = "No se pudo consultar: $($_.Exception.Message)" }
        }

        Write-SubStep "Leyendo variables PATH..."
        $script:PathUser = [Environment]::GetEnvironmentVariable('Path','User')
        $script:PathSystem = [Environment]::GetEnvironmentVariable('Path','Machine')

        return [pscustomobject]@{ Status='OK'; Warning=$false; Note="Usuarios: $(@($users).Count) | Admins: $(@($admins).Count) | Hotfix: $(@($updateRows).Count)" }
    }
