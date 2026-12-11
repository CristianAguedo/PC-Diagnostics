# Módulo 4 · Telemetría, privacidad y servicios

- **Id:** `telemetry`
- **Función:** `Invoke-Module-Telemetry`
- **Archivo:** [`src/modules/04-telemetry.ps1`](../../src/modules/04-telemetry.ps1)
- **Área:** Privacidad
- **Tiempo:** rápido
- **Perfiles:** Completo, Rápido, Solo seguridad

---

## Para qué sirve

Muestra el estado de los servicios de telemetría y de los servicios core de Windows, junto con la configuración de privacidad del equipo. No genera alertas por sí mismo: es un módulo **informativo** para decidir si ajustar privacidad o investigar servicios detenidos.

## Qué recopila

### Servicios de telemetría

| Servicio | Descripción |
|---|---|
| `DiagTrack` | Experiencias de usuario y telemetría conectada |
| `dmwappushservice` | Enrutamiento WAP Push |
| `WerSvc` | Informe de errores de Windows |
| `PcaSvc` | Asistente de compatibilidad de programas |

Para cada uno: estado (`Running`/`Stopped`) y modo de inicio.

### Servicios core

`wuauserv`, `BITS`, `CryptSvc`, `Dhcp`, `Dnscache`, `EventLog`, `Schedule`, `WinDefend`.

### Configuración de privacidad

| Ajuste | Fuente |
|---|---|
| Nivel de telemetría (`AllowTelemetry`) | Política HKLM o preferencia |
| ID de publicidad | `HKCU\...\AdvertisingInfo` |
| Historial de actividad / Timeline | `EnableActivityFeed` |
| Experiencias personalizadas | `TailoredExperiencesWithDiagnosticDataEnabled` |
| Ubicación global | `ConsentStore\location` |

### Niveles de telemetría

| Valor | Descripción |
|---|---|
| 0 | Seguridad / Off (Enterprise/Edu) |
| 1 | Básico / diagnóstico requerido |
| 2 | Mejorado |
| 3 | Completo / diagnóstico opcional |
| — | Por defecto de Windows |

## Alertas

Este módulo **no llama a `Add-Alert`**. La interpretación es manual.

## Cómo interpretarlo

- **Servicios core detenidos** pueden explicar fallos de actualización, DNS, DHCP, eventos o protección.
- **Telemetría en 0** es habitual en entornos gestionados; en Home puede no aplicarse.
- **ID de publicidad habilitado** y **Timeline habilitado** son ajustes de privacidad, no fallos de seguridad.
- **Ubicación permitida** puede ser necesaria para apps de mapas/clima.

## Limitaciones

- Los valores pueden depender de políticas de grupo y de la edición de Windows.
- Un servicio detenido puede ser intencional (optimización) o un problema; el reporte no distingue el motivo.

## Buenas prácticas

- No desactives servicios core para “optimizar” sin entender el impacto.
- Si tu organización exige telemetría en 0, verifica que la política esté aplicada correctamente.
- Usa este módulo junto con `security` para una visión completa de hardening y privacidad.
