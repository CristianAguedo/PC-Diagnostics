# Manual de uso

GuÃ­a completa para ejecutar PC Diagnostics, elegir perfiles, generar el reporte e interpretar los resultados.

---

## 1. Antes de empezar

### Requisitos

- Windows 10/11 (PowerShell 5.1+).
- Permisos de **Administrador**.
- Espacio libre mÃ­nimo para el reporte (normalmente < 5 MB).
- Opcional: conexiÃ³n a internet solo si vas a usar la IA.

### Recomendaciones

- Cierra el reporte anterior antes de generar uno nuevo.
- Si el equipo estÃ¡ muy lento, usa el perfil **RÃ¡pido** primero.
- Para auditorÃ­a de seguridad, usa **Solo seguridad** o **Completo**.
- Si sospechas un problema de red, no desactives el mÃ³dulo de red.

---

## 2. EjecuciÃ³n

### 2.1 MÃ©todo recomendado

1. Localiza `PC_Diagnostics.bat`.
2. Clic derecho â†’ **Ejecutar como administrador**.
3. Acepta el control de cuentas de usuario (UAC).
4. Se abre la consola con el banner y el menÃº principal.

Si el archivo no estÃ¡ firmado, Windows puede mostrar advertencias de SmartScreen. Verifica el origen antes de ejecutarlo.

### 2.2 QuÃ© hace el lanzador

El `.bat`:

1. Verifica que tengas permisos elevados.
2. Activa UTF-8 (`chcp 65001`).
3. Extrae el bloque PowerShell embebido a un archivo temporal.
4. Ejecuta ese script con PowerShell.
5. Al terminar, limpia el temporal.

No necesitas extraer nada manualmente.

---

## 3. MenÃº principal

```text
  1. Iniciar diagnostico (perfil actual)
  2. Perfil: Completo (recomendado)
  3. Perfil: Rapido
  4. Perfil: Solo red
  5. Perfil: Solo seguridad
  6. Perfil: Solo hardware
  7. Personalizar modulos (activar/desactivar). El menú muestra qué se incluirá/omitirá en el reporte antes de iniciar.
  8. Configurar ping / estabilidad
  9. Opciones de salida
 10. Configurar IA (Gemini)
 11. Interfaz: TUI / Clasica
  0. Salir
```

- Enter sin escribir nada equivale a **1** (iniciar con el perfil actual).
- Los perfiles `2`â€“`6` aplican la configuraciÃ³n y preguntan **â€œIniciar ahora con este perfil? [S/n]â€**. Enter = iniciar.
- `7`, `8`, `9` y `10` abren submenÃºs y vuelven al menÃº principal.

### Resumen de configuraciÃ³n

Antes del menÃº se muestra:

- Perfil actual y cantidad de mÃ³dulos activos.
- Si se abrirÃ¡ el HTML y si se exportarÃ¡n JSON/MD.
- Estado de la IA y modelo.
- ConfiguraciÃ³n de ping y objetivos.
- MÃ³dulos omitidos.

---

## 4. Perfiles

### Completo (recomendado)

Ejecuta los 15 mÃ³dulos, ping con 30 paquetes por objetivo, eventos de 24 h y anÃ¡lisis profundo. Es el perfil por defecto.

### RÃ¡pido

Ejecuta todos los mÃ³dulos **excepto** `programs`, `persistence` y `events`. Usa 10 paquetes de ping, 12 h de eventos y menor profundidad. Ideal para un primer vistazo.

### Solo red

Activa Ãºnicamente `network` y `ports`. Ping con 30 paquetes. Ideal para diagnosticar cortes, latencia, Wi-Fi o DNS.

### Solo seguridad

Activa `system`, `security`, `telemetry`, `accounts`, `events` y `persistence`. Desactiva el ping. Ideal para auditorÃ­a de hardening.

### Solo hardware

Activa `system`, `hardware`, `drivers`, `storage` y `power`. Desactiva el ping. Ideal para discos, temperatura, baterÃ­a y drivers.

### Personalizado

Se activa al tocar el menÃº **7**. Permite prender/apagar mÃ³dulos uno por uno.

---

## 5. Personalizar mÃ³dulos (opciÃ³n 7)

```text
  1. [X] Sistema, BIOS y sensores termicos
  2. [X] Licencias y activacion
  ...
  A = Activar todos
  N = Desactivar todos
  0 = Volver
```

