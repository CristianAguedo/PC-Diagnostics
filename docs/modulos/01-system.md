# Módulo 1 · Sistema, BIOS y sensores térmicos

- **Id:** `system`
- **Función:** `Invoke-Module-System`
- **Archivo:** [`src/modules/01-system.ps1`](../../src/modules/01-system.ps1)
- **Área:** Sistema
- **Tiempo:** rápido
- **Perfiles:** Completo, Rápido, Solo seguridad, Solo hardware

---

## Para qué sirve

Es el módulo base del diagnóstico. Identifica el equipo, el firmware y el sistema operativo, y deja cargado el mapa de procesos que usan otros módulos. Además intenta leer sensores térmicos ACPI para detectar sobrecalentamiento.

## Qué recopila

| Dato | Fuente |
|---|---|
| Fabricante, modelo, SKU | `Win32_ComputerSystem` |
| Placa base y serial (enmascarado) | `Win32_BaseBoard` |
| Versión y fecha de BIOS, serial del sistema (enmascarado) | `Win32_BIOS` |
| Edición, build, arquitectura, fecha de instalación | `Win32_OperatingSystem` |
| Secure Boot | `Confirm-SecureBootUEFI` |
| TPM (activo, versión de especificación) | `Win32_Tpm` |
| Integridad de memoria / HVCI | `Win32_DeviceGuard` |
| Uptime (último arranque) | `Win32_OperatingSystem.LastBootUpTime` |
| Sensores térmicos y punto crítico | `MSAcpi_ThermalZoneTemperature` |
| Mapa PID → proceso y línea de comando | `Win32_Process` |

## Alertas y recomendaciones

| Condición | Severidad | Recomendación | Comando sugerido |
|---|---|---|---|
| Uptime > 14 días | MEDIUM | Reiniciar para limpiar kernel y aplicar updates | `shutdown /r /t 60` |
| Sensor ≥ 85 °C | HIGH | Revisar ventilación, pasta térmica y drivers térmicos | N/A |
| Sensor ≥ 70 °C | MEDIUM | Revisar carga en segundo plano y ventilación | N/A |

## Cómo interpretarlo

- **Uptime alto** no es un fallo en sí, pero acumula fugas de memoria y actualizaciones pendientes.
- **Temperaturas**: muchos equipos no exponen sensores ACPI; si la tabla aparece vacía, no significa que no haya temperatura, solo que el hardware/driver no la publica.
- **HVCI deshabilitado** puede ser intencional (por compatibilidad con drivers antiguos) o una debilidad de hardening.
- **Secure Boot / TPM**: útil para validar requisitos de Windows 11 y BitLocker.

## Limitaciones

- Los sensores ACPI suelen ser imprecisos o no existir en desktops.
- El serial puede no estar disponible según el fabricante.
- `Win32_DeviceGuard` requiere privilegios y puede devolver datos parciales.

## Relación con otros módulos

- Deja `$script:ProcMap`, usado por `ports` y `processes`.
- Deja `$script:CS`, `$script:OS`, `$script:Temps`, usados por `hardware`, `drivers` y el reporte.

## Buenas prácticas

- Si hay alerta térmica, verifica primero la refrigeración física y luego los drivers de plataforma (Intel DPTF/AMD chipset).
- No reinicies solo por el uptime si el equipo está en medio de un trabajo crítico; programa el reinicio.
