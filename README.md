# PC Diagnostics

> DiagnÃ³stico tÃ©cnico de PC para Windows 10/11 en un solo archivo `.bat`: recopila estado del sistema, seguridad, hardware, discos, red, rendimiento y persistencia; calcula un score de salud y genera un reporte HTML interactivo con anÃ¡lisis opcional por IA (Gemini).

![Plataforma](https://img.shields.io/badge/Windows-10%20%2F%2011-0078D4)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE)
![Dependencias](https://img.shields.io/badge/dependencias-ninguna-22c55e)
![Salida](https://img.shields.io/badge/salida-HTML%20%7C%20JSON%20%7C%20MD-0ea5e9)

---

## 1. QuÃ© es

**PC Diagnostics** es una herramienta de diagnÃ³stico y auditorÃ­a rÃ¡pida para equipos Windows. Se ejecuta como Administrador, recorre 15 mÃ³dulos de anÃ¡lisis, detecta problemas con severidad (`HIGH`, `MEDIUM`, `LOW`) y genera un **reporte HTML autocontenido** (sin servidor, sin internet obligatorio) que se puede abrir, filtrar, exportar y compartir.

El proyecto estÃ¡ pensado para:

- TÃ©cnicos de soporte que necesitan un relevamiento completo en minutos.
- Usuarios avanzados que quieren entender el estado real de su equipo.
- Entornos de mantenimiento preventivo y auditorÃ­a bÃ¡sica.
- DiagnÃ³stico remoto asistido (se comparte el HTML/JSON/MD).
- AnÃ¡lisis asistido por IA con control explÃ­cito de privacidad.

No instala nada, no modifica configuraciones y no borra archivos: **solo lee y reporta**. Las acciones correctivas se muestran como comandos sugeridos que el usuario decide ejecutar.

---

## 2. Para quÃ© se usa

| Necesidad | QuÃ© aporta PC Diagnostics |
|---|---|
| Equipo lento o inestable | Uso de CPU/RAM, pagefile, top procesos, servicios de inicio, eventos crÃ­ticos, crashes y reinicios pendientes. |
| Posible infecciÃ³n o manipulaciÃ³n | Estado de Defender, tamper protection, exclusiones, firewall, SMBv1, RDP, UAC, LSA, certificados raÃ­z no estÃ¡ndar, tareas/shares/hosts/proxy. |
| Disco en riesgo | Salud SMART, temperatura, desgaste, horas encendido, espacio libre, TRIM y basura acumulada. |
| Problemas de red | Adaptadores, IP, gateway, DNS, Wi-Fi, prueba de estabilidad por ping con pÃ©rdida/jitter. |
| Drivers faltantes | Dispositivos PnP con error y enlaces de descarga sugeridos. |
| Licencias | Estado de activaciÃ³n Windows/Office, clave OEM enmascarada y detecciÃ³n de KMS manual. |
| Hardware | CPU, RAM por ranura, GPU, baterÃ­a (salud/ciclos), temperaturas ACPI. |
| Inventario | Programas instalados, usuarios locales, administradores, hotfixes, tareas programadas. |
| Entrega profesional | Reporte HTML moderno con score, alertas, recomendaciones, exportaciÃ³n JSON/MD e IA opcional. |

---

## 3. Beneficios

- **Un solo archivo distribuible**: `dist/PC_Diagnostics.bat`, sin instalador ni dependencias externas.
- **Sin Python, sin Node, sin servicios**: solo Windows PowerShell 5.1+ (incluido en Windows 10/11).
- **Dos interfaces**: TUI ligera (navegación con flechas/click) o menú clásico; selección automática con fallback. El menú muestra qué módulos se incluirán/omitirán antes de ejecutar.
- **RÃ¡pido de ejecutar**: perfiles predefinidos (`Completo`, `RÃ¡pido`, `Solo red`, `Solo seguridad`, `Solo hardware`).
- **Modular y mantenible**: cÃ³digo fuente separado por etapas en `src/`, ensamblado por `build.ps1`.
- **Reporte moderno**: tema oscuro/claro, navegaciÃ³n lateral, bÃºsqueda global, filtro â€œsolo problemasâ€, secciones colapsables, copiar/exportar.
- **Privacidad por diseÃ±o**: enmascarado de seriales y claves, toggle de privacidad y control de quÃ© se envÃ­a a la IA.
- **IA opcional y explÃ­cita**: la API key se carga manualmente en el HTML por defecto; nunca se lee de un `.env`.
- **Acciones seguras**: no aplica cambios; entrega comandos y rutas para que el usuario decida.
- **Trazabilidad**: salida con timestamp, perfil usado, duraciÃ³n, score y mÃ³dulos omitidos.

---

## 4. CaracterÃ­sticas principales

### 15 mÃ³dulos de diagnÃ³stico

1. Sistema, BIOS y sensores tÃ©rmicos
2. Licencias y activaciÃ³n
3. Seguridad y vulnerabilidades
4. TelemetrÃ­a, privacidad y servicios
5. CPU, RAM, pagefile y GPU
6. Drivers y errores de dispositivos (PnP)
7. Discos, SMART, TRIM y limpieza
8. Red, Wi-Fi y estabilidad (ping)
9. Puertos y conexiones activas
10. Procesos, inicio y servicios
11. Usuarios, administradores, updates y PATH
12. EnergÃ­a, baterÃ­a, dumps y crashes
13. Inventario de programas
14. Eventos crÃ­ticos y reinicio pendiente
15. Tareas programadas, shares, proxy y hosts
16. Diagnóstico profundo (SFC/DISM) [opcional, lento, desactivado por defecto]

Cada mÃ³dulo puede activarse o desactivarse individualmente. Ver referencia completa en **[docs/MODULOS.md](docs/MODULOS.md)**.

### Reporte HTML

- Score de salud 0â€“100 con etiqueta (`Bueno`, `Regular`, `CrÃ­tico`).
- Alertas priorizadas y recomendaciones con comandos copiables.
- Buscador global y filtro â€œsolo problemasâ€.
- Secciones colapsables, navegaciÃ³n con scrollspy y botÃ³n â€œvolver arribaâ€.
- Tema oscuro/claro persistente y barra de scroll adaptada.
- Botones por secciÃ³n para copiar Markdown/JSON.
- ExportaciÃ³n completa a JSON y Markdown.
- Panel **Consultar con IA (Gemini)** con modal, Markdown formateado y selecciÃ³n de alcance.

Ver **[docs/REPORTE_HTML.md](docs/REPORTE_HTML.md)**.

### IA (Gemini) opcional

- La key se carga **manualmente** en el reporte por defecto.
- OpciÃ³n de recordarla en `localStorage` de ese navegador.
- OpciÃ³n avanzada de embeber la key solo en un HTML generado (uso personal).
- Se puede enviar: alertas + recomendaciones, resumen, una secciÃ³n, el reporte completo o texto personalizado.
- El contenido enviado respeta el enmascarado de privacidad visible en el reporte.
- Siempre existe la alternativa **â€œCopiar promptâ€** para usar la IA que prefieras sin API.

Ver **[docs/IA_GEMINI.md](docs/IA_GEMINI.md)**.

### Perfiles

| Perfil | MÃ³dulos | Ping | Uso |
|---|---|---|---|
| **Completo** (default) | Todos | 30 paquetes | DiagnÃ³stico general |
| **RÃ¡pido** | Todos menos programs/persistence/events | 10 paquetes | Chequeo veloz |
| **Solo red** | network, ports | 30 paquetes | Conectividad/estabilidad |
| **Solo seguridad** | system, security, telemetry, accounts, events, persistence | off | AuditorÃ­a de hardening |
| **Solo hardware** | system, hardware, drivers, storage, power | off | Equipo fÃ­sico/discos |

---

## 5. Inicio rÃ¡pido (usuario final)

1. Descarga o copia `dist/PC_Diagnostics.bat`.
2. Clic derecho â†’ **Ejecutar como administrador**.
3. En el menÃº principal, elige el perfil (por defecto **Completo**) y confirma.
4. Espera a que terminen los mÃ³dulos (la red puede tardar segÃºn el perfil).
5. Al finalizar se abre el reporte HTML y aparece el menÃº post-ejecuciÃ³n.
6. Desde el menÃº puedes abrir el reporte, abrir la carpeta, exportar JSON/MD, ejecutar otro diagnÃ³stico o salir.

> El archivo se puede copiar por USB y ejecutar en otro equipo. No requiere instalaciÃ³n.

Ruta de salida por defecto: **Escritorio**. Archivos:

```text
PC_Diagnostics_2026-12-11_14-30.html
PC_Diagnostics_2026-12-11_14-30.json   (opcional)
PC_Diagnostics_2026-12-11_14-30.md     (opcional)
```

Manual detallado: **[docs/MANUAL_USO.md](docs/MANUAL_USO.md)**.

---

## 6. Requisitos

| Requisito | Detalle |
|---|---|
| Sistema operativo | Windows 10 o Windows 11 (tambiÃ©n la mayorÃ­a de Windows 8.1/Server con PowerShell 5.1) |
| PowerShell | 5.1 o superior (incluido por defecto) |
| Permisos | Administrador (necesario para Defender, firewall, BitLocker, discos, servicios, etc.) |
| Consola | Windows PowerShell o consola compatible; se fuerza UTF-8 |
| Internet | Opcional. Solo se usa para la API de Gemini si decides enviar el diagnÃ³stico. |
| Dependencias | Ninguna (no Python, no Node, no mÃ³dulos externos) |

Algunos datos pueden no estar disponibles segÃºn el hardware, drivers, ediciÃ³n de Windows o polÃ­ticas de la organizaciÃ³n. El reporte indica â€œN/Aâ€ o secciÃ³n vacÃ­a cuando no hay datos.

---

## 7. Estructura del proyecto

```text
PC-Diagnostic/
â”œâ”€ build.ps1                  # Ensambla todo en dist/PC_Diagnostics.bat
â”œâ”€ run-dev.ps1                # Ejecuta desde fuente sin empaquetar
â”œâ”€ README.md                  # Este documento
â”œâ”€ dist/
â”‚  â””â”€ PC_Diagnostics.bat      # Artefacto distribuible (Ãºnico archivo)
â”œâ”€ docs/
â”‚  â”œâ”€ MANUAL_USO.md
â”‚  â”œâ”€ ARQUITECTURA.md
â”‚  â”œâ”€ MODULOS.md
â”‚  â”œâ”€ modulos/               # Una pÃ¡gina detallada por mÃ³dulo
â”‚  â”œâ”€ CONFIGURACION.md
â”‚  â”œâ”€ REPORTE_HTML.md
â”‚  â”œâ”€ IA_GEMINI.md
â”‚  â”œâ”€ SEGURIDAD_PRIVACIDAD.md
â”‚  â”œâ”€ DESARROLLO.md
â”‚  â”œâ”€ SOLUCION_PROBLEMAS.md
â”‚  â”œâ”€ FAQ.md
â”‚  â””â”€ CHANGELOG.md
â””â”€ src/
   â”œâ”€ bootstrap/header.bat    # Lanzador: admin + extrae y ejecuta el PS1 embebido
   â”œâ”€ README.md               # Notas rÃ¡pidas del cÃ³digo fuente
   â”œâ”€ core/
   â”‚  â”œâ”€ 00-header.ps1        # VersiÃ³n, entorno, UTF-8
   â”‚  â”œâ”€ 10-config.ps1        # ConfiguraciÃ³n, perfiles, lista de mÃ³dulos
   â”‚  â”œâ”€ 20-utils.ps1         # Escape HTML, masking, helpers
   â”‚  â”œâ”€ 30-ui.ps1            # UI de consola (banner, pasos, subpasos)
   â”‚  â”œâ”€ 40-menu.ps1          # MenÃº principal y submenÃºs
   â”‚  â”œâ”€ 50-model.ps1         # Alertas, recomendaciones, render de tablas
   â”‚  â”œâ”€ 60-init.ps1          # Estado compartido e inicializaciÃ³n
   â”‚  â”œâ”€ 80-scoring.ps1       # CÃ¡lculo de score de salud
   â”‚  â”œâ”€ 90-main.ps1          # Orquestador de mÃ³dulos y post-ejecuciÃ³n
   â”‚  â””â”€ 99-entry.ps1         # Punto de entrada, loop y manejo de errores
   â”œâ”€ modules/                # 15 mÃ³dulos de escaneo (01 a 15)
   â””â”€ report/
      â”œâ”€ 10-export.ps1        # ExportaciÃ³n JSON / Markdown
      â””â”€ 20-html.ps1          # Reporte HTML + CSS + JS + panel IA
```

---

## 8. CÃ³mo funciona (flujo)

```text
PC_Diagnostics.bat
   â”‚
   â”œâ”€ Verifica permisos de Administrador
   â”œâ”€ chcp 65001 (UTF-8)
   â”œâ”€ Extrae el bloque PowerShell embebido a un .ps1 temporal (UTF-8 con BOM)
   â””â”€ Ejecuta PowerShell con ese script
         â”‚
         â”œâ”€ Carga configuraciÃ³n y estado
         â”œâ”€ MenÃº interactivo (perfil, mÃ³dulos, ping, salida, IA, salir)
         â”‚     â””â”€ "Iniciar" â†’ Invoke-Main
         â”œâ”€ Ejecuta mÃ³dulos activos (Invoke-Step por mÃ³dulo)
         â”‚     â””â”€ Cada mÃ³dulo llena estado + Add-Alert / Add-Rec
         â”œâ”€ Calcula score (Get-HealthScore)
         â”œâ”€ Genera HTML (+ JSON/MD opcionales)
         â”œâ”€ Abre el HTML (si estÃ¡ configurado)
         â””â”€ MenÃº post-ejecuciÃ³n
               â”œâ”€ Abrir HTML / carpeta
               â”œâ”€ Exportar JSON / MD
               â”œâ”€ Otro diagnÃ³stico (reinicia el loop)
               â””â”€ Salir
```

Detalle tÃ©cnico completo en **[docs/ARQUITECTURA.md](docs/ARQUITECTURA.md)**.

---

## 9. Score de salud

El score inicia en **100** y descuenta por cada alerta:

| Severidad | Descuento |
|---|---|
| HIGH | âˆ’10 |
| MEDIUM | âˆ’4 |
| LOW | âˆ’1 |
| Otra | âˆ’2 |

Etiquetas:

| Rango | Etiqueta | Color |
|---|---|---|
| 85â€“100 | Bueno | Verde |
| 65â€“84 | Regular | Ãmbar |
| 0â€“64 | CrÃ­tico | Rojo |

Es un indicador **orientativo**, no un veredicto mÃ©dico del equipo. Un score alto no garantiza ausencia de problemas no cubiertos por los mÃ³dulos.

---

## 10. Privacidad y seguridad

- **No se aplican cambios**: solo lectura y generaciÃ³n de reportes.
- **Enmascarado por defecto**: seriales, claves de producto y secretos se muestran parcialmente y se pueden revelar/copiar con acciÃ³n explÃ­cita.
- **Modo privacidad** en el HTML: alterna entre valor enmascarado y completo.
- **API key de IA**:
  - Por defecto se ingresa manualmente en el reporte.
  - No se lee automÃ¡ticamente de ningÃºn archivo `.env`.
  - No se escribe en `src/` ni en el `.bat`.
  - Opcionalmente se guarda en `localStorage` del navegador si el usuario lo marca.
  - La opciÃ³n â€œembeber keyâ€ deja la clave **dentro del HTML generado** (uso personal; no compartir ese HTML).
- **IA**: antes de enviar se usa el texto visible del reporte, por lo que respeta el enmascarado activo. Revisa igualmente quÃ© compartes.

MÃ¡s detalle: **[docs/SEGURIDAD_PRIVACIDAD.md](docs/SEGURIDAD_PRIVACIDAD.md)**.

---

## 11. DocumentaciÃ³n

| Documento | Contenido |
|---|---|
| [Manual de uso](docs/MANUAL_USO.md) | GuÃ­a paso a paso, menÃºs, perfiles, salidas, interpretaciÃ³n y pos-ejecuciÃ³n. |
| [Arquitectura](docs/ARQUITECTURA.md) | DiseÃ±o modular, flujo de ejecuciÃ³n, estado compartido, build y contrato de mÃ³dulos. |
| [MÃ³dulos](docs/MODULOS.md) | Referencia de los 15 mÃ³dulos: quÃ© lee cada uno, quÃ© alertas genera y comandos sugeridos. |
| [MÃ³dulos Â· detalle](docs/modulos/README.md) | Una pÃ¡gina por mÃ³dulo: propÃ³sito, datos, interpretaciÃ³n, limitaciones y buenas prÃ¡cticas. |
| [ConfiguraciÃ³n](docs/CONFIGURACION.md) | Todas las opciones, perfiles, ping, salida, IA y valores por defecto. |
| [Reporte HTML](docs/REPORTE_HTML.md) | UI, navegaciÃ³n, score, filtros, copiar/exportar, accesibilidad y panel IA. |
| [IA Gemini](docs/IA_GEMINI.md) | CÃ³mo obtener/usar la API key, alcances, modelo, privacidad y errores. |
| [Seguridad y privacidad](docs/SEGURIDAD_PRIVACIDAD.md) | Enmascarado, datos sensibles, manejo de la key y buenas prÃ¡cticas. |
| [Desarrollo](docs/DESARROLLO.md) | Agregar mÃ³dulos, modificar el HTML, build, validaciones y trampas de here-strings. |
| [SoluciÃ³n de problemas](docs/SOLUCION_PROBLEMAS.md) | Errores comunes, permisos, PowerShell, red, IA, mojibake y datos faltantes. |
| [FAQ](docs/FAQ.md) | Preguntas frecuentes y respuestas rÃ¡pidas. |
| [Changelog](docs/CHANGELOG.md) | Historial de cambios relevantes. |

Notas del cÃ³digo fuente: [src/README.md](src/README.md).

---

## 12. Build y desarrollo

### Ejecutar desde fuente (desarrollo)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run-dev.ps1
```

`run-dev.ps1` concatena `src/` en un `.ps1` temporal y lo ejecuta con PowerShell. Ãštil para iterar sin generar el `.bat`.

### Generar el distribuible

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1
```

Salida: **`dist/PC_Diagnostics.bat`** (Ãºnico archivo). El build no modifica la raÃ­z ni requiere herramientas externas.

### Validar el resultado

```powershell
$raw = Get-Content -LiteralPath .\dist\PC_Diagnostics.bat -Raw -Encoding UTF8
$marker = '###PS_' + 'START###'
$ps = $raw.Split([string[]]@($marker), 2, [StringSplitOptions]::None)[1]
$tokens = $null; $errors = $null
[void][System.Management.Automation.Language.Parser]::ParseInput($ps, [ref]$tokens, [ref]$errors)
"Errores de parseo: $($errors.Count)"
```

Para agregar un mÃ³dulo, ver **[docs/DESARROLLO.md](docs/DESARROLLO.md)**.

---

## 13. Limitaciones conocidas

- Requiere Administrador para la mayorÃ­a de los datos de seguridad y hardware.
- La disponibilidad de sensores tÃ©rmicos depende de ACPI/drivers; puede no haber datos.
- `Get-PhysicalDisk`/SMART puede no exponer temperatura/desgaste en algunos discos USB o controladoras.
- La prueba de ping puede tardar segÃºn `paquetes Ã— objetivos`; ajustable en el menÃº.
- El reporte es estÃ¡tico (HTML + JS embebido): no se actualiza solo.
- La IA es opcional y depende de una API key y conectividad; puede fallar por cuota, CORS o modelo inexistente.
- No reemplaza un anÃ¡lisis forense, un antivirus dedicado ni un diagnÃ³stico de hardware profesional.

---

## 14. SoluciÃ³n rÃ¡pida de problemas

| SÃ­ntoma | Causa probable / soluciÃ³n |
|---|---|
| â€œEjecuta como Administradorâ€ | Clic derecho sobre el `.bat` â†’ Ejecutar como administrador. |
| La ventana se cierra al terminar | Usa el menÃº post-ejecuciÃ³n o ejecuta desde una consola PowerShell. |
| No se genera el HTML | Revisa permisos de escritura en Escritorio; define otra carpeta en â€œOpciones de salidaâ€. |
| Faltan datos (N/A) | Hardware/driver no expone el dato o falta privilegio. |
| La IA da error 400/404 | Modelo inexistente o key invÃ¡lida; cambia el modelo en el panel IA. |
| La IA da error de red/CORS | Usa â€œCopiar promptâ€ o revisa proxy/firewall. |
| `Ã¢â€“Â¼` o caracteres raros | Reporte generado con una versiÃ³n anterior: vuelve a generarlo con el build actual. |
| El ping tarda demasiado | Baja paquetes/objetivos en â€œConfigurar pingâ€. |

GuÃ­a completa: **[docs/SOLUCION_PROBLEMAS.md](docs/SOLUCION_PROBLEMAS.md)**.

---

## 15. Preguntas frecuentes

**Â¿Instala algo?** No. Solo lee informaciÃ³n y escribe reportes.

**Â¿Necesita internet?** No para el diagnÃ³stico. Solo para la IA si decides usarla.

**Â¿Puedo compartir el HTML?** SÃ­, salvo que hayas embebido la API key. En ese caso no lo compartas.

**Â¿Se sube algo automÃ¡ticamente?** No. Nada sale del equipo salvo que uses â€œEnviar a Geminiâ€.

**Â¿Funciona en Windows 7?** No estÃ¡ soportado; requiere PowerShell 5.1+ y cmdlets modernos.

**Â¿Puedo usarlo en empresas?** SÃ­, respetando las polÃ­ticas internas y la confidencialidad de los datos.

MÃ¡s en **[docs/FAQ.md](docs/FAQ.md)**.

---

## 16. Aviso

Esta herramienta entrega **informaciÃ³n y recomendaciones**. Los comandos sugeridos pueden modificar el sistema; ejecutarlos es responsabilidad del usuario. Antes de aplicar cambios crÃ­ticos (drivers, firewall, polÃ­ticas, borrado de datos), realiza una copia de seguridad y valida el impacto en tu entorno.

---

**VersiÃ³n del motor:** 2.0 Â· **Plataforma:** Windows 10/11 Â· **PowerShell:** 5.1+

