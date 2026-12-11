# Módulo 10 · Procesos, inicio y servicios

- **Id:** `processes`
- **Función:** `Invoke-Module-Processes`
- **Archivo:** [`src/modules/10-processes.ps1`](../../src/modules/10-processes.ps1)
- **Área:** Rendimiento
- **Tiempo:** medio
- **Perfiles:** Completo, Rápido

---

## Para qué sirve

Identifica qué consume CPU y memoria, qué se ejecuta al iniciar sesión y qué servicios automáticos no son de Microsoft. Ayuda a explicar lentitud, arranque lento y posibles programas no deseados.

## Qué recopila

### Top procesos

- Top 10 por CPU (`Win32_PerfFormattedData_PerfProc_Process`).
- Top 10 por memoria (`Get-Process`).
- Para cada uno: nombre, PID, CPU %, RAM MB y línea de comando.

### Programas de inicio

- Claves `Run` y `RunOnce` de HKLM y HKCU.
- Carpeta de inicio del usuario (`%APPDATA%\...\Startup`).
- Carpeta de inicio común (`%ProgramData%\...\StartUp`).

### Servicios automáticos no-Microsoft

- Hasta 60 servicios con `StartMode = Auto` cuya ruta no coincide con `Windows|Microsoft|System32|SysWOW64|Defender`.
- Nombre, display, estado, modo de inicio y ruta.

## Alertas

Este módulo **no genera alertas**. Es informativo.

## Cómo interpretarlo

- Un proceso con **CPU alta sostenida** puede ser normal (compilación, antivirus) o un problema (malware, bucle).
- **RAM alta** no siempre es mala: Windows usa memoria libre para caché.
- **Línea de comando** es clave para distinguir procesos legítimos de imitaciones.
- **Programas de inicio** innecesarios alargan el arranque; desactívalos desde el Administrador de tareas.
- **Servicios no-Microsoft** pueden ser de drivers, VPN, agentes corporativos o software no deseado.

## Limitaciones

- La CPU es una instantánea, no un promedio; un pico puntual puede engañar.
- El filtro de servicios no-Microsoft es heurístico por ruta y puede incluir/excluir elementos incorrectamente.
- No calcula firma digital ni reputación.
- Se limita a 60 servicios y 10 procesos por criterio.

## Buenas prácticas

- Antes de finalizar un proceso, confirma qué es y si es necesario.
- Para arranque lento, revisa inicio y servicios automáticos.
- Si un servicio sospechoso aparece, verifica su ruta y firma antes de deshabilitarlo.
- Combina con `persistence` y `ports` para una visión de seguridad más completa.
