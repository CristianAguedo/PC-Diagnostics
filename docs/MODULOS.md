# Referencia de módulos

Detalle de los 16 módulos de diagnóstico (15 estándar + 1 profundo opcional): qué leen, qué datos exponen, qué alertas generan y qué acciones sugieren.

> Todos los módulos son de **solo lectura**. Los comandos de la columna “Acción sugerida” no se ejecutan automáticamente.

> Documentación detallada por módulo (propósito, datos, interpretación y limitaciones): **[docs/modulos/](modulos/README.md)**.

---

## Resumen

| # | Id | Nombre | Área | Tiempo | Archivo |
|---|---|---|---|---|---|
| 1 | `system` | Sistema, BIOS y sensores térmicos | Sistema | Rápido | [`01-system.md`](modulos/01-system.md) |
| 2 | `licenses` | Licencias y activación | Sistema | Rápido | [`02-licenses.md`](modulos/02-licenses.md) |
| 3 | `security` | Seguridad y vulnerabilidades | Seguridad | Medio | [`03-security.md`](modulos/03-security.md) |
| 4 | `telemetry` | Telemetría, privacidad y servicios | Privacidad | Rápido | [`04-telemetry.md`](modulos/04-telemetry.md) |
| 5 | `hardware` | CPU, RAM, pagefile y GPU | Rendimiento | Rápido | [`05-hardware.md`](modulos/05-hardware.md) |
| 6 | `drivers` | Drivers y errores de dispositivos | Hardware | Rápido | [`06-drivers.md`](modulos/06-drivers.md) |
| 7 | `storage` | Discos, SMART, TRIM y limpieza | Almacenamiento | Medio | [`07-storage.md`](modulos/07-storage.md) |
| 8 | `network` | Red, Wi-Fi y estabilidad | Red | Variable | [`08-network.md`](modulos/08-network.md) |
| 9 | `ports` | Puertos y conexiones activas | Red | Rápido | [`09-ports.md`](modulos/09-ports.md) |
| 10 | `processes` | Procesos, inicio y servicios | Rendimiento | Medio | [`10-processes.md`](modulos/10-processes.md) |
| 11 | `accounts` | Usuarios, admins, updates y PATH | Sistema | Rápido | [`11-accounts.md`](modulos/11-accounts.md) |
| 12 | `power` | Energía, batería, dumps y crashes | Estabilidad | Medio | [`12-power.md`](modulos/12-power.md) |
| 13 | `programs` | Inventario de programas | Sistema | Medio | [`13-programs.md`](modulos/13-programs.md) |
| 14 | `events` | Eventos críticos y reinicio pendiente | Estabilidad | Medio | [`14-events.md`](modulos/14-events.md) |
| 15 | `persistence` | Tareas, shares, proxy y hosts | Seguridad | Medio | [`15-persistence.md`](modulos/15-persistence.md) |

“Tiempo” es orientativo y depende del hardware, la cantidad de datos y la configuración de ping.

---

## 1. Sistema, BIOS y sensores térmicos (`system`)

**Función:** `Invoke-Module-System`

### Qué recopila

- Procesos activos y líneas de comando (`Win32_Process`) para mapear PID → proceso.
- `Win32_ComputerSystem`, `Win32_BaseBoard`, `Win32_BIOS`, `Win32_OperatingSystem`.
- Device Guard / HVCI (`Win32_DeviceGuard`).
- TPM (`Win32_Tpm`).
- Secure Boot (`Confirm-SecureBootUEFI`).
- Sensores térmicos ACPI (`MSAcpi_ThermalZoneTemperature`).
- Uptime del sistema.

### Datos del reporte

- Fabricante, modelo, SKU.
- Placa base y serial (enmascarado).
- Versión/fecha de BIOS y serial del sistema (enmascarado).
- Edición/build/arquitectura de Windows.
- Fecha de instalación y último arranque/uptime.
- Secure Boot y TPM.
- Integridad de memoria (HVCI).
- Tabla de sensores térmicos con temperatura y punto crítico.

### Alertas y recomendaciones

| Condición | Severidad | Acción sugerida |
|---|---|---|
| Uptime > 14 días | MEDIUM | `shutdown /r /t 60` |
| Sensor ≥ 85 °C | HIGH | Revisar ventilación, pasta térmica, drivers térmicos |
| Sensor ≥ 70 °C | MEDIUM | Revisar carga y ventilación |

---

## 2. Licencias y activación (`licenses`)

**Función:** `Invoke-Module-Licenses`

### Qué recopila

- Clave OEM embebida en BIOS/UEFI (`OA3xOriginalProductKey`).
- Productos con licencia Windows/Office (`SoftwareLicensingProduct`).
- Estado de licencia (`LicenseStatus`).
- Servidor KMS configurado manualmente en el registro.

