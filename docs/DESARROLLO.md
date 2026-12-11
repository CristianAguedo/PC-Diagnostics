# Desarrollo

Guía para mantener, extender y validar PC Diagnostics.

---

## 1. Entorno

- Windows 10/11 con PowerShell 5.1+.
- Editor de texto (VS Code recomendado).
- No se necesitan SDKs, Node, Python ni compiladores.
- Para probar el reporte, un navegador moderno.

---

## 2. Flujo de trabajo

```text
Editar src/  →  run-dev.ps1 (probar)  →  build.ps1 (empaquetar)  →  probar dist/PC_Diagnostics.bat
```

### Ejecutar desde fuente

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run-dev.ps1
```

`run-dev.ps1` concatena los archivos en un `.ps1` temporal y lo ejecuta. Los errores se ven en consola.

### Generar el distribuible

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1
```

Salida: `dist/PC_Diagnostics.bat`.

> Importante: el `.bat` se genera por concatenación. No edites `dist/` a mano: se sobrescribe.

---

## 3. Agregar un módulo

### Paso 1: crear el archivo

Crea `src/modules/16-mi-modulo.ps1`:

```powershell
function Invoke-Module-MiModulo {
    Write-SubStep "Consultando datos de mi modulo..."

    $rows = @()
    try {
        # ... lógica de solo lectura ...
        $rows += [PSCustomObject]@{
            Item  = 'Ejemplo'
            Valor = 'OK'
        }
    } catch {
        return [pscustomobject]@{ Status='WARN'; Warning=$true; Note=$_.Exception.Message }
    }

    $script:MiModuloRows = $rows

    if (<condicion-de-problema>) {
        Add-Alert 'MEDIUM' 'MiArea' 'Descripción del problema.' 'comando-sugerido'
        Add-Rec 'OPTIMIZE' 'MiArea' 'Problema detectado' 'Acción recomendada.' 'comando-sugerido'
    }

    return [pscustomobject]@{ Status='OK'; Warning=$false; Note="$($rows.Count) elementos" }
}
```

### Paso 2: registrar el módulo

En `src/core/10-config.ps1`, agrega a `$script:Modules`:

```powershell
[pscustomobject]@{ Id='mimodulo'; Name='Mi modulo'; Area='MiArea'; Enabled=$true; Time='rapido' }
```

### Paso 3: agregar al orquestador

En `src/core/90-main.ps1`, dentro del `switch ($mod.Id)`:

```powershell
'mimodulo' { $result = Invoke-Step -Index $index -Total $total -Name $name -Action { Invoke-Module-MiModulo } }
```

### Paso 4: agregar al build

En `build.ps1` y `run-dev.ps1`, agrega la ruta:

```powershell
'src\modules\16-mi-modulo.ps1',
```

antes de `src/core/80-scoring.ps1`.

### Paso 5: inicializar el estado (si aplica)

En `src/core/60-init.ps1` y en el reset de `src/core/90-main.ps1`:

```powershell
$script:MiModuloRows = @()
```

### Paso 6: mostrar en el reporte

En `src/report/20-html.ps1`:

1. Agrega la variable HTML:

```powershell
$miModuloHtml = Render-Table $script:MiModuloRows @('Item','Valor') 'Sin datos.'
```

2. Agrega la sección en el HTML:

```html
<section class="section" id="sec-mimodulo">
  <div class="sec-hdr" onclick="toggleSection('sec-mimodulo')">
    <div class="sec-title-wrap">
      <span class="chev" id="chev-sec-mimodulo">&#9660;</span>
      <div class="sec-icon">$($ico.info)</div>
      <h2>Mi modulo</h2>
      <span class="sec-count">$($script:MiModuloRows.Count)</span>
    </div>
    <div class="sec-actions">
      <button class="copy-btn" onclick="event.stopPropagation();copySection('sec-mimodulo')">Copiar</button>
    </div>
  </div>
  <div class="sec-body" id="body-sec-mimodulo">
    $miModuloHtml
  </div>
</section>
```

3. Agrega el enlace en la navegación:

```html
<a href="#sec-mimodulo">$($ico.info) Mi modulo</a>
```

4. Si quieres incluirlo en JSON/Markdown, actualiza `src/report/10-export.ps1`.

