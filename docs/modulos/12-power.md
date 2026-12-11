# Módulo 12 · Energía, batería, dumps y crashes

- **Id:** `power`
- **Función:** `Invoke-Module-Power`
- **Archivo:** [`src/modules/12-power.ps1`](../../src/modules/12-power.ps1)
- **Área:** Estabilidad
- **Tiempo:** medio
- **Perfiles:** Completo, Rápido, Solo hardware

---

## Para qué sirve

Analiza el plan de energía, la salud de la batería y las evidencias de fallos (minidumps y reportes WER). Es clave para equipos que se apagan, reinician o rinden menos con batería.

## Qué recopila

### Energía

- Plan activo (`powercfg /GETACTIVESCHEME`).
- Estados de suspensión disponibles (`powercfg /A`).
- Estados de hibernación (`powercfg /AVAILSLEEPSTATES`).

### Batería (si existe)

- Reporte HTML generado en `%TEMP%`.
- Capacidad de diseño.
- Capacidad de carga completa.
- Ciclos.
- Salud estimada = carga completa / diseño.
- Color del KPI según salud (≥ 80 % verde, ≥ 60 % ámbar, < 60 % rojo).

### Estabilidad

- Configuración de volcado (`CrashControl`): tipo, ruta, minidump, auto-reboot.
- Pagefile administrado por Windows.
- Últimos 10 minidumps (`C:\Windows\Minidump`).
- Últimos 10 reportes WER (`ReportQueue`), incluyendo AppCrash/AppHang.

## Alertas y recomendaciones

| Condición | Severidad | Recomendación | Comando sugerido |
|---|---|---|---|
| Salud de batería < 70 % | MEDIUM | Evaluar reemplazo | `powercfg /batteryreport` |
| Minidumps o WER recientes | MEDIUM | Revisar con WinDbg/AppCrashView y actualizar drivers/app | N/A |

## Cómo interpretarlo

- **Salud de batería** por debajo del 70 % explica autonomía reducida; no es peligroso, pero puede requerir reemplazo.
- **Minidumps** indican BSOD; la causa suele estar en drivers, hardware o software de bajo nivel.
- **AppCrash/AppHang** apunta a una aplicación concreta.
- **AutoReboot** en `CrashControl` puede reiniciar sin dejar leer el error; considera desactivarlo temporalmente para diagnosticar.
- **Pagefile administrado por Windows** es lo recomendado en la mayoría de equipos.

## Limitaciones

- En desktops no hay batería; se indica “No detectada”.
- La salud calculada depende de que `powercfg` genere el reporte y de que las cadenas sean parseables.
- Los reportes WER pueden haberse limpiado o rotado.
- El módulo no analiza el contenido del dump, solo su existencia.

## Buenas prácticas

- Ante BSOD recurrentes, actualiza drivers (GPU, chipset, almacenamiento) y revisa hardware.
- No borres minidumps antes de analizarlos.
- Si la batería se hincha, deja de usarla y reemplázala por seguridad.
