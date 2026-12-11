# PC Diagnostics · Código fuente

Esta carpeta contiene el código fuente **modular** del proyecto. El artefacto que se distribuye es un único archivo: `dist/PC_Diagnostics.bat`.

> Documentación completa: [README raíz](../README.md) · [Manual de uso](../docs/MANUAL_USO.md) · [Arquitectura](../docs/ARQUITECTURA.md) · [Módulos](../docs/MODULOS.md) · [Desarrollo](../docs/DESARROLLO.md).

---

## Estructura

| Archivo | Rol |
|---|---|
| `bootstrap/header.bat` | Lanzador BAT: valida Administrador, activa UTF-8, extrae el PS1 embebido y lo ejecuta. |
| `core/00-header.ps1` | Versión, fechas, equipo, usuario y configuración de UTF-8. |
| `core/10-config.ps1` | Configuración por defecto y definición de módulos. |
| `core/20-utils.ps1` | Utilidades: escape HTML, enmascarado, helpers. |
| `core/30-ui.ps1` | UI de consola: banner, pasos, subpasos y limpieza de líneas. |
| `core/40-menu.ps1` | Menú principal, perfiles, módulos, ping, salida e IA. |
| `core/50-model.ps1` | Alertas, recomendaciones y render de tablas. |
| `core/60-init.ps1` | Estado compartido y resolución de la carpeta de salida. |
| `core/80-scoring.ps1` | Cálculo del score de salud. |
| `core/90-main.ps1` | Orquestador: ejecuta módulos y genera los reportes. |
| `core/99-entry.ps1` | Punto de entrada, loop de re-ejecución y manejo de errores. |
| `modules/01-system.ps1` … `15-persistence.ps1` | Un archivo por módulo de escaneo. |
| `report/10-export.ps1` | Exportación JSON y Markdown. |
| `report/20-html.ps1` | Reporte HTML (CSS, JS, panel IA y render Markdown). |

---

## Build

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1
```

Genera **solo**:

```text
dist\PC_Diagnostics.bat
```

No se crean copias en la raíz ni archivos `.txt` empaquetados.

## Ejecutar desde fuente (desarrollo)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run-dev.ps1
```

Concatena los archivos en un `.ps1` temporal y lo ejecuta, sin generar el `.bat`.

---

## Agregar un módulo

1. Crear `modules/16-mi-modulo.ps1` con `Invoke-Module-MiModulo`.
2. Registrar el módulo en `core/10-config.ps1` (`$script:Modules`).
3. Agregar el caso en el `switch` de `core/90-main.ps1`.
4. Inicializar su estado en `core/60-init.ps1` y en el reset de `core/90-main.ps1`.
5. (Opcional) Agregar la sección en `report/20-html.ps1` y en la exportación.
6. Agregar la ruta en **`build.ps1` y `run-dev.ps1`**.
7. Ejecutar `build.ps1` y validar.

Guía paso a paso: [docs/DESARROLLO.md](../docs/DESARROLLO.md).

---

## Reglas del código

- **Solo lectura**: no aplicar cambios al sistema; usar `Add-Alert`/`Add-Rec` con comandos sugeridos.
- **Estado en `$script:*`**: los módulos escriben ahí y el reporte los consume.
- **Contrato de módulo**: devolver `[pscustomobject]@{ Status='OK'|'WARN'|'FAIL'|'SKIP'; Warning=[bool]; Note='...' }`.
- **Here-strings del HTML**: evitar backticks literales y `$1`/`$2` en JavaScript; usar `\x60` y callbacks.
- **Secretos**: nunca hardcodear API keys en `src/` ni en el `.bat`; no leer `.env` automáticamente.

---

## Validación rápida

```powershell
# Parseo del PowerShell embebido
$raw = Get-Content -LiteralPath .\dist\PC_Diagnostics.bat -Raw -Encoding UTF8
$marker = '###PS_' + 'START###'
$ps = $raw.Split([string[]]@($marker), 2, [StringSplitOptions]::None)[1]
$tokens = $null; $errors = $null
[void][System.Management.Automation.Language.Parser]::ParseInput($ps, [ref]$tokens, [ref]$errors)
"Errores de parseo: $($errors.Count)"
```

Debe devolver `0`. Para validar el JavaScript renderizado y el Markdown, ver [docs/DESARROLLO.md](../docs/DESARROLLO.md#8-validaciones-recomendadas).

