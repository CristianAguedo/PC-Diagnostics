# IA Gemini

PC Diagnostics puede enviar parte del diagnóstico a la API de Google Gemini para obtener un análisis priorizado y un plan de acción. La integración es **opcional** y está diseñada para que el usuario controle explícitamente qué se envía y con qué clave.

---

## 1. Filosofía de la integración

- **Opt-in real**: el diagnóstico nunca sale del equipo sin que pulses “Enviar a Gemini”.
- **Key manual por defecto**: no se lee de `.env`, no se hardcodea en `src/` ni en el `.bat`.
- **Privacidad primero**: se envía el texto **visible** del reporte, respetando el enmascarado activo.
- **Alternativa sin API**: “Copiar prompt” permite usar cualquier IA o pegar el contexto manualmente.
- **Sin dependencias**: la llamada se hace desde el navegador con `fetch`.

---

## 2. Obtener una API key

1. Entra a Google AI Studio (https://aistudio.google.com/).
2. Inicia sesión con tu cuenta de Google.
3. Crea una API key para Gemini.
4. Copia la key y guárdala en un lugar seguro.

Recomendaciones:

- Usa una key dedicada a esta herramienta.
- Configura restricciones/cuotas si tu cuenta lo permite.
- No la compartas ni la subas a repositorios.
- Rótala si sospechas que se filtró.

---

## 3. Modos de uso

### 3.1 Manual en el reporte (recomendado)

1. Genera el reporte con la IA habilitada (por defecto).
2. Abre el HTML y pulsa el botón **IA**.
3. Pega la key en el campo **API Key Gemini**.
4. Opcional: marca **Recordar key en este navegador** (`localStorage`).
5. Elige el alcance y pulsa **Enviar a Gemini**.

La key no se escribe en el archivo HTML ni en el `.bat`; solo vive en el campo del navegador (y en `localStorage` si lo pides).

### 3.2 Key embebida en el HTML (uso personal)

Desde el menú del `.bat`: `10. Configurar IA (Gemini)` → opción `3`.

- La key se inserta en el HTML **de esa ejecución**.
- No se guarda en `src/` ni en el `.bat`.
- Sirve para abrir el reporte y usar la IA sin pegar la key cada vez.
- **Riesgo**: cualquiera con el HTML puede extraerla. No compartas ese archivo.

Para volver al modo manual: opción `4` (quitar key embebida).

### 3.3 Copiar prompt (sin key)

En el panel IA, pulsa **Copiar prompt**. Se copia:

```text
<tu instrucción>

---
CONTEXTO DEL DIAGNOSTICO (PC Diagnostics):
<contenido del alcance elegido>
```

Pégalo en Gemini, ChatGPT u otra IA. Así no se envía nada automáticamente ni se necesita API key.

---

## 4. Alcances de envío

| Alcance | Contenido |
|---|---|
| **Solo alertas + recomendaciones** | Resumen, alertas y recomendaciones. Recomendado: es lo más útil y contiene menos datos personales. |
| **Resumen ejecutivo + alertas** | Resumen, alertas y recomendaciones. |
| **Sección específica** | Una sección del reporte (Sistema, Seguridad, Hardware, Red, etc.). |
| **Reporte completo** | Todas las secciones; se recorta si supera ~120 000 caracteres. |
| **Texto personalizado** | Lo que pegues manualmente. |

El contenido se arma desde el DOM visible, por lo que:

- Respeta el toggle de privacidad.
- Incluye tablas convertidas a Markdown.
- Incluye bloques de código de las secciones.

---

## 5. Modelo

- Default: `gemini-3.5-flash-lite`.
- Editable en el panel IA y en el menú del `.bat`.
- Si el modelo no existe en tu cuenta/región, la API devolverá un error 404/400. Cambia el campo **Modelo** por uno disponible (por ejemplo, un modelo `gemini-*` habilitado en tu proyecto).

Endpoints usados:

```text
https://generativelanguage.googleapis.com/v1beta/models/<modelo>:generateContent?key=<API_KEY>
```

Payload aproximado:

```json
{
  "contents": [
    {
      "role": "user",
      "parts": [{ "text": "<prompt + contexto>" }]
    }
  ],
  "generationConfig": {
    "temperature": 0.2,
    "maxOutputTokens": 4096
  }
}
```

---

## 6. Privacidad y datos

### Qué se envía

Solo el texto del alcance elegido, más tu instrucción. No se envían archivos, rutas completas del sistema fuera del reporte, ni la key a ningún otro sitio.

### Qué NO se envía automáticamente

- Nada, hasta que pulses **Enviar a Gemini**.
- La key no se incluye en el prompt.
- No se envían datos de otros usuarios ni archivos arbitrarios.

### Enmascarado

Antes de enviar, el reporte puede estar mostrando valores enmascarados (seriales, claves). El prompt usa ese texto visible. Si activas “Privacidad: OFF”, el texto enviado incluirá los valores reales. **Revisa el estado del toggle antes de enviar.**

### Buenas prácticas

- Usa “Solo alertas + recomendaciones” para minimizar datos.
- No embebas la key en HTML que vayas a compartir.
- Revisa el prompt antes de enviarlo.
- Si trabajas con datos confidenciales, usa “Copiar prompt” y un entorno aprobado.

---

## 7. Flujo de la llamada

```text
Usuario pulsa "Enviar a Gemini"
  │
  ├─ Verifica IA habilitada
  ├─ Obtiene/valida la API key
  ├─ Resuelve el modelo
  ├─ Construye el prompt (instrucción + contexto)
  ├─ POST a generateContent
  ├─ Si error HTTP: muestra mensaje
  ├─ Extrae candidates[0].content.parts[].text
  ├─ Renderiza Markdown escapado
  └─ Muestra la respuesta / permite copiarla
```

---

## 8. Errores comunes

| Error | Causa probable | Solución |
|---|---|---|
| “falta la API key” | No se ingresó key y no está embebida. | Pegar la key o usar “Copiar prompt”. |
| `HTTP 400` | Modelo inválido, payload inválido o key mal formada. | Revisar modelo/key. |
| `HTTP 403` | Key sin permisos, API deshabilitada o restricciones. | Revisar el proyecto de Google Cloud/AI Studio. |
| `HTTP 404` | Modelo inexistente en la versión/región. | Cambiar el modelo. |
| `HTTP 429` | Cuota excedida. | Esperar, revisar cuota o usar otra key. |
| Error de red/CORS | Proxy, firewall, extensión o bloqueo del navegador. | Usar “Copiar prompt” o revisar la red. |
| Respuesta vacía | Filtro de seguridad o respuesta sin texto. | Reformular la pregunta; revisar el JSON devuelto. |
| Markdown raro | Respuesta con formato no estándar. | Usar “Copiar respuesta” y revisar el texto original. |

---

## 9. Límites y consideraciones

- La calidad del análisis depende del contexto enviado y del modelo.
- La IA puede equivocarse: **valida siempre** los comandos antes de ejecutarlos.
- El reporte completo puede ser grande; se recorta para evitar payloads excesivos.
- La respuesta se limita a `maxOutputTokens: 4096`.
- No hay streaming: la respuesta aparece completa al recibirse.
- La integración asume que el navegador puede acceder a `generativelanguage.googleapis.com`.

---

## 10. Seguridad de la key

- No se guarda en `src/` ni en el `.bat`.
- No se lee de `.env`.
- En modo manual, vive en el campo del formulario y, opcionalmente, en `localStorage`.
- En modo embebido, queda dentro del HTML generado.
- Si usas un equipo compartido, no marques “Recordar key”.
- Si compartes un reporte, verifica que no tenga key embebida.

---

## 11. Alternativa: usar otra IA

El botón **Copiar prompt** genera un texto autosuficiente. Puedes pegarlo en:

- Gemini (web).
- ChatGPT.
- Claude.
- Copilot.
- Un modelo local (Ollama, LM Studio, etc.).

Esto es útil si:

- No tienes API key.
- Tu organización bloquea la API.
- Prefieres no enviar datos desde el navegador.
- Quieres usar un modelo distinto.
