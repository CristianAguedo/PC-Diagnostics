# Manual de uso

Guía completa para ejecutar PC Diagnostics, elegir perfiles, generar el reporte e interpretar los resultados.

---

## 1. Antes de empezar

### Requisitos

- Windows 10/11 (PowerShell 5.1+).
- Permisos de **Administrador**.
- Espacio libre mínimo para el reporte (normalmente < 5 MB).
- Opcional: conexión a internet solo si vas a usar la IA.

### Recomendaciones

- Cierra el reporte anterior antes de generar uno nuevo.
- Si el equipo está muy lento, usa el perfil **Rápido** primero.
- Para auditoría de seguridad, usa **Solo seguridad** o **Completo**.
- Si sospechas un problema de red, no desactives el módulo de red.

---

## 2. Ejecución

### 2.1 Método recomendado

1. Localiza `PC_Diagnostics.bat`.
2. Clic derecho → **Ejecutar como administrador**.
3. Acepta el control de cuentas de usuario (UAC).
4. Se abre la consola con el banner y el menú principal.

Si el archivo no está firmado, Windows puede mostrar advertencias de SmartScreen. Verifica el origen antes de ejecutarlo.

### 2.2 Qué hace el lanzador

El `.bat`:

1. Verifica que tengas permisos elevados.
2. Activa UTF-8 (`chcp 65001`).
3. Extrae el bloque PowerShell embebido a un archivo temporal.
4. Ejecuta ese script con PowerShell.
5. Al terminar, limpia el temporal.

No necesitas extraer nada manualmente.

---

## 3. Menú principal

```text
  1. Iniciar diagnostico (perfil actual)
  2. Perfil: Completo (recomendado)
  3. Perfil: Rapido
  4. Perfil: Solo red
  5. Perfil: Solo seguridad
  6. Perfil: Solo hardware
  7. Personalizar modulos (activar/desactivar)
  8. Configurar ping / estabilidad
  9. Opciones de salida
 10. Configurar IA (Gemini)
  0. Salir
```

- Enter sin escribir nada equivale a **1** (iniciar con el perfil actual).
- Los perfiles `2`–`6` aplican la configuración y preguntan **“Iniciar ahora con este perfil? [S/n]”**. Enter = iniciar.
- `7`, `8`, `9` y `10` abren submenús y vuelven al menú principal.

### Resumen de configuración

Antes del menú se muestra:

- Perfil actual y cantidad de módulos activos.
- Si se abrirá el HTML y si se exportarán JSON/MD.
- Estado de la IA y modelo.
- Configuración de ping y objetivos.
- Módulos omitidos.

---

## 4. Perfiles

### Completo (recomendado)

Ejecuta los 15 módulos, ping con 30 paquetes por objetivo, eventos de 24 h y análisis profundo. Es el perfil por defecto.

### Rápido

Ejecuta todos los módulos **excepto** `programs`, `persistence` y `events`. Usa 10 paquetes de ping, 12 h de eventos y menor profundidad. Ideal para un primer vistazo.

### Solo red

Activa únicamente `network` y `ports`. Ping con 30 paquetes. Ideal para diagnosticar cortes, latencia, Wi-Fi o DNS.

### Solo seguridad

Activa `system`, `security`, `telemetry`, `accounts`, `events` y `persistence`. Desactiva el ping. Ideal para auditoría de hardening.

### Solo hardware

Activa `system`, `hardware`, `drivers`, `storage` y `power`. Desactiva el ping. Ideal para discos, temperatura, batería y drivers.

### Personalizado

Se activa al tocar el menú **7**. Permite prender/apagar módulos uno por uno.

---

## 5. Personalizar módulos (opción 7)

```text
  1. [X] Sistema, BIOS y sensores termicos
  2. [X] Licencias y activacion
  ...
  A = Activar todos
  N = Desactivar todos
  0 = Volver
```

- Escribe el **número** para alternar (`[X]` activo / `[ ]` inactivo).
- `A` activa todos; `N` desactiva todos.
- Al cambiar cualquier módulo, el perfil pasa a **Personalizado**.
- Si desactivas el módulo de red, el ping se desactiva automáticamente para mantener coherencia.

> Si no hay ningún módulo activo, el programa avisa y no ejecuta nada.

