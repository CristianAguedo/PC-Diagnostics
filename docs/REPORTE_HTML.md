# Reporte HTML

El reporte HTML es el entregable principal de PC Diagnostics. Es un archivo **autocontenido** (HTML + CSS + JS embebidos) que se abre en cualquier navegador moderno, sin servidor ni internet (salvo para la IA).

---

## 1. Características

- Tema oscuro/claro con persistencia en `localStorage`.
- Barra lateral de navegación con scrollspy.
- KPIs de salud, temperatura, RAM, red, batería y alertas.
- Secciones colapsables.
- Búsqueda global y filtro “solo problemas”.
- Botones para copiar secciones en Markdown/JSON.
- Exportación completa a JSON/Markdown.
- Panel de IA (Gemini) con modal y respuesta formateada.
- Botón “volver arriba”.
- Diseño responsive (sidebar en desktop, barra superior en pantallas angostas).
- Impresión con estilos dedicados (`@media print`).

---

## 2. Estructura del documento

```text
<header/sidebar>
  Marca, equipo, score, navegación
</header>

<main>
  Topbar: título, metadatos, botones globales
  KPIs
  Sección Resumen ejecutivo
  Sección Alertas
  Sección Recomendaciones
  Sección Sistema / BIOS
  Sección Licencias
  Sección Seguridad
  Sección Privacidad / Servicios
  Sección Hardware
  Sección Drivers
  Sección Discos
  Sección Red
  Sección Puertos
  Sección Procesos
  Sección Cuentas / Updates
  Sección Energía / Batería
  Sección Eventos
  Sección Persistencia
  Sección Programas
  Sección Configuración / Ejecución
</main>

<button IA>  → modal de consulta
<button top> → volver arriba
```

Cada sección tiene la forma:

```html
<section class="section" id="sec-...">
  <div class="sec-hdr" onclick="toggleSection('sec-...')">
    <span class="chev">&#9660;</span>
    <h2>Título</h2>
    <span class="sec-count">contador</span>
    <button>Copiar</button>
  </div>
  <div class="sec-body" id="body-sec-...">
    ...tablas / notas...
  </div>
</section>
```

---

## 3. Encabezado y KPIs

El encabezado muestra:

- Nombre del equipo y usuario.
- Score (`0–100`) con color y etiqueta.
- Fecha, duración, gateway y perfil.
- Módulos omitidos (si hay).

Los KPIs resumen:

- Alertas HIGH/MEDIUM/LOW.
- Temperatura máxima.
- Uso de RAM.
- Estado de red.
- Salud de batería.
- Salud del disco principal.
- Otros indicadores según disponibilidad.

Los valores no disponibles se muestran como `N/A`.

---

## 4. Navegación

- La barra lateral lista todas las secciones.
- Al hacer scroll, se resalta la sección activa (scrollspy).
- Al hacer clic, se desplaza suavemente.
- Si la sección está colapsada, se expande automáticamente.
- En pantallas < 980 px, la barra se convierte en una fila superior con wrap.

---

## 5. Botones globales

| Botón | Acción |
|---|---|
| **Tema** | Alterna oscuro/claro y guarda la preferencia. |
| **Privacidad** | Alterna valores enmascarados/reales en el DOM. |
| **Expandir todo** | Expande todas las secciones. |
| **Colapsar todo** | Colapsa todas las secciones. |
| **Buscar** | Filtra filas de tablas por texto. |
| **Solo problemas** | Muestra filas con indicios de riesgo. |
| **Copiar todo MD** | Copia el reporte en Markdown. |
| **Copiar todo JSON** | Copia el reporte en JSON. |
| **Descargar JSON/MD** | Descarga el reporte en el formato elegido. |

---

## 6. Tablas y badges

Las tablas se generan con `Render-Table`. Los badges se aplican según el nombre de columna y el valor:

- **Severity / Priority / Severidad / Prioridad**
  - `HIGH`, `CRITICAL`, `ALTA`, `CRITICA` → rojo.
  - `MEDIUM`, `OPTIMIZE`, `MEDIA`, `OPTIMIZAR` → ámbar.
  - `LOW`, `INFO`, `BAJA` → verde.
- **Status / Health / Role / Estado / Salud / Rol**
  - Valores como `Healthy`, `OK`, `Enabled`, `Licensed`, `Up`, `Secure`, `Active`, `Stable` → verde.
  - `DISABLED`, `Error`, `Unlicensed`, `Non-Genuine`, `VULNERABLE`, `Exposed`, `Unstable`, `Unreachable`, `Deshabilitado`, `Expuesto`, etc. → rojo.
  - `Warning`, `Degraded`, `Predictive Failure`, `At Risk`, `Fluctuaciones menores` → ámbar.

Las rutas/comandos largos se truncan visualmente con tooltip y botón de copia.

---

## 7. Búsqueda y filtro “solo problemas”

### Búsqueda

Filtra cualquier fila de tabla cuyo texto contenga el término (sin distinguir mayúsculas).

### Solo problemas

Muestra filas que contengan alguna de estas palabras clave (entre otras):

```text
high, critical, error, fail, disabled, deshabilitado, vulnerable,
expuesto, inestable, inalcanzable, pendiente, critico, no genuino,
sin licencia, at risk, degraded, predictive failure
```

