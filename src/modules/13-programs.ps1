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