---

## 6. Configurar ping / estabilidad (opción 8)

```text
  1. Activar/Desactivar ping
  2. Paquetes por objetivo (5-200)
  3. Timeout por ping ms (200-5000)
  4. Intervalo entre pings ms (0-2000)
  5. Objetivos (separados por coma)
  6. Preset rapido (10 paquetes, 200ms)
  7. Preset normal (30 paquetes, 350ms)
  8. Preset exhaustivo (60 paquetes, 350ms)
  0. Volver
```

- Por defecto los objetivos son **gateway local** + **1.1.1.1**.
- Puedes agregar `8.8.8.8`, un servidor interno, etc.
- La duración aproximada se muestra en el resumen de configuración.
- La prueba calcula: enviados, pérdida %, mínimo, promedio, máximo y jitter.

### Cómo interpretar el ping

| Resultado | Significado |
|---|---|
| `Estable` | Sin pérdida significativa y jitter bajo. |
| `Fluctuacion menor` | Pérdida leve o jitter moderado; puede notarse en videollamadas/juegos. |
| `Inestable / Perdida` | Pérdida ≥ 5 % o jitter ≥ 30 ms; revisar cable/Wi-Fi/router/ISP. |
| `Inalcanzable / Timeout` | No hay respuesta; posible bloqueo ICMP, gateway caído o falta de red. |

---

## 7. Opciones de salida (opción 9)

```text
  1. Abrir HTML al finalizar
  2. Exportar JSON junto al HTML
  3. Exportar Markdown junto al HTML
  4. Carpeta de salida
  0. Volver
```

- **Abrir HTML**: si está activo, el reporte se abre automáticamente al terminar.
- **JSON**: estructura de datos para automatización/integración.
- **Markdown**: resumen legible para tickets o documentación.
- **Carpeta de salida**: por defecto el Escritorio. Si indicas una ruta, debe existir.
- Enter vacío en la ruta vuelve al Escritorio automático.

Los nombres incluyen fecha y hora:

```text
PC_Diagnostics_AAAA-MM-DD_HH-mm.html
PC_Diagnostics_AAAA-MM-DD_HH-mm.json
PC_Diagnostics_AAAA-MM-DD_HH-mm.md
```

---

## 8. Configurar IA (opción 10)

```text
  1. IA habilitada en reporte (Si/No)
  2. Modelo Gemini
  3. Ingresar API key para embeber en ESTE reporte (uso personal)
  4. Quitar key embebida
  0. Volver
```

### Modo por defecto: key manual

La opción recomendada es dejar la IA **habilitada** pero **sin key embebida**. El panel IA del HTML pedirá la key cuando la necesites.

### Embeber la key (uso personal)

Si eliges la opción `3`, la key se incrusta **solo en el HTML de esa ejecución**. Ten en cuenta:

- Queda dentro del archivo HTML generado.
- No se guarda en `src/` ni en el `.bat`.
- **No compartas ese HTML** si contiene la key.
- La opción `4` la elimina para volver al modo manual.

> La herramienta **no** lee automáticamente ningún `.env`.

Más detalle en [IA_GEMINI.md](IA_GEMINI.md).

---

## 9. Durante el diagnóstico

La consola muestra:

```text
[03/15] [..] Seguridad y vulnerabilidades
       - Comprobando Microsoft Defender...
       - Revisando exclusiones de Defender...
[03/15] [OK] Seguridad y vulnerabilidades (2.1s) - 42 controles
```

- `[..]` módulo en curso.
- Los subpasos se limpian al terminar el módulo.
- `[OK]`, `[!!]` (advertencia), `[XX]` (fallo) y `[--]` (omitido).
- El tiempo entre paréntesis es la duración del módulo.

Si un módulo falla, se registra una alerta y el diagnóstico continúa con los demás.

---

## 10. Resultado y menú post-ejecución

Al finalizar verás la ruta del HTML, el score, el resumen de alertas y el tiempo total. Luego:

```text
  1. Abrir reporte HTML
  2. Abrir carpeta del reporte
  3. Exportar JSON ahora
  4. Exportar Markdown ahora
  5. Ejecutar otro diagnostico (volver al menu)
  0. Salir
```