Es un filtro heurístico: puede dejar fuera problemas descritos con otras palabras.

---

## 8. Privacidad

Los valores sensibles se renderizan como:

```html
<span class="secret-val" data-raw="..." data-masked="...">...</span>
```

- Por defecto se muestra el valor enmascarado.
- El botón **Privacidad** alterna entre enmascarado y real.
- Los botones **Copiar** de esos campos permiten copiar el valor completo de forma explícita.
- La IA usa el texto visible, por lo que respeta el estado del toggle.

Detalle en [SEGURIDAD_PRIVACIDAD.md](SEGURIDAD_PRIVACIDAD.md).

---

## 9. Copiar y exportar

### Por sección

Cada sección tiene **Copiar MD** y **Copiar JSON**. El Markdown incluye las tablas de esa sección; el JSON incluye los datos estructurados.

### Global

- **Copiar todo (MD/JSON)** usa el reporte completo.
- **Descargar** genera un archivo `pc_diagnostics_report.json` o `.md`.
- Las tablas respetan el filtro de búsqueda/problemas al exportar (solo filas visibles).

### Portapapeles

Se usa `navigator.clipboard` con fallback a `document.execCommand('copy')` para navegadores antiguos o contextos sin permisos.

---

## 10. Panel IA (Gemini)

### Abrir/cerrar

- Botón flotante **IA**.
- Se abre como modal centrado con backdrop difuminado.
- Se cierra con el botón **Cerrar**, clic en el backdrop o `Esc`.

### Controles

| Control | Función |
|---|---|
| API Key | Key de Gemini (manual por defecto). |
| Recordar key | Guarda la key en `localStorage` del navegador. |
| Modelo | Modelo a usar; por defecto `gemini-3.5-flash-lite`. |
| Qué enviar | Alcance del contexto. |
| Sección | Selector cuando el alcance es “Sección”. |
| Pregunta/instrucción | Prompt editable. |
| Texto personalizado | Contexto libre cuando el alcance es “Texto personalizado”. |
| Enviar a Gemini | Llama a la API y muestra la respuesta. |
| Copiar prompt | Copia el prompt completo sin llamar a la API. |
| Copiar respuesta | Copia la última respuesta. |
| Limpiar | Limpia la respuesta. |
| Ampliar respuesta | Oculta la configuración y da todo el ancho a la respuesta. |

### Alcances

1. **Solo alertas + recomendaciones** (recomendado).
2. **Resumen ejecutivo + alertas**.
3. **Sección específica**.
4. **Reporte completo** (se recorta si supera ~120 000 caracteres).
5. **Texto personalizado**.

### Respuesta

- Se renderiza como **Markdown**: títulos, listas anidadas, negritas, cursivas, código inline, bloques de código, enlaces, citas, separadores y tablas.
- Los errores de API/red se muestran con un mensaje claro.
- El botón “Ampliar respuesta” mejora la lectura en pantallas grandes.

Más en [IA_GEMINI.md](IA_GEMINI.md).

---

## 11. Renderizado de Markdown (detalle técnico)

La función `renderMarkdown`:

1. Normaliza saltos de línea.
2. Extrae bloques de código cercados (```` ``` ```` o `~~~`) antes de procesar inline.
3. Procesa línea por línea:
   - Títulos `#` a `######`.
   - Separadores `---`, `***`, `___`.
   - Citas `>`.
   - Tablas `| ... |`.
   - Listas ordenadas y no ordenadas con anidamiento.
   - Párrafos.
4. Aplica formato inline: código, negrita, cursiva, tachado, enlaces.
5. Reinserta los bloques de código escapados.

### Numeración de listas

Si una lista ordenada se interrumpe (por ejemplo, por un bloque de código) y luego continúa, se reabre con `start="N"` para conservar la numeración.

### Seguridad

Todo el texto de la IA se escapa antes de insertarse como HTML, salvo las etiquetas que genera el propio renderizador. Esto evita inyección de HTML desde la respuesta.

---

## 12. Compatibilidad

- Chrome/Edge/Firefox/Safari modernos.
- No requiere conexión para ver el reporte.
- La IA requiere conexión y una API key válida.
- Si el navegador bloquea `fetch` por CORS/red, usa **Copiar prompt**.

---

## 13. Impresión y PDF

El CSS incluye reglas `@media print` que:

- Ocultan sidebar, toolbar, botones y acciones.
- Fuerzan fondo blanco/texto negro.
- Expanden las secciones colapsadas.
- Evitan posiciones fijas de tablas.

Puedes usar **Ctrl+P → Guardar como PDF** para obtener una versión imprimible.

---

## 14. Notas para desarrollo

El HTML se genera desde un **here-string expandible** de PowerShell (`@" ... "@`). Por eso:

- No uses backticks literales en JavaScript (usa `\x60`).
- No uses `$1`, `$2` en reemplazos de regex (usa callbacks).
- Escapa correctamente cualquier valor insertado.
- Evita duplicar funciones: el último `function` gana.

Ver [DESARROLLO.md](DESARROLLO.md#7-here-strings-de-powershell-trampas).