- Escribe el **nÃºmero** para alternar (`[X]` activo / `[ ]` inactivo).
- `A` activa todos; `N` desactiva todos.
- Al cambiar cualquier mÃ³dulo, el perfil pasa a **Personalizado**.
- Si desactivas el mÃ³dulo de red, el ping se desactiva automÃ¡ticamente para mantener coherencia.

> Si no hay ningÃºn mÃ³dulo activo, el programa avisa y no ejecuta nada.

---

## 6. Configurar ping / estabilidad (opciÃ³n 8)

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
- La duraciÃ³n aproximada se muestra en el resumen de configuraciÃ³n.
- La prueba calcula: enviados, pÃ©rdida %, mÃ­nimo, promedio, mÃ¡ximo y jitter.

### CÃ³mo interpretar el ping

| Resultado | Significado |
|---|---|
| `Estable` | Sin pÃ©rdida significativa y jitter bajo. |
| `Fluctuacion menor` | PÃ©rdida leve o jitter moderado; puede notarse en videollamadas/juegos. |
| `Inestable / Perdida` | PÃ©rdida â‰¥ 5 % o jitter â‰¥ 30 ms; revisar cable/Wi-Fi/router/ISP. |
| `Inalcanzable / Timeout` | No hay respuesta; posible bloqueo ICMP, gateway caÃ­do o falta de red. |

---

## 7. Opciones de salida (opciÃ³n 9)

```text
  1. Abrir HTML al finalizar
  2. Exportar JSON junto al HTML
  3. Exportar Markdown junto al HTML
  4. Carpeta de salida
  0. Volver
```

- **Abrir HTML**: si estÃ¡ activo, el reporte se abre automÃ¡ticamente al terminar.
- **JSON**: estructura de datos para automatizaciÃ³n/integraciÃ³n.
- **Markdown**: resumen legible para tickets o documentaciÃ³n.
- **Carpeta de salida**: por defecto el Escritorio. Si indicas una ruta, debe existir.
- Enter vacÃ­o en la ruta vuelve al Escritorio automÃ¡tico.

Los nombres incluyen fecha y hora:

```text
PC_Diagnostics_AAAA-MM-DD_HH-mm.html
PC_Diagnostics_AAAA-MM-DD_HH-mm.json
PC_Diagnostics_AAAA-MM-DD_HH-mm.md
```

---

## 8. Configurar IA (opciÃ³n 10)

```text
  1. IA habilitada en reporte (Si/No)
  2. Modelo Gemini
  3. Ingresar API key para embeber en ESTE reporte (uso personal)
  4. Quitar key embebida
  0. Volver
```

### Modo por defecto: key manual

La opciÃ³n recomendada es dejar la IA **habilitada** pero **sin key embebida**. El panel IA del HTML pedirÃ¡ la key cuando la necesites.

### Embeber la key (uso personal)

Si eliges la opciÃ³n `3`, la key se incrusta **solo en el HTML de esa ejecuciÃ³n**. Ten en cuenta:

- Queda dentro del archivo HTML generado.
- No se guarda en `src/` ni en el `.bat`.
- **No compartas ese HTML** si contiene la key.
- La opciÃ³n `4` la elimina para volver al modo manual.

> La herramienta **no** lee automÃ¡ticamente ningÃºn `.env`.

MÃ¡s detalle en [IA_GEMINI.md](IA_GEMINI.md).

---

## 9. Durante el diagnÃ³stico

La consola muestra:

```text
[03/15] [..] Seguridad y vulnerabilidades
       - Comprobando Microsoft Defender...
       - Revisando exclusiones de Defender...
[03/15] [OK] Seguridad y vulnerabilidades (2.1s) - 42 controles
```

- `[..]` mÃ³dulo en curso.
- Los subpasos se limpian al terminar el mÃ³dulo.
- `[OK]`, `[!!]` (advertencia), `[XX]` (fallo) y `[--]` (omitido).
- El tiempo entre parÃ©ntesis es la duraciÃ³n del mÃ³dulo.

Si un mÃ³dulo falla, se registra una alerta y el diagnÃ³stico continÃºa con los demÃ¡s.

---

## 10. Resultado y menÃº post-ejecuciÃ³n

Al finalizar verÃ¡s la ruta del HTML, el score, el resumen de alertas y el tiempo total. Luego:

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
- `5` vuelve al menÃº principal **sin cerrar la ventana**; se resetea el estado y se genera un nuevo timestamp.
- `0` o Enter sale.

