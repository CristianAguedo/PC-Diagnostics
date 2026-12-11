# Arquitectura

DiseÃ±o interno de PC Diagnostics: cÃ³mo se ensambla, cÃ³mo fluye la ejecuciÃ³n y cÃ³mo se comunican los mÃ³dulos con el reporte.

---

## 1. VisiÃ³n general

PC Diagnostics es un Ãºnico script de PowerShell empaquetado dentro de un `.bat`. No hay servidor, base de datos ni dependencias externas.

```text
â”Œâ”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”
â”‚                    dist/PC_Diagnostics.bat                  â”‚
â”‚                                                             â”‚
â”‚  â”Œâ”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”   â”Œâ”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”  â”‚
â”‚  â”‚ Lanzador BAT         â”‚   â”‚ Bloque PowerShell embebido â”‚  â”‚
â”‚  â”‚ - UAC / admin        â”‚â”€â”€â–¶â”‚ - Config, menÃº, mÃ³dulos    â”‚  â”‚
â”‚  â”‚ - chcp 65001         â”‚   â”‚ - Scoring, reporte HTML    â”‚  â”‚
â”‚  â”‚ - extrae PS1 temporalâ”‚   â”‚ - Export JSON/MD           â”‚  â”‚
â”‚  â””â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”˜   â””â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”˜  â”‚
â””â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”˜
```

El cÃ³digo fuente vive en `src/` separado por etapas. `build.ps1` lo concatena en orden y escribe el `.bat` final. En tiempo de ejecuciÃ³n, el lanzador separa el bloque PowerShell por el marcador `###PS_START###` y lo ejecuta.

---

## 2. Estructura del cÃ³digo fuente

### Bootstrap

| Archivo | Rol |
|---|---|
| `src/bootstrap/header.bat` | Verifica admin, activa UTF-8, extrae el PS1 y lo ejecuta. |

### Core

| Archivo | Rol |
|---|---|
| `00-header.ps1` | Inicializa versiÃ³n, fechas, equipo, usuario y codificaciÃ³n UTF-8. |
| `10-config.ps1` | ConfiguraciÃ³n por defecto y definiciÃ³n de mÃ³dulos. |
| `20-utils.ps1` | `Esc`, `Mask-Secret`, `Make-SecretHtml`, helpers. |
| `30-ui.ps1` | Banner, pasos, subpasos, limpieza de lÃ­neas, `Invoke-Step`. |
| `40-menu.ps1` | MenÃº principal, perfiles, mÃ³dulos, ping, salida e IA. |
| `50-model.ps1` | Colecciones de alertas/recomendaciones y render de tablas. |
| `60-init.ps1` | ResoluciÃ³n de carpeta de salida y estado compartido. |
| `80-scoring.ps1` | CÃ¡lculo del score de salud. |
| `90-main.ps1` | Orquestador, ejecuciÃ³n de mÃ³dulos, generaciÃ³n de reportes y menÃº post-ejecuciÃ³n. |
| `99-entry.ps1` | Loop de entrada, manejo de errores y cÃ³digo de salida. |

### MÃ³dulos

`src/modules/01-system.ps1` â€¦ `15-persistence.ps1`. Cada uno define una funciÃ³n `Invoke-Module-*` y escribe resultados en el estado compartido.

### Reporte

| Archivo | Rol |
|---|---|
| `10-export.ps1` | `Build-JsonReport` y `Build-MarkdownReport`. |
| `20-html.ps1` | `Build-HtmlReport`: HTML, CSS, JS, panel IA. |

---

## 3. Ensamblado (build)

`build.ps1`:

1. Define la lista ordenada de archivos.
2. Lee cada archivo como UTF-8.
3. Los concatena con `TrimEnd()` + salto de lÃ­nea.
4. Escribe `dist/PC_Diagnostics.bat` en UTF-8 sin BOM.

El orden importa: las funciones deben estar definidas antes de usarse o al menos antes de que el flujo las invoque. El orden actual es:

```text
header.bat
00-header
10-config
20-utils
30-ui
35-tui
40-menu
41-menu-tui
50-model
60-init
01..15 mÃ³dulos
80-scoring
10-export
20-html
90-main
99-entry
```

`run-dev.ps1` hace lo mismo pero sin el `header.bat`, escribe un `.ps1` temporal y lo ejecuta. Ãštil para desarrollo.

---

## 4. Lanzador BAT

`header.bat` hace lo siguiente:

