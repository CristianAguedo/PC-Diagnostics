# Changelog

## [2.1] - 2026-12-11

### Agregado
- Perfil Esencial (rápido, solo lo importante).
- Módulo opcional deep (Diagnóstico profundo SFC/DISM) desactivado por defecto, con timeout.
- Panel/lista en menú (TUI y clásico) de módulos que se incluirán/omitirán antes de ejecutar; marca [LENTO]/[variable].
- Seguridad ampliada: Secure Boot, TPM, VBS/Credential Guard, HVCI/Memory Integrity, aviso BitLocker en volumen SO.
- Red ampliada: perfil de red, proxy WinHTTP/usuario, test de resolución DNS.
- Updates: estado servicio wuauserv y detección de actualizaciones pendientes (COM Windows Update API).
- Almacenamiento: contadores SMART ampliados (errores no corregidos/escritura/desgaste) y eventos de disco/controlador (24h).

### Corregido
- Bug que impedía iniciar el diagnóstico (comparación booleana con sentinel __SWITCH_UI__ en PowerShell).
- TUI: soporte de click/rueda (best-effort) con fallback a teclado; fix de crash por overflow de wheel delta; fix de mouse al volver de submenú.
- HTML: copyCmd() faltante (botones copiar/acciones).
- Reporte: ocultar secciones/KPIs/nav de módulos omitidos; resumen compacto de omitidos.

## [2.0] - 2026-12-10

- Refactor modular (src/) + build a un solo .bat.
- Menú clásico, perfiles, selección de módulos, export JSON/MD.
- Reporte HTML interactivo.
- Integración IA Gemini (key manual por defecto, sin leer .env automáticamente).
