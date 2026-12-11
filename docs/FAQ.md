# Preguntas frecuentes

## Generales

### ¿Qué es PC Diagnostics?

Una herramienta de diagnóstico para Windows que recopila información del sistema, seguridad, hardware, discos, red y persistencia, calcula un score de salud y genera un reporte HTML interactivo. Opcionalmente puede enviar un resumen a Gemini para obtener un análisis.

### ¿Instala algo?

No. Solo lee información y escribe archivos de reporte. No modifica configuraciones ni borra datos.

### ¿Es gratis?

Es un proyecto propio; no depende de licencias de terceros. El uso de la API de Gemini sí está sujeto a las condiciones y cuotas de Google.

### ¿Necesita internet?

No para el diagnóstico ni para ver el reporte. Solo si usas **Enviar a Gemini**.

### ¿Funciona sin Administrador?

Puede ejecutarse, pero muchos datos (Defender, firewall, BitLocker, discos, servicios) no estarán disponibles. Se recomienda Administrador.

### ¿Funciona en Windows 7/8?

No está soportado. Requiere PowerShell 5.1+ y cmdlets modernos de Windows 10/11.

### ¿Puedo usarlo en una empresa?

Sí, respetando las políticas internas. Revisa el envío de datos a IA y la confidencialidad de los reportes.

---

## Ejecución

### ¿Cómo lo ejecuto?

Clic derecho sobre `dist/PC_Diagnostics.bat` → **Ejecutar como administrador**.

### ¿Por qué se cierra la ventana?

Al terminar, el programa muestra un menú post-ejecución. Si se cierra antes, ejecútalo desde PowerShell para ver el error.

### ¿Puedo ejecutarlo varias veces?

Sí. La opción `5` del menú post-ejecución reinicia el diagnóstico sin cerrar la ventana.

### ¿Dónde se guarda el reporte?

Por defecto en el Escritorio, con fecha y hora en el nombre. Puedes cambiar la carpeta en **Opciones de salida**.

### ¿Puedo mover el HTML?

Sí, es autocontenido. Solo necesita un navegador. La IA requiere internet si la usas.

---

## Reporte

### ¿Qué significa el score?

Es un indicador orientativo de 0 a 100. Empieza en 100 y descuenta por alertas: HIGH −10, MEDIUM −4, LOW −1. No es un veredicto definitivo.

### ¿Por qué hay alertas si el equipo funciona bien?

Muchas alertas son de hardening (por ejemplo, SMBv1 o UAC), no fallos visibles. El score prioriza riesgos, no solo síntomas.

### ¿Puedo compartir el reporte?

Sí, salvo que hayas embebido una API key. El reporte incluye seriales y claves enmascaradas, pero los valores reales pueden estar en el HTML (`data-raw`). Revísalo antes de compartir.

### ¿Cómo exporto a JSON o Markdown?

Desde **Opciones de salida** antes de ejecutar, o desde el menú post-ejecución / botones del reporte.

### ¿El reporte se actualiza solo?

No. Es una foto del momento de la ejecución.

---

## Módulos

### ¿Puedo desactivar módulos?

Sí, en **Personalizar módulos** (opción 7). Ten en cuenta que si desactivas `network`, el ping se desactiva.

### ¿Por qué faltan datos?

El hardware/driver puede no exponerlos, o falta privilegio/edición de Windows. Es normal en sensores térmicos, SMART de USB, batería en desktops o BitLocker en Home.

### ¿Qué módulo tarda más?

`network`, porque ejecuta el ping configurable. Baja paquetes/objetivos o usa el perfil Rápido.

### ¿Los módulos modifican el sistema?

No. Solo leen y generan alertas/recomendaciones con comandos sugeridos.

---

## IA

### ¿Se envía mi diagnóstico automáticamente?

No. Nada sale del equipo hasta que pulsas **Enviar a Gemini**.

### ¿Dónde se guarda la API key?

- Modo manual: en el campo del panel y, opcionalmente, en `localStorage` del navegador.
- Modo embebido: dentro del HTML generado (uso personal, no compartir).

Nunca se lee de `.env` ni se escribe en `src/` o en el `.bat`.

### ¿Qué datos se envían?

El texto del alcance elegido (alertas, resumen, sección, reporte completo o texto personalizado) más tu instrucción. Respeta el toggle de privacidad visible.

### ¿Puedo usar otra IA?

Sí. Usa **Copiar prompt** y pégalo en Gemini, ChatGPT, Claude, Copilot o un modelo local.

### ¿Por qué falla el modelo?

Puede no existir en tu cuenta/región, faltar cuota o permisos. Cambia el campo **Modelo** por uno disponible.

---

## Privacidad y seguridad

### ¿La herramienta envía telemetría propia?

No.

### ¿Puedo eliminar los datos sensibles?

El enmascarado oculta seriales y claves en la vista, pero los valores reales pueden estar en el HTML. Si necesitas compartirlo, revisa o elimina esos campos, o comparte solo el Markdown.

### ¿Es seguro ejecutar los comandos sugeridos?

No automáticamente. Valida cada comando y su impacto. Algunos cambian configuración de seguridad o red.

### ¿Sirve como antivirus?

No. Es un diagnóstico; complementa, no reemplaza, un antivirus o un análisis forense.

---

## Desarrollo

### ¿Cómo agrego un módulo?

Sigue [DESARROLLO.md](DESARROLLO.md). Resume: crear `src/modules/NN-*.ps1`, registrar en `10-config.ps1`, agregar al `switch` de `90-main.ps1`, actualizar `build.ps1`/`run-dev.ps1` y, si aplica, el HTML.

### ¿Por qué el HTML se corrompe al editar JavaScript?

Porque se genera desde un here-string expandible de PowerShell. Evita backticks literales y `$1`/`$2`; usa `\x60` y callbacks. Ver [DESARROLLO.md](DESARROLLO.md#7-here-strings-de-powershell-trampas).

### ¿Cómo valido el build?

Extrae el bloque PowerShell del `.bat`, parsealo con `Parser::ParseInput` y valida el JS renderizado con `node --check`. Hay ejemplos en [DESARROLLO.md](DESARROLLO.md#8-validaciones-recomendadas).