- `1` abre el HTML en el navegador predeterminado.
- `2` abre el Explorador con el archivo seleccionado.
- `3`/`4` generan el JSON/MD aunque no los hayas habilitado antes.
- `5` vuelve al menú principal **sin cerrar la ventana**; se resetea el estado y se genera un nuevo timestamp.
- `0` o Enter sale.

Así se evita que la ventana se cierre antes de que puedas leer o exportar.

---

## 11. Cómo leer el reporte HTML

### Encabezado

- Equipo, usuario, fecha, duración, gateway y perfil.
- Score de salud y etiqueta.
- KPIs: alertas HIGH/MEDIUM/LOW, temperatura, RAM, red, batería, etc.
- Botones: tema, privacidad, expandir/colapsar, buscar, solo problemas, exportar.

### Navegación

La barra lateral agrupa las secciones y resalta la sección visible (scrollspy). En pantallas angostas se convierte en una barra superior.

### Secciones

Cada sección tiene:

- Título, icono y contador.
- Chevron para colapsar/expandir.
- Botones **Copiar MD** y **Copiar JSON**.
- Tablas con badges de estado.
- Botones de acción para copiar comandos sugeridos.

### Alertas y recomendaciones

- **Alertas**: severidad, categoría, detalle y comando sugerido.
- **Recomendaciones**: prioridad, área, problema, acción y comando.

Los badges usan color: rojo (alto/crítico), ámbar (medio), verde (ok/bajo).

### Buscador y filtros

- **Buscar**: filtra filas de todas las tablas por texto.
- **Solo problemas**: muestra únicamente filas con palabras clave de riesgo (`error`, `deshabilitado`, `vulnerable`, `critical`, etc.).
- **Expandir todo / Colapsar todo**.

### Privacidad

El botón **Privacidad: ON/OFF** alterna los valores enmascarados (seriales, claves). Los botones “Copiar” de esos campos permiten copiar el valor completo de forma explícita.

### Exportar

- **Copiar todo (MD/JSON)**.
- **Descargar JSON/MD**.
- Estas acciones usan los datos visibles/filtrados según corresponda.

Más detalle en [REPORTE_HTML.md](REPORTE_HTML.md).

---

## 12. Uso del panel IA

1. Pulsa el botón flotante **IA**.
2. Pega tu API key de Gemini (si no está embebida).
3. Elige qué enviar:
   - Solo alertas + recomendaciones (recomendado).
   - Resumen ejecutivo + alertas.
   - Una sección específica.
   - Reporte completo.
   - Texto personalizado.
4. Ajusta la instrucción/pregunta.
5. Pulsa **Enviar a Gemini** o **Copiar prompt**.
6. La respuesta aparece formateada en Markdown.
7. Puedes **Ampliar respuesta**, copiarla o limpiarla.

La key se puede recordar en el navegador con la casilla correspondiente. Si no quieres enviar nada, usa **Copiar prompt** y pégalo manualmente en Gemini, ChatGPT u otra IA.

---

## 13. Buenas prácticas

- Ejecuta el diagnóstico con el equipo en el estado habitual (no recién reiniciado si el problema es intermitente).
- Para problemas de red, repite la prueba en distintos momentos.
- No ejecutes comandos de “corrección” sin entender su impacto.
- Guarda el JSON si necesitas comparar entre fechas.
- Revisa la sección de eventos y crashes si hay reinicios.
- Usa el perfil **Completo** antes de compartir un diagnóstico con soporte.

---

## 14. Preguntas rápidas

**¿Puedo cancelar?** Sí, con `Ctrl+C` en la consola.

**¿Puedo ejecutarlo dos veces seguidas?** Sí, con la opción `5` del menú post-ejecución o volviendo a ejecutar el `.bat`.

**¿Dónde quedó el reporte?** En el Escritorio, salvo que hayas configurado otra carpeta. La ruta exacta se muestra en consola.

**¿Puedo mover el HTML?** Sí, es autocontenido. El panel IA necesita internet si lo usas.

**¿Por qué faltan datos?** Puede ser hardware sin sensores, driver ausente, edición de Windows o falta de permisos.

Para más casos, consulta [SOLUCION_PROBLEMAS.md](SOLUCION_PROBLEMAS.md).