### Datos del reporte

- Producto, estado, canal y clave parcial/enmascarada.
- Estado de activación traducido (licenciado, no genuino, gracia, etc.).
- Servidor KMS si existe.

### Alertas y recomendaciones

| Condición | Severidad | Acción sugerida |
|---|---|---|
| Licencia Windows no activa | MEDIUM | `slmgr /ato` |
| KMS configurado manualmente | HIGH | `slmgr /ckms` |
| Servidor KMS personalizado | CRITICAL (rec) | Eliminar si no es corporativo |

> La clave OEM se muestra enmascarada; el botón “Copiar” permite obtenerla explícitamente.

---

## 3. Seguridad y vulnerabilidades (`security`)

**Función:** `Invoke-Module-Security`

### Qué recopila

- Estado de Microsoft Defender (`Get-MpComputerStatus`).
- Protección en tiempo real, tamper protection, cloud/behavior.
- Productos antivirus registrados (`AntiVirusProduct`).
- Exclusiones de Defender (rutas, procesos, extensiones).
- Firewall por perfil (`Get-NetFirewallProfile`).
- SMBv1 (`Get-SmbServerConfiguration`).
- PowerShell v2 (`MicrosoftWindowsPowerShellV2Root`).
- RDP y NLA.
- UAC (`EnableLUA`) y SmartScreen.
- BitLocker (`Get-BitLockerVolume`).
- Firma SMB cliente/servidor.
- LSA Protection (`RunAsPPL`).
- Política de ejecución de PowerShell.
- Certificados raíz no estándar.
- Reglas de firewall entrantes permitidas (resumen).

### Alertas y recomendaciones

| Condición | Severidad | Acción sugerida |
|---|---|---|
| Defender en tiempo real desactivado | HIGH | `Set-MpPreference -DisableRealtimeMonitoring $false` |
| Tamper Protection desactivado | MEDIUM | `start windowsdefender://threatsettings` |
| Exclusiones configuradas | HIGH | Revisar y eliminar exclusiones no necesarias |
| Firewall deshabilitado | HIGH | `Set-NetFirewallProfile -Profile <perfil> -Enabled True` |
| SMBv1 habilitado | HIGH | `Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force` |
| PowerShell v2 habilitado | MEDIUM | `Disable-WindowsOptionalFeature -Online -FeatureName MicrosoftWindowsPowerShellV2Root -NoRestart` |
| RDP sin NLA | HIGH | Activar NLA o deshabilitar RDP |
| UAC deshabilitado | HIGH | `Set-ItemProperty ... EnableLUA -Value 1` |
| Firma SMB servidor no requerida | OPTIMIZE | `Set-SmbServerConfiguration -RequireSecuritySignature $true -Force` |
| LSA Protection no habilitado | OPTIMIZE | Habilitar si es compatible |
| Certificados raíz no estándar | MEDIUM | Verificar si son de proxy/AV corporativo |

---

## 4. Telemetría, privacidad y servicios (`telemetry`)

**Función:** `Invoke-Module-Telemetry`

### Qué recopila

- Servicios: `DiagTrack`, `dmwappushservice`, `WerSvc`, `PcaSvc`.
- Servicios core: `wuauserv`, `BITS`, `CryptSvc`, `Dhcp`, `Dnscache`, `EventLog`, `Schedule`, `WinDefend`.
- Nivel de telemetría (`AllowTelemetry`).
- ID de publicidad.
- Historial de actividad/Timeline.
- Experiencias personalizadas.
- Permiso global de ubicación.

### Datos del reporte

- Tabla de servicios de telemetría con estado y modo de inicio.
- Tabla de servicios core.
- Tabla de configuración de privacidad.

### Alertas

Este módulo es principalmente informativo. No genera alertas críticas por defecto; los datos permiten decidir si ajustar privacidad.

---

## 5. CPU, RAM, pagefile y GPU (`hardware`)

**Función:** `Invoke-Module-Hardware`

### Qué recopila

- CPU (`Win32_Processor`): modelo, núcleos/hilos, velocidad, caché, socket y carga.
- RAM: total, libre, usada y porcentaje.
- Pagefile (`Win32_PageFileUsage`).
- Módulos de RAM (`Win32_PhysicalMemory`): ranura, banco, capacidad, tipo, velocidad, part number.
- GPU (`Win32_VideoController`): VRAM, resolución, driver, estado.

### Alertas y recomendaciones

| Condición | Severidad | Acción sugerida |
|---|---|---|
| RAM usada > 85 % | MEDIUM | Cerrar apps/pestañas; considerar ampliar RAM |
| RAM usada > 90 % | WARN (estado) | Igual que arriba |

