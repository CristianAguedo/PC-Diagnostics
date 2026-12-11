# Configuración

Referencia de todas las opciones de PC Diagnostics, sus valores por defecto y cómo cambiarlas desde el menú o el código fuente.

---

## 1. Dónde se define

La configuración vive en `src/core/10-config.ps1`:

```powershell
$script:Config = [ordered]@{
    ProfileName   = 'Completo'
    OpenHtml      = $true
    ExportJson    = $false
    ExportMd      = $false
    OutputFolder  = ''
    PingEnabled   = $true
    PingTargets   = @()
    PingCount     = 30
    PingTimeoutMs = 1000
    PingDelayMs   = 350
    EventHours    = 24
    Deep          = $true
    AiEnabled     = $true
    AiProvider    = 'gemini'
    AiModel       = 'gemini-3.5-flash-lite'
    AiApiKey      = ''
    AiEmbedKey    = $false
}
```

Puedes cambiar los valores por defecto editando ese archivo y recompilando (`build.ps1`), o cambiarlos en tiempo de ejecución desde el menú.

---

## 2. Opciones generales

| Clave | Tipo | Default | Descripción |
|---|---|---|---|
| `ProfileName` | string | `Completo` | Perfil activo mostrado en el reporte. |
| `OpenHtml` | bool | `$true` | Abrir el HTML automáticamente al terminar. |
| `ExportJson` | bool | `$false` | Generar JSON junto al HTML. |
| `ExportMd` | bool | `$false` | Generar Markdown junto al HTML. |
| `OutputFolder` | string | `''` | Carpeta de salida. Vacío = Escritorio automático. |
| `Deep` | bool | `$true` | Análisis profundo (usado por perfiles). |
| `EventHours` | int | `24` | Ventana de eventos críticos/error. |

### Resolución de la carpeta de salida

Si `OutputFolder` está vacío o no existe, se prueba en orden:

1. Escritorio del usuario.
2. `%USERPROFILE%\OneDrive\Desktop`.
3. `%USERPROFILE%\Desktop`.
4. `%USERPROFILE%`.
5. `%TEMP%`.

---

## 3. Ping / estabilidad

| Clave | Tipo | Default | Rango / notas |
|---|---|---|---|
| `PingEnabled` | bool | `$true` | Activa la prueba de estabilidad. |
| `PingTargets` | array | gateway + `1.1.1.1` | Objetivos separados por coma. |
| `PingCount` | int | `30` | 5–200 paquetes por objetivo. |
| `PingTimeoutMs` | int | `1000` | 200–5000 ms. |
| `PingDelayMs` | int | `350` | 0–2000 ms entre paquetes. |

### Presets del menú

| Preset | Paquetes | Intervalo | Timeout |
|---|---|---|---|
| Rápido | 10 | 200 ms | 1000 ms |
| Normal | 30 | 350 ms | 1000 ms |
| Exhaustivo | 60 | 350 ms | 1000 ms |

### Duración aproximada

```text
duración ≈ objetivos × paquetes × (timeout_promedio + intervalo)
```

El resumen de configuración muestra una estimación. Si el ping está desactivado, el módulo de red omite esa parte.

---

## 4. Perfiles

Los perfiles se aplican con `Set-Profile` en `src/core/40-menu.ps1`.

### Completo

- Todos los módulos activos.
- Ping: 30 paquetes, 350 ms.
- Eventos: 24 h.
- `Deep = $true`.

### Rápido

- Desactiva `programs`, `persistence` y `events`.
- Ping: 10 paquetes, 200 ms.
- Eventos: 12 h.
- `Deep = $false`.

### Solo red

- Solo `network` y `ports`.
- Ping: 30 paquetes.
- `PingEnabled = $true`.

### Solo seguridad

- `system`, `security`, `telemetry`, `accounts`, `events`, `persistence`.
- `PingEnabled = $false`.

### Solo hardware

- `system`, `hardware`, `drivers`, `storage`, `power`.
- `PingEnabled = $false`.

### Personalizado

Se activa al alternar módulos manualmente (opción 7). No cambia ping ni salida.

---

## 5. Módulos

La lista se define en `10-config.ps1`:

