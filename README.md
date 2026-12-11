# PC Diagnostics

> Diagnóstico técnico de PC para Windows 10/11 en un solo archivo `.bat`: recopila estado del sistema, seguridad, hardware, discos, red, rendimiento y persistencia; calcula un score de salud y genera un reporte HTML interactivo con análisis opcional por IA (Gemini).

![Plataforma](https://img.shields.io/badge/Windows-10%20%2F%2011-0078D4)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE)
![Dependencias](https://img.shields.io/badge/dependencias-ninguna-22c55e)
![Salida](https://img.shields.io/badge/salida-HTML%20%7C%20JSON%20%7C%20MD-0ea5e9)

---

## 1. Qué es

**PC Diagnostics** es una herramienta de diagnóstico y auditoría rápida para equipos Windows. Se ejecuta como Administrador, recorre 15 módulos de análisis, detecta problemas con severidad (`HIGH`, `MEDIUM`, `LOW`) y genera un **reporte HTML autocontenido** (sin servidor, sin internet obligatorio) que se puede abrir, filtrar, exportar y compartir.

El proyecto está pensado para:

- Técnicos de soporte que necesitan un relevamiento completo en minutos.
- Usuarios avanzados que quieren entender el estado real de su equipo.
- Entornos de mantenimiento preventivo y auditoría básica.
- Diagnóstico remoto asistido (se comparte el HTML/JSON/MD).
- Análisis asistido por IA con control explícito de privacidad.

No instala nada, no modifica configuraciones y no borra archivos: **solo lee y reporta**. Las acciones correctivas se muestran como comandos sugeridos que el usuario decide ejecutar.

---

## 2. Para qué se usa

| Necesidad | Qué aporta PC Diagnostics |
|---|---|
| Equipo lento o inestable | Uso de CPU/RAM, pagefile, top procesos, servicios de inicio, eventos críticos, crashes y reinicios pendientes. |
| Posible infección o manipulación | Estado de Defender, tamper protection, exclusiones, firewall, SMBv1, RDP, UAC, LSA, certificados raíz no estándar, tareas/shares/hosts/proxy. |
| Disco en riesgo | Salud SMART, temperatura, desgaste, horas encendido, espacio libre, TRIM y basura acumulada. |
| Problemas de red | Adaptadores, IP, gateway, DNS, Wi-Fi, prueba de estabilidad por ping con pérdida/jitter. |
| Drivers faltantes | Dispositivos PnP con error y enlaces de descarga sugeridos. |
| Licencias | Estado de activación Windows/Office, clave OEM enmascarada y detección de KMS manual. |
| Hardware | CPU, RAM por ranura, GPU, batería (salud/ciclos), temperaturas ACPI. |
| Inventario | Programas instalados, usuarios locales, administradores, hotfixes, tareas programadas. |
| Entrega profesional | Reporte HTML moderno con score, alertas, recomendaciones, exportación JSON/MD e IA opcional. |

---

## 3. Beneficios

- **Un solo archivo distribuible**: `dist/PC_Diagnostics.bat`, sin instalador ni dependencias externas.
- **Sin Python, sin Node, sin servicios**: solo Windows PowerShell 5.1+ (incluido en Windows 10/11).
- **Rápido de ejecutar**: perfiles predefinidos (`Completo`, `Rápido`, `Solo red`, `Solo seguridad`, `Solo hardware`).
- **Modular y mantenible**: código fuente separado por etapas en `src/`, ensamblado por `build.ps1`.
- **Reporte moderno**: tema oscuro/claro, navegación lateral, búsqueda global, filtro “solo problemas”, secciones colapsables, copiar/exportar.
- **Privacidad por diseño**: enmascarado de seriales y claves, toggle de privacidad y control de qué se envía a la IA.
- **IA opcional y explícita**: la API key se carga manualmente en el HTML por defecto; nunca se lee de un `.env`.
- **Acciones seguras**: no aplica cambios; entrega comandos y rutas para que el usuario decida.
- **Trazabilidad**: salida con timestamp, perfil usado, duración, score y módulos omitidos.

---

## 4. Características principales

### 15 módulos de diagnóstico

1. Sistema, BIOS y sensores térmicos
2. Licencias y activación
3. Seguridad y vulnerabilidades
4. Telemetría, privacidad y servicios
5. CPU, RAM, pagefile y GPU
6. Drivers y errores de dispositivos (PnP)
7. Discos, SMART, TRIM y limpieza
8. Red, Wi-Fi y estabilidad (ping)
9. Puertos y conexiones activas
10. Procesos, inicio y servicios
11. Usuarios, administradores, updates y PATH
12. Energía, batería, dumps y crashes
13. Inventario de programas
14. Eventos críticos y reinicio pendiente
15. Tareas programadas, shares, proxy y hosts

Cada módulo puede activarse o desactivarse individualmente. Ver referencia completa en **[docs/MODULOS.md](docs/MODULOS.md)**.

### Reporte HTML

- Score de salud 0–100 con etiqueta (`Bueno`, `Regular`, `Crítico`).
- Alertas priorizadas y recomendaciones con comandos copiables.
- Buscador global y filtro “solo problemas”.
- Secciones colapsables, navegación con scrollspy y botón “volver arriba”.
- Tema oscuro/claro persistente y barra de scroll adaptada.
- Botones por sección para copiar Markdown/JSON.
- Exportación completa a JSON y Markdown.
- Panel **Consultar con IA (Gemini)** con modal, Markdown formateado y selección de alcance.

Ver **[docs/REPORTE_HTML.md](docs/REPORTE_HTML.md)**.

### IA (Gemini) opcional

- La key se carga **manualmente** en el reporte por defecto.
- Opción de recordarla en `localStorage` de ese navegador.
- Opción avanzada de embeber la key solo en un HTML generado (uso personal).
- Se puede enviar: alertas + recomendaciones, resumen, una sección, el reporte completo o texto personalizado.
- El contenido enviado respeta el enmascarado de privacidad visible en el reporte.
- Siempre existe la alternativa **“Copiar prompt”** para usar la IA que prefieras sin API.

Ver **[docs/IA_GEMINI.md](docs/IA_GEMINI.md)**.

### Perfiles

| Perfil | Módulos | Ping | Uso |
|---|---|---|---|
| **Completo** (default) | Todos | 30 paquetes | Diagnóstico general |
| **Rápido** | Todos menos programs/persistence/events | 10 paquetes | Chequeo veloz |
| **Solo red** | network, ports | 30 paquetes | Conectividad/estabilidad |
| **Solo seguridad** | system, security, telemetry, accounts, events, persistence | off | Auditoría de hardening |
| **Solo hardware** | system, hardware, drivers, storage, power | off | Equipo físico/discos |

---

## 5. Inicio rápido (usuario final)

1. Descarga o copia `dist/PC_Diagnostics.bat`.
2. Clic derecho → **Ejecutar como administrador**.
3. En el menú principal, elige el perfil (por defecto **Completo**) y confirma.
4. Espera a que terminen los módulos (la red puede tardar según el perfil).
5. Al finalizar se abre el reporte HTML y aparece el menú post-ejecución.
6. Desde el menú puedes abrir el reporte, abrir la carpeta, exportar JSON/MD, ejecutar otro diagnóstico o salir.

> El archivo se puede copiar por USB y ejecutar en otro equipo. No requiere instalación.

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
| Sistema operativo | Windows 10 o Windows 11 (también la mayoría de Windows 8.1/Server con PowerShell 5.1) |
| PowerShell | 5.1 o superior (incluido por defecto) |
| Permisos | Administrador (necesario para Defender, firewall, BitLocker, discos, servicios, etc.) |
| Consola | Windows PowerShell o consola compatible; se fuerza UTF-8 |
| Internet | Opcional. Solo se usa para la API de Gemini si decides enviar el diagnóstico. |
| Dependencias | Ninguna (no Python, no Node, no módulos externos) |

Algunos datos pueden no estar disponibles según el hardware, drivers, edición de Windows o políticas de la organización. El reporte indica “N/A” o sección vacía cuando no hay datos.

---

## 7. Estructura del proyecto

```text
PC-Diagnostic/
├─ build.ps1                  # Ensambla todo en dist/PC_Diagnostics.bat
├─ run-dev.ps1                # Ejecuta desde fuente sin empaquetar
├─ README.md                  # Este documento
├─ dist/
│  └─ PC_Diagnostics.bat      # Artefacto distribuible (único archivo)
├─ docs/
│  ├─ MANUAL_USO.md
│  ├─ ARQUITECTURA.md
│  ├─ MODULOS.md
│  ├─ modulos/               # Una página detallada por módulo
│  ├─ CONFIGURACION.md
│  ├─ REPORTE_HTML.md
│  ├─ IA_GEMINI.md
│  ├─ SEGURIDAD_PRIVACIDAD.md
│  ├─ DESARROLLO.md
│  ├─ SOLUCION_PROBLEMAS.md
│  ├─ FAQ.md
│  └─ CHANGELOG.md
└─ src/
   ├─ bootstrap/header.bat    # Lanzador: admin + extrae y ejecuta el PS1 embebido
   ├─ README.md               # Notas rápidas del código fuente
   ├─ core/
   │  ├─ 00-header.ps1        # Versión, entorno, UTF-8
   │  ├─ 10-config.ps1        # Configuración, perfiles, lista de módulos
   │  ├─ 20-utils.ps1         # Escape HTML, masking, helpers
   │  ├─ 30-ui.ps1            # UI de consola (banner, pasos, subpasos)
   │  ├─ 40-menu.ps1          # Menú principal y submenús
   │  ├─ 50-model.ps1         # Alertas, recomendaciones, render de tablas
   │  ├─ 60-init.ps1          # Estado compartido e inicialización
   │  ├─ 80-scoring.ps1       # Cálculo de score de salud
   │  ├─ 90-main.ps1          # Orquestador de módulos y post-ejecución
   │  └─ 99-entry.ps1         # Punto de entrada, loop y manejo de errores
   ├─ modules/                # 15 módulos de escaneo (01 a 15)
   └─ report/
      ├─ 10-export.ps1        # Exportación JSON / Markdown
      └─ 20-html.ps1          # Reporte HTML + CSS + JS + panel IA
```

---

## 8. Cómo funciona (flujo)

```text
PC_Diagnostics.bat
   │
   ├─ Verifica permisos de Administrador
   ├─ chcp 65001 (UTF-8)
   ├─ Extrae el bloque PowerShell embebido a un .ps1 temporal (UTF-8 con BOM)
   └─ Ejecuta PowerShell con ese script
         │
         ├─ Carga configuración y estado
         ├─ Menú interactivo (perfil, módulos, ping, salida, IA, salir)
         │     └─ "Iniciar" → Invoke-Main
         ├─ Ejecuta módulos activos (Invoke-Step por módulo)
         │     └─ Cada módulo llena estado + Add-Alert / Add-Rec
         ├─ Calcula score (Get-HealthScore)
         ├─ Genera HTML (+ JSON/MD opcionales)
         ├─ Abre el HTML (si está configurado)
         └─ Menú post-ejecución
               ├─ Abrir HTML / carpeta
               ├─ Exportar JSON / MD
               ├─ Otro diagnóstico (reinicia el loop)
               └─ Salir
```

Detalle técnico completo en **[docs/ARQUITECTURA.md](docs/ARQUITECTURA.md)**.

---

## 9. Score de salud

El score inicia en **100** y descuenta por cada alerta:

| Severidad | Descuento |
|---|---|
| HIGH | −10 |
| MEDIUM | −4 |
| LOW | −1 |
| Otra | −2 |

Etiquetas:

| Rango | Etiqueta | Color |
|---|---|---|
| 85–100 | Bueno | Verde |
| 65–84 | Regular | Ámbar |
| 0–64 | Crítico | Rojo |

Es un indicador **orientativo**, no un veredicto médico del equipo. Un score alto no garantiza ausencia de problemas no cubiertos por los módulos.

---

## 10. Privacidad y seguridad

- **No se aplican cambios**: solo lectura y generación de reportes.
- **Enmascarado por defecto**: seriales, claves de producto y secretos se muestran parcialmente y se pueden revelar/copiar con acción explícita.
- **Modo privacidad** en el HTML: alterna entre valor enmascarado y completo.
- **API key de IA**:
  - Por defecto se ingresa manualmente en el reporte.
  - No se lee automáticamente de ningún archivo `.env`.
  - No se escribe en `src/` ni en el `.bat`.
  - Opcionalmente se guarda en `localStorage` del navegador si el usuario lo marca.
  - La opción “embeber key” deja la clave **dentro del HTML generado** (uso personal; no compartir ese HTML).
- **IA**: antes de enviar se usa el texto visible del reporte, por lo que respeta el enmascarado activo. Revisa igualmente qué compartes.

Más detalle: **[docs/SEGURIDAD_PRIVACIDAD.md](docs/SEGURIDAD_PRIVACIDAD.md)**.

---

## 11. Documentación

| Documento | Contenido |
|---|---|
| [Manual de uso](docs/MANUAL_USO.md) | Guía paso a paso, menús, perfiles, salidas, interpretación y pos-ejecución. |
| [Arquitectura](docs/ARQUITECTURA.md) | Diseño modular, flujo de ejecución, estado compartido, build y contrato de módulos. |
| [Módulos](docs/MODULOS.md) | Referencia de los 15 módulos: qué lee cada uno, qué alertas genera y comandos sugeridos. |
| [Módulos · detalle](docs/modulos/README.md) | Una página por módulo: propósito, datos, interpretación, limitaciones y buenas prácticas. |
| [Configuración](docs/CONFIGURACION.md) | Todas las opciones, perfiles, ping, salida, IA y valores por defecto. |
| [Reporte HTML](docs/REPORTE_HTML.md) | UI, navegación, score, filtros, copiar/exportar, accesibilidad y panel IA. |
| [IA Gemini](docs/IA_GEMINI.md) | Cómo obtener/usar la API key, alcances, modelo, privacidad y errores. |
| [Seguridad y privacidad](docs/SEGURIDAD_PRIVACIDAD.md) | Enmascarado, datos sensibles, manejo de la key y buenas prácticas. |
| [Desarrollo](docs/DESARROLLO.md) | Agregar módulos, modificar el HTML, build, validaciones y trampas de here-strings. |
| [Solución de problemas](docs/SOLUCION_PROBLEMAS.md) | Errores comunes, permisos, PowerShell, red, IA, mojibake y datos faltantes. |
| [FAQ](docs/FAQ.md) | Preguntas frecuentes y respuestas rápidas. |
| [Changelog](docs/CHANGELOG.md) | Historial de cambios relevantes. |

Notas del código fuente: [src/README.md](src/README.md).

---

## 12. Build y desarrollo

### Ejecutar desde fuente (desarrollo)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run-dev.ps1
```

`run-dev.ps1` concatena `src/` en un `.ps1` temporal y lo ejecuta con PowerShell. Útil para iterar sin generar el `.bat`.

### Generar el distribuible

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1
```

Salida: **`dist/PC_Diagnostics.bat`** (único archivo). El build no modifica la raíz ni requiere herramientas externas.

### Validar el resultado

```powershell
$raw = Get-Content -LiteralPath .\dist\PC_Diagnostics.bat -Raw -Encoding UTF8
$marker = '###PS_' + 'START###'
$ps = $raw.Split([string[]]@($marker), 2, [StringSplitOptions]::None)[1]
$tokens = $null; $errors = $null
[void][System.Management.Automation.Language.Parser]::ParseInput($ps, [ref]$tokens, [ref]$errors)
"Errores de parseo: $($errors.Count)"
```

Para agregar un módulo, ver **[docs/DESARROLLO.md](docs/DESARROLLO.md)**.

---

## 13. Limitaciones conocidas

- Requiere Administrador para la mayoría de los datos de seguridad y hardware.
- La disponibilidad de sensores térmicos depende de ACPI/drivers; puede no haber datos.
- `Get-PhysicalDisk`/SMART puede no exponer temperatura/desgaste en algunos discos USB o controladoras.
- La prueba de ping puede tardar según `paquetes × objetivos`; ajustable en el menú.
- El reporte es estático (HTML + JS embebido): no se actualiza solo.
- La IA es opcional y depende de una API key y conectividad; puede fallar por cuota, CORS o modelo inexistente.
- No reemplaza un análisis forense, un antivirus dedicado ni un diagnóstico de hardware profesional.

---

## 14. Solución rápida de problemas

| Síntoma | Causa probable / solución |
|---|---|
| “Ejecuta como Administrador” | Clic derecho sobre el `.bat` → Ejecutar como administrador. |
| La ventana se cierra al terminar | Usa el menú post-ejecución o ejecuta desde una consola PowerShell. |
| No se genera el HTML | Revisa permisos de escritura en Escritorio; define otra carpeta en “Opciones de salida”. |
| Faltan datos (N/A) | Hardware/driver no expone el dato o falta privilegio. |
| La IA da error 400/404 | Modelo inexistente o key inválida; cambia el modelo en el panel IA. |
| La IA da error de red/CORS | Usa “Copiar prompt” o revisa proxy/firewall. |
| `â–¼` o caracteres raros | Reporte generado con una versión anterior: vuelve a generarlo con el build actual. |
| El ping tarda demasiado | Baja paquetes/objetivos en “Configurar ping”. |

Guía completa: **[docs/SOLUCION_PROBLEMAS.md](docs/SOLUCION_PROBLEMAS.md)**.

---

## 15. Preguntas frecuentes

**¿Instala algo?** No. Solo lee información y escribe reportes.

**¿Necesita internet?** No para el diagnóstico. Solo para la IA si decides usarla.

**¿Puedo compartir el HTML?** Sí, salvo que hayas embebido la API key. En ese caso no lo compartas.

**¿Se sube algo automáticamente?** No. Nada sale del equipo salvo que uses “Enviar a Gemini”.

**¿Funciona en Windows 7?** No está soportado; requiere PowerShell 5.1+ y cmdlets modernos.

**¿Puedo usarlo en empresas?** Sí, respetando las políticas internas y la confidencialidad de los datos.

Más en **[docs/FAQ.md](docs/FAQ.md)**.

---

## 16. Aviso

Esta herramienta entrega **información y recomendaciones**. Los comandos sugeridos pueden modificar el sistema; ejecutarlos es responsabilidad del usuario. Antes de aplicar cambios críticos (drivers, firewall, políticas, borrado de datos), realiza una copia de seguridad y valida el impacto en tu entorno.

---

**Versión del motor:** 2.0 · **Plataforma:** Windows 10/11 · **PowerShell:** 5.1+
