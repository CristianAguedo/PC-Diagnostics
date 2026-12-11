# Módulo 6 · Drivers y errores de dispositivos

- **Id:** `drivers`
- **Función:** `Invoke-Module-Drivers`
- **Archivo:** [`src/modules/06-drivers.ps1`](../../src/modules/06-drivers.ps1)
- **Área:** Hardware
- **Tiempo:** rápido
- **Perfiles:** Completo, Rápido, Solo hardware

---

## Para qué sirve

Detecta dispositivos con problemas en el Administrador de dispositivos, traduce el código de error y ofrece un enlace de búsqueda de driver según el fabricante/modelo.

## Qué recopila

- Dispositivos PnP con `ConfigManagerErrorCode ≠ 0`.
- Descripción del error según el código.
- Hardware IDs.
- Enlace de búsqueda de driver (Google) o página de soporte específica.

## Códigos de error cubiertos

| Código | Significado |
|---|---|
| 1 | No configurado correctamente |
| 3 | Driver dañado o faltante |
| 10 | No puede iniciar |
| 12 | Conflicto de recursos |
| 18 | Reinstalar drivers |
| 19 | Registro corrupto |
| 22 | Deshabilitado |
| 28 | Drivers no instalados |
| 29 | Deshabilitado por firmware (BIOS) |
| 31 | No funciona correctamente |
| 43 | Detenido por errores (Código 43) |
| 45 | No conectado físicamente |

## Alertas y recomendaciones

| Condición | Severidad | Recomendación | Comando sugerido |
|---|---|---|---|
| ≥ 1 dispositivo con error | HIGH | Instalar drivers faltantes (chipset, térmico, GPU) | `devmgmt.msc` |

## Cómo interpretarlo

- **Código 28** suele resolverse con drivers de chipset o GPU.
- **Código 29** (deshabilitado por BIOS) a menudo es inofensivo; el módulo lo marca como “generalmente no crítico”.
- **Código 43** indica que el dispositivo se detuvo por errores; puede ser hardware o driver.
- Un dispositivo **deshabilitado a propósito** (por ejemplo, lector de huellas) aparecerá como error; valora si lo necesitas.

## Limitaciones

- Enumera todos los dispositivos PnP con error, incluso los que no se usan.
- El enlace de búsqueda es genérico; no garantiza el driver correcto.
- Puede requerir Administrador para ver todos los dispositivos.

## Buenas prácticas

- Instala drivers desde la web oficial del fabricante del equipo o del componente.
- Prioriza chipset, gestión térmica y GPU.
- Si actualizaste un driver y apareció el error, considera revertirlo.
- No uses “packs” de drivers no verificados.