AsÃ­ se evita que la ventana se cierre antes de que puedas leer o exportar.

---

## 11. CÃ³mo leer el reporte HTML

### Encabezado

- Equipo, usuario, fecha, duraciÃ³n, gateway y perfil.
- Score de salud y etiqueta.
- KPIs: alertas HIGH/MEDIUM/LOW, temperatura, RAM, red, baterÃ­a, etc.
- Botones: tema, privacidad, expandir/colapsar, buscar, solo problemas, exportar.

### NavegaciÃ³n

La barra lateral agrupa las secciones y resalta la secciÃ³n visible (scrollspy). En pantallas angostas se convierte en una barra superior.

### Secciones

Cada secciÃ³n tiene:

- TÃ­tulo, icono y contador.
- Chevron para colapsar/expandir.
- Botones **Copiar MD** y **Copiar JSON**.
- Tablas con badges de estado.
- Botones de acciÃ³n para copiar comandos sugeridos.

### Alertas y recomendaciones

- **Alertas**: severidad, categorÃ­a, detalle y comando sugerido.
- **Recomendaciones**: prioridad, Ã¡rea, problema, acciÃ³n y comando.

Los badges usan color: rojo (alto/crÃ­tico), Ã¡mbar (medio), verde (ok/bajo).

### Buscador y filtros

- **Buscar**: filtra filas de todas las tablas por texto.
- **Solo problemas**: muestra Ãºnicamente filas con palabras clave de riesgo (`error`, `deshabilitado`, `vulnerable`, `critical`, etc.).
- **Expandir todo / Colapsar todo**.

### Privacidad

El botÃ³n **Privacidad: ON/OFF** alterna los valores enmascarados (seriales, claves). Los botones â€œCopiarâ€ de esos campos permiten copiar el valor completo de forma explÃ­cita.

### Exportar

- **Copiar todo (MD/JSON)**.
- **Descargar JSON/MD**.
- Estas acciones usan los datos visibles/filtrados segÃºn corresponda.

MÃ¡s detalle en [REPORTE_HTML.md](REPORTE_HTML.md).

---

## 12. Uso del panel IA

1. Pulsa el botÃ³n flotante **IA**.
2. Pega tu API key de Gemini (si no estÃ¡ embebida).
3. Elige quÃ© enviar:
   - Solo alertas + recomendaciones (recomendado).
   - Resumen ejecutivo + alertas.
   - Una secciÃ³n especÃ­fica.
   - Reporte completo.
   - Texto personalizado.
4. Ajusta la instrucciÃ³n/pregunta.
5. Pulsa **Enviar a Gemini** o **Copiar prompt**.
6. La respuesta aparece formateada en Markdown.
7. Puedes **Ampliar respuesta**, copiarla o limpiarla.

La key se puede recordar en el navegador con la casilla correspondiente. Si no quieres enviar nada, usa **Copiar prompt** y pÃ©galo manualmente en Gemini, ChatGPT u otra IA.

---

## 13. Buenas prÃ¡cticas

- Ejecuta el diagnÃ³stico con el equipo en el estado habitual (no reciÃ©n reiniciado si el problema es intermitente).
- Para problemas de red, repite la prueba en distintos momentos.
- No ejecutes comandos de â€œcorrecciÃ³nâ€ sin entender su impacto.
- Guarda el JSON si necesitas comparar entre fechas.
- Revisa la secciÃ³n de eventos y crashes si hay reinicios.
- Usa el perfil **Completo** antes de compartir un diagnÃ³stico con soporte.

---

## 14. Preguntas rÃ¡pidas

**Â¿Puedo cancelar?** SÃ­, con `Ctrl+C` en la consola.

**Â¿Puedo ejecutarlo dos veces seguidas?** SÃ­, con la opciÃ³n `5` del menÃº post-ejecuciÃ³n o volviendo a ejecutar el `.bat`.

**Â¿DÃ³nde quedÃ³ el reporte?** En el Escritorio, salvo que hayas configurado otra carpeta. La ruta exacta se muestra en consola.

**Â¿Puedo mover el HTML?** SÃ­, es autocontenido. El panel IA necesita internet si lo usas.

**Â¿Por quÃ© faltan datos?** Puede ser hardware sin sensores, driver ausente, ediciÃ³n de Windows o falta de permisos.

Para mÃ¡s casos, consulta [SOLUCION_PROBLEMAS.md](SOLUCION_PROBLEMAS.md).