### Notas

- En equipos con memoria soldada (LPDDR) puede no haber módulos listados.
- La VRAM reportada por WMI puede ser imprecisa en GPUs modernas.

---

## 6. Drivers y errores de dispositivos (`drivers`)

**Función:** `Invoke-Module-Drivers`

### Qué recopila

- Dispositivos PnP con `ConfigManagerErrorCode ≠ 0`.
- Traducción del código de error (driver faltante, no inicia, conflicto, etc.).
- Hardware IDs.
- Enlaces de búsqueda de driver según fabricante/modelo.

### Alertas y recomendaciones

| Condición | Severidad | Acción sugerida |
|---|---|---|
| ≥ 1 dispositivo con error | HIGH | `devmgmt.msc`; instalar drivers del fabricante |

### Casos especiales

- Código 29: deshabilitado por firmware/BIOS (a veces no crítico).
- Código 28: drivers no instalados (chipset/GPU suelen resolverlo).

---

## 7. Discos, SMART, TRIM y limpieza (`storage`)

**Función:** `Invoke-Module-Storage`

### Qué recopila

- Discos físicos (`Get-PhysicalDisk`): tipo, bus, tamaño, salud.
- Contador de confiabilidad: temperatura, errores de lectura, desgaste, horas encendido.
- Volúmenes (`Get-Volume`): letra, etiqueta, sistema de archivos, tamaño, libre, uso, salud, TRIM.
- Espacio en temporales/junk (solo cálculo, no borra):
  - `%TEMP%`
  - `C:\Windows\Temp`
  - `C:\Windows\SoftwareDistribution\Download`
  - `C:\ProgramData\Microsoft\Windows\WER\ReportQueue`
  - `C:\Windows\Minidump`

### Alertas y recomendaciones

| Condición | Severidad | Acción sugerida |
|---|---|---|
| Disco no saludable | HIGH | Backup inmediato + diagnóstico del fabricante / `chkdsk C: /scan` |
| C: con < 15 GB libres | MEDIUM | `cleanmgr /sagerun:1` / Storage Sense |
| Junk > 1 GB | MEDIUM | `cleanmgr.exe` |
| Salud del disco principal ≠ Healthy | WARN (estado) | Igual que arriba |

---

## 8. Red, Wi-Fi y estabilidad (`network`)

**Función:** `Invoke-Module-Network`

### Qué recopila

- Adaptadores (`Get-NetAdapter`): nombre, interfaz, estado, velocidad, MAC.
- Configuración IP (`Get-NetIPConfiguration`): IPv4, IPv6, gateway, DNS, DHCP.
- Rutas por defecto.
- Wi-Fi (`netsh wlan show interfaces`): SSID, señal, radio, canal, RX/TX, autenticación.
- Diagnóstico `netsh interface ipv4 show interfaces`.
- Prueba de estabilidad configurable por ping.

### Métricas de ping

- Enviados, pérdida %, mínimo, promedio, máximo y jitter.
- Estado: `Estable`, `Fluctuacion menor`, `Inestable / Perdida`, `Inalcanzable / Timeout`.

### Alertas y recomendaciones

| Condición | Severidad | Acción sugerida |
|---|---|---|
| Enlace a 100 Mbps | MEDIUM | Cable Cat5e/6 y puerto Gigabit |
| Sin gateway por defecto | HIGH | `ipconfig /renew` |
| Señal Wi-Fi < 55 % | MEDIUM | Acercarse al AP, usar 5 GHz o cable |
| Pérdida/jitter altos | HIGH | Revisar cable/Wi-Fi/router/ISP, `ipconfig /flushdns` |
| Fluctuación menor | MEDIUM | Revisar estabilidad |

### Notas

- Algunos routers bloquean ICMP; “Inalcanzable” no siempre implica falla real.
- La duración del módulo depende de `paquetes × objetivos`.

---

## 9. Puertos y conexiones activas (`ports`)

**Función:** `Invoke-Module-Ports`

### Qué recopila

- Conexiones TCP en `Listen` (primeras 60, únicas por puerto).
- Conexiones TCP `Established` (primeras 60, únicas por remoto).
- PID y nombre de proceso usando el mapa de `Win32_Process`.

### Datos del reporte

- Tabla de puertos en escucha.
- Tabla de conexiones establecidas.

### Alertas

No genera alertas por defecto; es informativo. Un puerto inesperado en `0.0.0.0` puede requerir revisión manual.

---

## 10. Procesos, inicio y servicios (`processes`)

**Función:** `Invoke-Module-Processes`

### Qué recopila