1. `chcp 65001` para UTF-8.
2. `net session` para comprobar elevaciÃ³n.
3. Usa PowerShell para leer su propio archivo (`%~f0`) como UTF-8.
4. Separa por `###PS_START###`.
5. Escribe la parte PowerShell en `%TEMP%\pc_diag_<guid>.ps1` con **UTF-8 con BOM**.
6. Ejecuta `powershell -NoProfile -ExecutionPolicy Bypass -Sta -File`.
7. Guarda el cÃ³digo de salida, borra el temporal y sale.

> El BOM es importante: Windows PowerShell 5.1 interpreta scripts sin BOM como ANSI. Sin BOM, los acentos y caracteres especiales podÃ­an corromperse (mojibake).

---

## 5. Flujo de ejecuciÃ³n

```text
99-entry.ps1
  do {
    $exitCode = Invoke-Main
  } while ($exitCode -eq 2)

Invoke-Main
  â”œâ”€ Initialize-Ui
  â”œâ”€ Show-MainMenu â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â–º devuelve $true/$false
  â”‚    â”œâ”€ Set-Profile
  â”‚    â”œâ”€ Show-ModulesMenu
  â”‚    â”œâ”€ Show-PingMenu
  â”‚    â”œâ”€ Show-OutputMenu
  â”‚    â””â”€ Show-AiMenu
  â”œâ”€ Reset de estado (re-ejecuciÃ³n)
  â”œâ”€ Resolver carpeta y nombres de salida
  â”œâ”€ foreach mÃ³dulo activo:
  â”‚    â””â”€ Invoke-Step -> Invoke-Module-*
  â”œâ”€ Get-HealthScore
  â”œâ”€ Build-HtmlReport -> escribir HTML
  â”œâ”€ (opcional) Build-JsonReport -> escribir JSON
  â”œâ”€ (opcional) Build-MarkdownReport -> escribir MD
  â”œâ”€ Abrir HTML si estÃ¡ configurado
  â””â”€ MenÃº post-ejecuciÃ³n
       â””â”€ opciÃ³n 5 -> return 2 (reinicia el loop)
```

### CÃ³digos de salida

| CÃ³digo | Significado |
|---|---|
| `0` | Correcto. |
| `1` | Cancelado por el usuario o error crÃ­tico. |
| `2` | El usuario eligiÃ³ ejecutar otro diagnÃ³stico (loop interno). |

---

## 6. Contrato de mÃ³dulos

Cada mÃ³dulo:

- Se define como `function Invoke-Module-<Nombre> { ... }`.
- Usa `Write-SubStep` para informar progreso.
- Escribe sus datos en variables `$script:*`.
- Puede llamar a `Add-Alert` y `Add-Rec`.
- Devuelve un objeto con `Status`, `Warning` y `Note`.

Ejemplo mÃ­nimo:

```powershell
function Invoke-Module-Ejemplo {
    Write-SubStep "Leyendo datos de ejemplo..."
    $script:EjemploRows = @(
        [PSCustomObject]@{ Item = 'Demo'; Valor = 'OK' }
    )
    Add-Alert 'LOW' 'Demo' 'Esto es una alerta de ejemplo.' 'N/A'
    Add-Rec 'OPTIMIZE' 'Demo' 'Ejemplo detectado' 'AcciÃ³n sugerida.' 'N/A'
    return [pscustomobject]@{ Status='OK'; Warning=$false; Note='1 elemento' }
}
```

### Estados de mÃ³dulo

| Status | UI | Uso |
|---|---|---|
| `OK` | `[OK]` verde | Todo correcto. |
| `WARN` | `[!!]` amarillo | Hallazgos que requieren atenciÃ³n. |
| `FAIL` | `[XX]` rojo | ExcepciÃ³n o error del mÃ³dulo. |
| `SKIP` | `[--]` gris | MÃ³dulo omitido/desconocido. |

`Invoke-Step` captura excepciones, registra una alerta `HIGH` y continÃºa con el siguiente mÃ³dulo.

---

## 7. Modelo de datos

### Alertas

```powershell
[PSCustomObject]@{
    Severity   = 'HIGH' | 'MEDIUM' | 'LOW'
    Category   = 'Seguridad'
    Details    = 'DescripciÃ³n del hallazgo'
    FixCommand = 'comando sugerido o N/A'
}
```

### Recomendaciones

```powershell
[PSCustomObject]@{
    Priority   = 'CRITICAL' | 'OPTIMIZE' | 'INFO'
    Area       = 'Antivirus'
    Issue      = 'Problema'
    Action     = 'AcciÃ³n recomendada'
    FixCommand = 'comando sugerido o N/A'
}
```

### Estado compartido

`60-init.ps1` y `90-main.ps1` inicializan arrays y variables `$script:*` que los mÃ³dulos llenan. Algunos ejemplos:

