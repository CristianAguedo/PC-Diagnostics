# Módulo 3 · Seguridad y vulnerabilidades

- **Id:** `security`
- **Función:** `Invoke-Module-Security`
- **Archivo:** [`src/modules/03-security.ps1`](../../src/modules/03-security.ps1)
- **Área:** Seguridad
- **Tiempo:** medio
- **Perfiles:** Completo, Rápido, Solo seguridad

---

## Para qué sirve

Es el módulo de auditoría de hardening. Revisa antivirus, firewall, protocolos legados, RDP, UAC, BitLocker, LSA, firma SMB, política de ejecución y certificados raíz no estándar. Genera la mayor parte de las alertas HIGH del diagnóstico.

## Qué recopila

| Control | Fuente |
|---|---|
| Defender: tiempo real, tamper protection, cloud/behavior, firmas | `Get-MpComputerStatus` |
| Antivirus registrados | `root\SecurityCenter2\AntiVirusProduct` |
| Exclusiones de Defender (rutas, procesos, extensiones) | `Get-MpPreference` |
| Firewall por perfil (dominio, privado, público) | `Get-NetFirewallProfile` |
| SMBv1 | `Get-SmbServerConfiguration` |
| PowerShell v2 | `Get-WindowsOptionalFeature` |
| RDP y NLA | Registro `Terminal Server` |
| UAC (`EnableLUA`) y SmartScreen | Registro |
| BitLocker por volumen | `Get-BitLockerVolume` |
| Firma SMB cliente/servidor | `Get-SmbClientConfiguration` / `Get-SmbServerConfiguration` |
| LSA Protection (`RunAsPPL`) | Registro `LSA` |
| Política de ejecución de PowerShell | `Get-ExecutionPolicy -List` |
| Certificados raíz no estándar | `Cert:\LocalMachine\Root` |
| Reglas de firewall entrantes permitidas (resumen) | `Get-NetFirewallRule` + filtros |

## Alertas y recomendaciones

| Condición | Severidad | Recomendación | Comando sugerido |
|---|---|---|---|
| Defender tiempo real desactivado | HIGH | Reactivar Defender | `Set-MpPreference -DisableRealtimeMonitoring $false` |
| Tamper Protection desactivado | MEDIUM | Activarlo en Seguridad de Windows | `start windowsdefender://threatsettings` |
| Exclusiones de Defender | HIGH | Revisar y quitar exclusiones innecesarias | N/A |
| Firewall deshabilitado en un perfil | HIGH | Activar el firewall | `Set-NetFirewallProfile -Profile <perfil> -Enabled True` |
| SMBv1 habilitado | HIGH | Deshabilitar SMBv1 | `Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force` |
| PowerShell v2 habilitado | MEDIUM | Deshabilitar el motor legado | `Disable-WindowsOptionalFeature -Online -FeatureName MicrosoftWindowsPowerShellV2Root -NoRestart` |
| RDP habilitado sin NLA | HIGH | Activar NLA o deshabilitar RDP | `Set-ItemProperty ... UserAuthentication -Value 1` |
| UAC deshabilitado | HIGH | Habilitar UAC | `Set-ItemProperty ... EnableLUA -Value 1` |
| Firma SMB del servidor no requerida | OPTIMIZE | Exigir firma en redes no confiables | `Set-SmbServerConfiguration -RequireSecuritySignature $true -Force` |
| LSA Protection no habilitada | OPTIMIZE | Habilitar si es compatible | N/A |
| Certificados raíz no estándar | MEDIUM | Verificar si son de proxy/AV corporativo | N/A |

## Cómo interpretarlo

- **Exclusiones**: pueden ser legítimas (AV corporativo, desarrollo) o una puerta trasera. Revísalas siempre.
- **SMBv1** es una vulnerabilidad histórica crítica; su presencia debe tratarse.
- **RDP sin NLA** es un riesgo alto si el puerto 3389 está expuesto.
- **Certificados raíz no estándar**: en empresas son comunes por inspección TLS; en un equipo doméstico merecen revisión.
- **BitLocker**: el módulo muestra estado y porcentaje; no fuerza el cifrado.

## Limitaciones

- Algunos cmdlets (`Get-MpComputerStatus`, `Get-BitLockerVolume`, `Get-NetFirewallRule`) requieren Administrador y pueden fallar en ediciones Home.
- La lista de certificados “no estándar” se basa en una lista de emisores conocidos; puede marcar CAs legítimas menos comunes.
- Las reglas de firewall se listan solo como resumen (máx. 40) y excluyen reglas comunes de Windows.

## Buenas prácticas

- No desactives Defender ni el firewall para “probar” sin una razón concreta.
- Antes de cambiar SMBv1 o RDP, verifica si algún equipo o aplicación legacy depende de ellos.
- Si hay exclusiones, documenta quién las creó y por qué.