- Top 10 procesos por CPU (`Win32_PerfFormattedData_PerfProc_Process`).
- Top 10 por memoria (`Get-Process`).
- Programas de inicio desde claves `Run`/`RunOnce` (HKLM/HKCU).
- Carpetas de inicio del usuario y de `ProgramData`.
- Servicios automáticos no-Microsoft (primeros 60).

### Datos del reporte

- Tabla de procesos con CPU %, RAM MB y línea de comando.
- Tabla de programas de inicio.
- Tabla de servicios no-Microsoft.

### Alertas

Informativo. Permite detectar procesos/servicios sospechosos o innecesarios manualmente.

---

## 11. Usuarios, administradores, updates y PATH (`accounts`)

**Función:** `Invoke-Module-Accounts`

### Qué recopila

- Usuarios locales (`Get-LocalUser`): nombre, habilitado, último login, password requerido.
- Miembros del grupo Administradores (`S-1-5-32-544`).
- Últimos 12 hotfixes (`Get-HotFix`).
- Variables `PATH` de usuario y sistema.

### Alertas y recomendaciones

| Condición | Severidad | Acción sugerida |
|---|---|---|
| Cuenta `Administrator` integrada habilitada | HIGH | `net user Administrator /active:no` |
| Última actualización > 45 días | MEDIUM | `start ms-settings:windowsupdate` |

---

## 12. Energía, batería, dumps y crashes (`power`)

**Función:** `Invoke-Module-Power`

### Qué recopila

- Plan de energía activo (`powercfg /GETACTIVESCHEME`).
- Estados de suspensión (`powercfg /A`, `powercfg /AVAILSLEEPSTATES`).
- Reporte de batería (`powercfg /batteryreport`): capacidad de diseño, carga completa, ciclos y salud estimada.
- Configuración de volcado de memoria (`CrashControl`).
- Minidumps (`C:\Windows\Minidump`).
- Reportes WER (`C:\ProgramData\Microsoft\Windows\WER\ReportQueue`).

### Alertas y recomendaciones

| Condición | Severidad | Acción sugerida |
|---|---|---|
| Salud de batería < 70 % | MEDIUM | `powercfg /batteryreport`; evaluar reemplazo |
| Minidumps o WER recientes | MEDIUM | Revisar con WinDbg/AppCrashView y actualizar drivers/app |

### Notas

- En equipos de escritorio no hay batería: se indica “No detectada”.
- El reporte HTML de batería se genera en `%TEMP%`.

---

## 13. Inventario de programas (`programs`)

**Función:** `Invoke-Module-Programs`

### Qué recopila

- Programas instalados desde:
  - `HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*`
  - `HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*`
  - `HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*`
- Nombre, versión, editor, tamaño estimado y fecha de instalación.
- Deduplica por nombre+versión y limita a 250 entradas.

### Alertas

Informativo. Útil para inventario y detección de software no deseado.

---

## 14. Eventos críticos y reinicio pendiente (`events`)

**Función:** `Invoke-Module-Events`

### Qué recopila

- Indicadores de reinicio pendiente:
  - CBS (`Component Based Servicing\RebootPending`)
  - Windows Update (`RebootRequired`)
  - `PendingFileRenameOperations`
- Eventos críticos/error de Sistema y Aplicación en las últimas `EventHours` horas (máx. 40).

### Alertas y recomendaciones

| Condición | Severidad | Acción sugerida |
|---|---|---|
| Reinicio pendiente | MEDIUM | `shutdown /r /t 120` |
| Eventos críticos recientes | MEDIUM | `eventvwr.msc` |

---

## 15. Tareas programadas, shares, proxy y hosts (`persistence`)

**Función:** `Invoke-Module-Persistence`

### Qué recopila

- Tareas programadas habilitadas no-Microsoft (máx. 60).
- Carpetas compartidas SMB (`Get-SmbShare`).
- Proxy WinHTTP (`netsh winhttp show proxy`) y WinINET (registro del usuario).
- Entradas activas del archivo `hosts` (máx. 40).

### Alertas y recomendaciones

| Condición | Severidad | Acción sugerida |
|---|---|---|
| Shares no administrativos | MEDIUM | `Get-SmbShare`; revisar permisos |
| Proxy WinINET habilitado | MEDIUM | `inetcpl.cpl`; verificar legitimidad |
| Entradas en hosts | LOW | `notepad C:\Windows\System32\drivers\etc\hosts` |

---

## Cómo se relacionan con el score

Cada alerta generada por estos módulos descuenta puntos:

- HIGH: −10
- MEDIUM: −4
- LOW: −1

Por eso un equipo con varias alertas HIGH puede quedar en “Crítico” aunque funcione. El score es una guía, no un diagnóstico definitivo.
