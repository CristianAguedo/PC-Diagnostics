# Arquitectura

Diseño interno de PC Diagnostics: cómo se ensambla, cómo fluye la ejecución y cómo se comunican los módulos con el reporte.

---

## 1. Visión general

PC Diagnostics es un único script de PowerShell empaquetado dentro de un `.bat`. No hay servidor, base de datos ni dependencias externas.

```text
┌─────────────────────────────────────────────────────────────┐
│                    dist/PC_Diagnostics.bat                  │
│                                                             │
│  ┌──────────────────────┐   ┌────────────────────────────┐  │
│  │ Lanzador BAT         │   │ Bloque PowerShell embebido │  │
│  │ - UAC / admin        │──▶│ - Config, menú, módulos    │  │
│  │ - chcp 65001         │   │ - Scoring, reporte HTML    │  │
│  │ - extrae PS1 temporal│   │ - Export JSON/MD           │  │
│  └──────────────────────┘   └────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

El código fuente vive en `src/` separado por etapas. `build.ps1` lo concatena en orden y escribe el `.bat` final. En tiempo de ejecución, el lanzador separa el bloque PowerShell por el marcador `###PS_START###` y lo ejecuta.

---

## 2. Estructura del código fuente

### Bootstrap

| Archivo | Rol |
|---|---|
| `src/bootstrap/header.bat` | Verifica admin, activa UTF-8, extrae el PS1 y lo ejecuta. |

### Core

| Archivo | Rol |
|---|---|
| `00-header.ps1` | Inicializa versión, fechas, equipo, usuario y codificación UTF-8. |
| `10-config.ps1` | Configuración por defecto y definición de módulos. |
| `20-utils.ps1` | `Esc`, `Mask-Secret`, `Make-SecretHtml`, helpers. |
| `30-ui.ps1` | Banner, pasos, subpasos, limpieza de líneas, `Invoke-Step`. |
| `40-menu.ps1` | Menú principal, perfiles, módulos, ping, salida e IA. |
| `50-model.ps1` | Colecciones de alertas/recomendaciones y render de tablas. |
| `60-init.ps1` | Resolución de carpeta de salida y estado compartido. |
| `80-scoring.ps1` | Cálculo del score de salud. |
| `90-main.ps1` | Orquestador, ejecución de módulos, generación de reportes y menú post-ejecución. |
| `99-entry.ps1` | Loop de entrada, manejo de errores y código de salida. |

### Módulos

`src/modules/01-system.ps1` … `15-persistence.ps1`. Cada uno define una función `Invoke-Module-*` y escribe resultados en el estado compartido.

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
3. Los concatena con `TrimEnd()` + salto de línea.
4. Escribe `dist/PC_Diagnostics.bat` en UTF-8 sin BOM.

El orden importa: las funciones deben estar definidas antes de usarse o al menos antes de que el flujo las invoque. El orden actual es:

```text
header.bat
00-header
10-config
20-utils
30-ui
40-menu
50-model
60-init
01..15 módulos
80-scoring
10-export
20-html
90-main
99-entry
```

`run-dev.ps1` hace lo mismo pero sin el `header.bat`, escribe un `.ps1` temporal y lo ejecuta. Útil para desarrollo.

---

## 4. Lanzador BAT

`header.bat` hace lo siguiente:

1. `chcp 65001` para UTF-8.
2. `net session` para comprobar elevación.
3. Usa PowerShell para leer su propio archivo (`%~f0`) como UTF-8.
4. Separa por `###PS_START###`.
5. Escribe la parte PowerShell en `%TEMP%\pc_diag_<guid>.ps1` con **UTF-8 con BOM**.
6. Ejecuta `powershell -NoProfile -ExecutionPolicy Bypass -Sta -File`.
7. Guarda el código de salida, borra el temporal y sale.

> El BOM es importante: Windows PowerShell 5.1 interpreta scripts sin BOM como ANSI. Sin BOM, los acentos y caracteres especiales podían corromperse (mojibake).

---

## 5. Flujo de ejecución

```text
99-entry.ps1
  do {
    $exitCode = Invoke-Main
  } while ($exitCode -eq 2)

Invoke-Main
  ├─ Initialize-Ui
  ├─ Show-MainMenu ──────────────► devuelve $true/$false
  │    ├─ Set-Profile
  │    ├─ Show-ModulesMenu
  │    ├─ Show-PingMenu
  │    ├─ Show-OutputMenu
  │    └─ Show-AiMenu
  ├─ Reset de estado (re-ejecución)
  ├─ Resolver carpeta y nombres de salida
  ├─ foreach módulo activo:
  │    └─ Invoke-Step -> Invoke-Module-*
  ├─ Get-HealthScore
  ├─ Build-HtmlReport -> escribir HTML
  ├─ (opcional) Build-JsonReport -> escribir JSON
  ├─ (opcional) Build-MarkdownReport -> escribir MD
  ├─ Abrir HTML si está configurado
  └─ Menú post-ejecución
       └─ opción 5 -> return 2 (reinicia el loop)
```

### Códigos de salida

| Código | Significado |
|---|---|
| `0` | Correcto. |
| `1` | Cancelado por el usuario o error crítico. |
| `2` | El usuario eligió ejecutar otro diagnóstico (loop interno). |

---

## 6. Contrato de módulos

Cada módulo:

- Se define como `function Invoke-Module-<Nombre> { ... }`.
- Usa `Write-SubStep` para informar progreso.
- Escribe sus datos en variables `$script:*`.
- Puede llamar a `Add-Alert` y `Add-Rec`.
- Devuelve un objeto con `Status`, `Warning` y `Note`.