```powershell
[pscustomobject]@{
    Id      = 'system'
    Name    = 'Sistema, BIOS y sensores termicos'
    Area    = 'Sistema'
    Enabled = $true
    Time    = 'rapido'
}
```

| Campo | Uso |
|---|---|
| `Id` | Identificador interno; se usa en el `switch` de `90-main.ps1`. |
| `Name` | Nombre visible en menú y reporte. |
| `Area` | Agrupación lógica. |
| `Enabled` | Activo/inactivo. |
| `Time` | Etiqueta orientativa (`rapido`, `medio`, `variable`). |

### Reglas

- Si desactivas `network`, el ping se fuerza a `$false`.
- Si no hay módulos activos, no se ejecuta el diagnóstico.
- El orden de la lista es el orden de ejecución.

Ver [MODULOS.md](MODULOS.md) para el detalle de cada uno.

---

## 6. Salida

### Archivos

```text
<OutputFolder>\PC_Diagnostics_<yyyy-MM-dd_HH-mm>.html
<OutputFolder>\PC_Diagnostics_<yyyy-MM-dd_HH-mm>.json
<OutputFolder>\PC_Diagnostics_<yyyy-MM-dd_HH-mm>.md
```

### Formatos

- **HTML**: reporte interactivo completo (siempre se genera).
- **JSON**: estructura de datos con metadatos, alertas, recomendaciones, sistema, temperatura, seguridad, red, almacenamiento y eventos.
- **Markdown**: resumen con metadatos, alertas y recomendaciones.

### Exportación posterior

El menú post-ejecución permite generar JSON/MD aunque no estuvieran habilitados, sin volver a escanear.

---

## 7. IA (Gemini)

| Clave | Tipo | Default | Descripción |
|---|---|---|---|
| `AiEnabled` | bool | `$true` | Muestra/oculta el panel IA en el HTML. |
| `AiProvider` | string | `gemini` | Proveedor previsto. |
| `AiModel` | string | `gemini-3.5-flash-lite` | Modelo usado por defecto. |
| `AiApiKey` | string | `''` | Key en memoria (nunca por defecto). |
| `AiEmbedKey` | bool | `$false` | Incrustar la key en el HTML generado. |

### Comportamiento por defecto

- La IA está **habilitada** en el reporte.
- La key **no** está cargada.
- El panel IA pide la key manualmente.
- No se lee ningún `.env`.
- No se escribe la key en `src/` ni en el `.bat`.

### Opción “embeber key”

Desde el menú `10. Configurar IA`:

1. Se pide la key.
2. Se guarda solo en memoria durante la ejecución.
3. Se inserta en el HTML generado (con escape correcto).
4. Se puede quitar con la opción `4`.

Riesgo: cualquiera con acceso al HTML puede ver/extraer la key. Úsalo solo en un equipo de confianza y no compartas ese archivo.

### Recomendaciones

- Prefiere una key con restricciones de API/cuota.
- Rota la key si compartiste un HTML con key embebida.
- Si no quieres usar API, usa **Copiar prompt**.

Más en [IA_GEMINI.md](IA_GEMINI.md).

---

## 8. Privacidad

No hay una opción global de “no enmascarar” en la configuración: el reporte siempre muestra valores enmascarados y el usuario decide revelarlos/copiarlos con el toggle o el botón de copiar.

Los campos enmascarados incluyen:

- Serial de placa base y del sistema.
- Claves de producto Windows/Office.
- Cualquier valor creado con `Make-SecretHtml`.

---

## 9. Cambiar defaults y recompilar

1. Edita `src/core/10-config.ps1`.
2. Ejecuta:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1
```

3. Verifica que el build termine sin errores.
4. Prueba el nuevo `dist/PC_Diagnostics.bat`.

> Si cambias la estructura de `$script:Config`, revisa también `Show-ConfigSummary`, los menús y `Build-HtmlReport`.

---

## 10. Persistencia

La configuración **no se guarda entre ejecuciones**. Cada vez que abres el `.bat` vuelve a los valores por defecto de `10-config.ps1`.

La única persistencia es:

- La key de IA en `localStorage` del navegador (si el usuario lo marca).
- El tema oscuro/claro del reporte en `localStorage`.
- Los archivos de reporte generados.

Si necesitas defaults distintos para un entorno, edita `10-config.ps1` y genera un build específico.