- Sistema: `$script:CS`, `$script:BB`, `$script:BIOS`, `$script:OS`, `$script:Temps`, `$script:SysRows`.
- Seguridad: `$script:SecRows`, `$script:CustomRoots`, `$script:FwAllowRules`.
- Hardware: `$script:CpuRows`, `$script:RamRows`, `$script:PagefileRows`, `$script:GpuRows`.
- Discos: `$script:DiskRows`, `$script:VolRows`, `$script:JunkRows`.
- Red: `$script:AdapterRows`, `$script:IpRows`, `$script:LinkRows`, `$script:KpiNetStatus`.
- Procesos: `$script:TopProc`, `$script:StartupRows`, `$script:SvcRows`.
- EnergÃ­a: `$script:PowerRows`, `$script:BatSummaryRows`, `$script:DumpRows`, `$script:CrashRows`.
- Persistencia: `$script:ScheduledRows`, `$script:ShareRows`, `$script:HostsRows`, `$script:ProxyRows`.

El estado se **resetea** al inicio de cada ejecuciÃ³n para permitir re-ejecuciones en la misma sesiÃ³n.

---

## 8. Render de tablas

`50-model.ps1` provee `Render-Table`, que:

- Genera HTML con `thead`/`tbody`.
- Aplica badges segÃºn severidad/estado.
- Trunca rutas largas con tooltip.
- Agrega botones de acciÃ³n si se pasan plantillas.

Las acciones se definen como plantillas con placeholders:

```powershell
$acciones = @(
    @{ Label='Abrir'; Template='start devmgmt.msc' }
)
Render-Table $filas @('Nombre','Estado') 'Sin datos.' $acciones
```

`{Propiedad}` se reemplaza por el valor de la fila correspondiente.

---

## 9. Reporte HTML

`Build-HtmlReport` recibe el score y los mÃ³dulos omitidos y construye un documento completo con:

- CSS embebido (temas oscuro/claro, componentes, responsive).
- Secciones generadas a partir de las variables de estado.
- JavaScript para navegaciÃ³n, colapso, bÃºsqueda, filtros, copiado/exportaciÃ³n e IA.
- Iconos SVG inline.

El HTML se escribe como UTF-8 sin BOM y declara `<meta charset="utf-8">`.

### Puntos de extensiÃ³n

- Agregar una secciÃ³n: crear el bloque HTML en `20-html.ps1` y, si aplica, una entrada en la navegaciÃ³n.
- Agregar una fila/KPI: usar las variables de estado existentes.
- Agregar comportamiento JS: incluir funciones dentro del bloque `<script>`.
- Modificar estilos: bloque `<style>`.

> El HTML se genera desde un **here-string expandible** de PowerShell. Evita backticks literales y `$1`/`$2` en JavaScript; usa `\x60` y callbacks. Ver [DESARROLLO.md](DESARROLLO.md#7-here-strings-de-powershell-trampas).

---

## 10. ExportaciÃ³n

### JSON

`Build-JsonReport` arma un objeto ordenado con:

- `meta`: versiÃ³n, fecha, equipo, usuario, perfil, duraciÃ³n, score, mÃ³dulos omitidos.
- `alerts`, `recommendations`.
- `system`, `temperatures`, `security`.
- `network`: adaptadores, IP, ping.
- `storage`: discos y volÃºmenes.
- `events`.

Se serializa con `ConvertTo-Json -Depth 8` y se escribe en UTF-8.

### Markdown

`Build-MarkdownReport` genera un resumen con metadatos, alertas y recomendaciones. Es Ãºtil para tickets o documentaciÃ³n rÃ¡pida.

---

## 11. Puntaje de salud

`Get-HealthScore` recorre las alertas y descuenta:

```text
HIGH   -> -10
MEDIUM -> -4
LOW    -> -1
Otra   -> -2
```

El resultado se limita a `0..100` y se etiqueta:

```text
>= 85  -> Bueno   (#22c55e)
>= 65  -> Regular (#f59e0b)
<  65  -> Critico (#ef4444)
```

---

## 12. Decisiones de diseÃ±o

- **PowerShell puro**: cero dependencias, compatible con Windows 10/11.
- **Un solo archivo**: fÃ¡cil de distribuir por USB o correo.
- **Modular en fuente**: mantenible, pero empaquetado para el usuario final.
- **Solo lectura**: reduce riesgo y permite ejecutarlo en equipos ajenos.
- **Reporte autocontenido**: sin CDN, sin servidor, sin base de datos.
- **IA opt-in**: el diagnÃ³stico nunca sale del equipo sin acciÃ³n explÃ­cita.
- **Re-ejecuciÃ³n sin cerrar**: el loop `do/while ($exitCode -eq 2)` mejora la experiencia de soporte.