### Paso 7: probar

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run-dev.ps1
```

Verifica:

- El módulo aparece en el menú y en el reporte.
- El estado (`OK`/`WARN`/`FAIL`) es correcto.
- Las alertas y recomendaciones se muestran.
- No rompe otros módulos.

---

## 4. Convenciones

### Nombres

- Funciones de módulo: `Invoke-Module-<Nombre>`.
- Variables de estado: `$script:<Nombre>Rows`.
- Archivos: `NN-nombre.ps1` (dos dígitos).

### Salida de módulo

Siempre devolver:

```powershell
[pscustomobject]@{ Status='OK'|'WARN'|'FAIL'|'SKIP'; Warning=[bool]; Note='texto corto' }
```

### Manejo de errores

- Usa `try/catch` para consultas que pueden fallar (WMI, cmdlets opcionales).
- No lances excepciones si un dato no está disponible: devuelve `N/A` o lista vacía.
- `Invoke-Step` ya captura excepciones y registra una alerta, pero es mejor degradar con gracia.

### Solo lectura

No ejecutes acciones correctivas. Solo `Add-Alert`/`Add-Rec` con comandos sugeridos.

### Rendimiento

- Evita recorrer el disco completo.
- Limita listas (por ejemplo, `Select-Object -First N`).
- Reutiliza `$script:ProcMap` en lugar de volver a consultar procesos.

### Texto

- Usa español sin acentos en el código si quieres minimizar riesgos de encoding, aunque el build ya maneja UTF-8 con BOM.
- Mantén las notas cortas (`Note`).

---

## 5. Funciones útiles

| Función | Uso |
|---|---|
| `Esc "texto"` | Escapa HTML. |
| `Mask-Secret $val $keepLast` | Enmascara un valor. |
| `Make-SecretHtml $raw $masked` | Genera el span con toggle/copiar. |
| `Add-Alert $sev $cat $det $fix` | Agrega alerta. |
| `Add-Rec $prio $area $issue $action $fix` | Agrega recomendación. |
| `Render-Table $data $props $empty $actions` | Genera tabla HTML. |
| `Write-SubStep "texto"` | Progreso en consola. |
| `Write-SubStepWarn "texto"` | Progreso con advertencia. |
| `Short-Text $s $max` | Trunca texto. |
| `Get-Prop $obj 'Name' $default` | Acceso seguro a propiedades. |

---

## 6. Modificar el reporte HTML

El HTML se construye en `src/report/20-html.ps1` con tres here-strings:

- Estructura inicial y CSS.
- Cuerpo y secciones.
- Script JavaScript.

### Agregar CSS

Dentro del bloque `<style>`, junto a los estilos existentes.

### Agregar JS

Dentro del bloque `<script>`. Respeta las reglas de here-strings (siguiente sección).

### Agregar iconos

Los iconos están en `$ico` (SVG inline). Reutiliza los existentes o agrega uno.

---

## 7. Here-strings de PowerShell (¡trampas!)

El HTML se genera con un here-string **expandible**:

```powershell
$html += @"
  ... HTML ...
"@
```

PowerShell expande `$variables` y trata la **comilla invertida** (`` ` ``) como carácter de escape.

### Problemas comunes

#### Backticks en JavaScript

Si escribes literales de Markdown con triple backtick:

```javascript
parts.push('```');   // ❌ PowerShell lo corrompe
```

Solución: usa escapes Unicode.

```javascript
parts.push('\u0060\u0060\u0060');   // ✅
```

O usa `String.fromCharCode(96)`.

#### `$1` / `$2` en reemplazos de regex

```javascript
x.replace(/.../g, '<b>$1</b>');   // ❌ '$1' se expande a vacío
```

Solución: usa un callback.

```javascript
x.replace(/.../g, function(_, a) { return '<b>' + a + '</b>'; });   // ✅
```

#### `$` en otros contextos

- `$` al final de una regex (`/\s+$/`) normalmente sobrevive, pero evita confiar en ello.
- `$()` se interpreta como subexpresión de PowerShell.
- `$var` se expande si existe.

#### Backticks en PowerShell intencionales

Dentro de `$(...)` puedes usar `` `r `` y `` `n `` para CR/LF. Es válido, pero documenta el motivo.

### Regla práctica

En el bloque JS del here-string:

- No escribas backticks literales.
- No uses `$` seguido de letra/número/paréntesis, salvo interpolación intencional.
- Valida siempre con el parser y con `node --check` (ver siguiente sección).

---

## 8. Validaciones recomendadas

### 8.1 Parseo de PowerShell

```powershell
$raw = Get-Content -LiteralPath .\dist\PC_Diagnostics.bat -Raw -Encoding UTF8
$marker = '###PS_' + 'START###'
$ps = $raw.Split([string[]]@($marker), 2, [StringSplitOptions]::None)[1]
$tokens = $null; $errors = $null
[void][System.Management.Automation.Language.Parser]::ParseInput($ps, [ref]$tokens, [ref]$errors)
"Errores: $($errors.Count)"
$errors | Select-Object -First 5 | ForEach-Object {
    "Línea $($_.Extent.StartLineNumber): $($_.Message)"
}
```

Debe dar `0`.

### 8.2 Sintaxis del JavaScript renderizado

El JS del reporte debe validarse **después** de la expansión del here-string. Un truco:

1. Extrae el cuerpo del here-string que contiene `<script>`.
2. Guárdalo en un `.ps1` que asigne `$x = @" ... "@`.
3. Escribe `$x` a un archivo.
4. Extrae el contenido entre `<script>` y `</script>`.
5. Ejecuta `node --check archivo.js`.

Esto detecta backticks/`$` que rompieron el JS.

### 8.3 Render de Markdown

Prueba `renderMarkdown` con:

- Títulos, listas anidadas, tablas.
- Bloques de código con comandos.
- Negritas, cursivas, enlaces.
- Texto con backticks sueltos.

---

## 9. Build y artefacto

`build.ps1` concatena en este orden:

```text
header.bat
core/00, 10, 20, 30, 40, 50, 60
modules/01..15
core/80
report/10, 20
core/90, 99
```

Si agregas archivos, actualiza **ambos** scripts (`build.ps1` y `run-dev.ps1`).

El `.bat` final:

- No debe contener secretos.
- Debe tener el marcador `###PS_START###`.
- Debe ejecutarse como admin.
- Debe escribir el temporal con BOM UTF-8.

---

## 10. Checklist antes de publicar

- [ ] `build.ps1` termina sin errores.
- [ ] Parseo PowerShell: 0 errores.
- [ ] JS renderizado: `node --check` OK.
- [ ] `run-dev.ps1` ejecuta el menú.
- [ ] El reporte se abre y navega.
- [ ] Tema claro/oscuro funciona.
- [ ] Privacidad ON/OFF funciona.
- [ ] Búsqueda y “solo problemas” funcionan.
- [ ] Copiar/exportar funciona.
- [ ] Panel IA abre/cierra y “Copiar prompt” funciona.
- [ ] No hay backticks ni `$1` corruptos en el HTML generado.
- [ ] No hay API keys en `src/` ni en `dist/`.
- [ ] Los módulos nuevos están registrados en config, main y build.
