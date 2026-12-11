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
