    # ---------------------------
    # Configuracion por defecto
    # ---------------------------
    $script:Config = [ordered]@{
        ProfileName   = 'Completo'
        OpenHtml      = $true
        ExportJson    = $false
        ExportMd      = $false
        OutputFolder  = ''
        PingEnabled   = $true
        PingTargets   = @()   # se llena luego con gateway + 1.1.1.1
        PingCount     = 30
        PingTimeoutMs = 1000
        PingDelayMs   = 350
        EventHours    = 24
        Deep          = $true
        UiMode        = 'Auto'  # Auto | Tui | Classic
        AiEnabled     = $true
        AiProvider    = 'gemini'
        AiModel       = 'gemini-3.5-flash-lite'
        AiApiKey      = ''      # por defecto vacio (carga manual en HTML). No se lee de .env automaticamente.
        AiEmbedKey    = $false  # si true, incrusta la key en el HTML generado (solo uso personal)
    }

    # Definicion de modulos (orden = orden de ejecucion)
    $script:Modules = @(
        [pscustomobject]@{ Id='system';      Name='Sistema, BIOS y sensores termicos';      Area='Sistema';      Enabled=$true;  Time='rapido' }
        [pscustomobject]@{ Id='licenses';    Name='Licencias y activacion';                Area='Sistema';      Enabled=$true;  Time='rapido' }
        [pscustomobject]@{ Id='security';    Name='Seguridad y vulnerabilidades';          Area='Seguridad';    Enabled=$true;  Time='medio'  }
        [pscustomobject]@{ Id='telemetry';   Name='Telemetria, privacidad y servicios';    Area='Privacidad';   Enabled=$true;  Time='rapido' }
        [pscustomobject]@{ Id='hardware';    Name='CPU, RAM, pagefile y GPU';              Area='Rendimiento';  Enabled=$true;  Time='rapido' }
        [pscustomobject]@{ Id='drivers';     Name='Drivers y errores de dispositivos';     Area='Hardware';     Enabled=$true;  Time='rapido' }
        [pscustomobject]@{ Id='storage';     Name='Discos, SMART, TRIM y limpieza';        Area='Almacenamiento';Enabled=$true; Time='medio'  }
        [pscustomobject]@{ Id='network';     Name='Red, Wi-Fi y prueba de estabilidad';    Area='Red';          Enabled=$true;  Time='variable'}
        [pscustomobject]@{ Id='ports';       Name='Puertos y conexiones activas';          Area='Red';          Enabled=$true;  Time='rapido' }
        [pscustomobject]@{ Id='processes';   Name='Procesos, inicio y servicios';          Area='Rendimiento';  Enabled=$true;  Time='medio'  }
        [pscustomobject]@{ Id='accounts';    Name='Usuarios, admins, updates y PATH';      Area='Sistema';      Enabled=$true;  Time='rapido' }
        [pscustomobject]@{ Id='power';       Name='Energia, bateria, dumps y crashes';     Area='Estabilidad';  Enabled=$true;  Time='medio'  }
        [pscustomobject]@{ Id='programs';    Name='Inventario de programas';               Area='Sistema';      Enabled=$true;  Time='medio'  }
        [pscustomobject]@{ Id='events';      Name='Eventos criticos y reinicio pendiente'; Area='Estabilidad';  Enabled=$true;  Time='medio'  }
        [pscustomobject]@{ Id='persistence'; Name='Tareas programadas, shares y hosts';    Area='Seguridad';    Enabled=$true;  Time='medio'  }
        [pscustomobject]@{ Id='deep';        Name='Diagnostico profundo (SFC/DISM) [LENTO]'; Area='Sistema';    Enabled=$false; Time='lento'  }
    )
