# Módulo 13 · Inventario de programas

- **Id:** `programs`
- **Función:** `Invoke-Module-Programs`
- **Archivo:** [`src/modules/13-programs.ps1`](../../src/modules/13-programs.ps1)
- **Área:** Sistema
- **Tiempo:** medio
- **Perfiles:** Completo, Solo seguridad (no en Rápido)

---

## Para qué sirve

Genera un inventario de software instalado a partir del registro de desinstalación. Sirve para documentar equipos, detectar software no deseado y comparar configuraciones.

## Qué recopila

Desde:

- `HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*`
- `HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*`
- `HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*`

Para cada entrada:

- Nombre.
- Versión.
- Editor.
- Tamaño estimado (MB).
- Fecha de instalación.

Deduplica por `nombre|versión` y limita a **250** entradas ordenadas por nombre.

## Alertas

Este módulo **no genera alertas**. Es informativo.

## Cómo interpretarlo

- Es un inventario, no un análisis de riesgo: no dice si un programa es malicioso.
- Los tamaños son estimados y pueden faltar.
- Programas portables no aparecen (no se registran en Uninstall).
- Aplicaciones de la Store pueden no listarse igual que las de escritorio.
- Sirve para comparar dos equipos o detectar software que no debería estar.

## Limitaciones

- Solo lee el registro de desinstalación; no inspecciona archivos ni firmas.
- El límite de 250 puede omitir programas en equipos con mucho software.
- Las fechas de instalación pueden estar vacías o en formatos inconsistentes.
- No detecta actualizaciones pendientes ni licencias.

## Buenas prácticas

- Usa el inventario para documentación y soporte, no como antivirus.
- Si ves software desconocido, verifica editor y fecha de instalación.
- Para inventarios grandes o corporativos, complementa con herramientas de gestión (Intune, SCCM, etc.).