Ejemplo mínimo:

```powershell
function Invoke-Module-Ejemplo {
    Write-SubStep "Leyendo datos de ejemplo..."
    $script:EjemploRows = @(
        [PSCustomObject]@{ Item = 'Demo'; Valor = 'OK' }
    )
    Add-Alert 'LOW' 'Demo' 'Esto es una alerta de ejemplo.' 'N/A'
    Add-Rec 'OPTIMIZE' 'Demo' 'Ejemplo detectado' 'Acción sugerida.' 'N/A'
    return [pscustomobject]@{ Status='OK'; Warning=$false; Note='1 elemento' }
}
```

### Estados de módulo

| Status | UI | Uso |
|---|---|---|
| `OK` | `[OK]` verde | Todo correcto. |
| `WARN` | `[!!]` amarillo | Hallazgos que requieren atención. |
| `FAIL` | `[XX]` rojo | Excepción o error del módulo. |
| `SKIP` | `[--]` gris | Módulo omitido/desconocido. |

`Invoke-Step` captura excepciones, registra una alerta `HIGH` y continúa con el siguiente módulo.

---

## 7. Modelo de datos

### Alertas

```powershell
[PSCustomObject]@{
    Severity   = 'HIGH' | 'MEDIUM' | 'LOW'
    Category   = 'Seguridad'
    Details    = 'Descripción del hallazgo'
    FixCommand = 'comando sugerido o N/A'
}
```

### Recomendaciones

```powershell
[PSCustomObject]@{
    Priority   = 'CRITICAL' | 'OPTIMIZE' | 'INFO'
    Area       = 'Antivirus'
    Issue      = 'Problema'
    Action     = 'Acción recomendada'
    FixCommand = 'comando sugerido o N/A'
}
```

### Estado compartido

`60-init.ps1` y `90-main.ps1` inicializan arrays y variables `$script:*` que los módulos llenan. Algunos ejemplos:

- Sistema: `$script:CS`, `$script:BB`, `$script:BIOS`, `$script:OS`, `$script:Temps`, `$script:SysRows`.
- Seguridad: `$script:SecRows`, `$script:CustomRoots`, `$script:FwAllowRules`.
- Hardware: `$script:CpuRows`, `$script:RamRows`, `$script:PagefileRows`, `$script:GpuRows`.
- Discos: `$script:DiskRows`, `$script:VolRows`, `$script:JunkRows`.
- Red: `$script:AdapterRows`, `$script:IpRows`, `$script:LinkRows`, `$script:KpiNetStatus`.
- Procesos: `$script:TopProc`, `$script:StartupRows`, `$script:SvcRows`.
- Energía: `$script:PowerRows`, `$script:BatSummaryRows`, `$script:DumpRows`, `$script:CrashRows`.
- Persistencia: `$script:ScheduledRows`, `$script:ShareRows`, `$script:HostsRows`, `$script:ProxyRows`.

El estado se **resetea** al inicio de cada ejecución para permitir re-ejecuciones en la misma sesión.

---

## 8. Render de tablas

`50-model.ps1` provee `Render-Table`, que:

- Genera HTML con `thead`/`tbody`.
- Aplica badges según severidad/estado.
- Trunca rutas largas con tooltip.
- Agrega botones de acción si se pasan plantillas.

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

`Build-HtmlReport` recibe el score y los módulos omitidos y construye un documento completo con:

- CSS embebido (temas oscuro/claro, componentes, responsive).
- Secciones generadas a partir de las variables de estado.
- JavaScript para navegación, colapso, búsqueda, filtros, copiado/exportación e IA.
- Iconos SVG inline.

El HTML se escribe como UTF-8 sin BOM y declara `<meta charset="utf-8">`.

### Puntos de extensión

- Agregar una sección: crear el bloque HTML en `20-html.ps1` y, si aplica, una entrada en la navegación.
- Agregar una fila/KPI: usar las variables de estado existentes.
- Agregar comportamiento JS: incluir funciones dentro del bloque `<script>`.
- Modificar estilos: bloque `<style>`.

> El HTML se genera desde un **here-string expandible** de PowerShell. Evita backticks literales y `$1`/`$2` en JavaScript; usa `\x60` y callbacks. Ver [DESARROLLO.md](DESARROLLO.md#7-here-strings-de-powershell-trampas).

---

## 10. Exportación

### JSON

`Build-JsonReport` arma un objeto ordenado con:

- `meta`: versión, fecha, equipo, usuario, perfil, duración, score, módulos omitidos.
- `alerts`, `recommendations`.
- `system`, `temperatures`, `security`.
- `network`: adaptadores, IP, ping.
- `storage`: discos y volúmenes.
- `events`.

Se serializa con `ConvertTo-Json -Depth 8` y se escribe en UTF-8.

### Markdown

`Build-MarkdownReport` genera un resumen con metadatos, alertas y recomendaciones. Es útil para tickets o documentación rápida.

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

## 12. Decisiones de diseño

- **PowerShell puro**: cero dependencias, compatible con Windows 10/11.
- **Un solo archivo**: fácil de distribuir por USB o correo.
- **Modular en fuente**: mantenible, pero empaquetado para el usuario final.
- **Solo lectura**: reduce riesgo y permite ejecutarlo en equipos ajenos.
- **Reporte autocontenido**: sin CDN, sin servidor, sin base de datos.
- **IA opt-in**: el diagnóstico nunca sale del equipo sin acción explícita.
- **Re-ejecución sin cerrar**: el loop `do/while ($exitCode -eq 2)` mejora la experiencia de soporte.
