# Historial de cambios

Registro de hitos relevantes del proyecto. No pretende ser un changelog exhaustivo línea por línea.

---

## 2.0 — Documentación y consolidación

### Documentación

- README raíz reescrito con propósito, beneficios, requisitos, inicio rápido, estructura, flujo, score, privacidad y troubleshooting.
- Nuevos documentos:
  - `docs/MANUAL_USO.md`
  - `docs/ARQUITECTURA.md`
  - `docs/MODULOS.md` + `docs/modulos/*.md`
  - `docs/CONFIGURACION.md`
  - `docs/REPORTE_HTML.md`
  - `docs/IA_GEMINI.md`
  - `docs/SEGURIDAD_PRIVACIDAD.md`
  - `docs/DESARROLLO.md`
  - `docs/SOLUCION_PROBLEMAS.md`
  - `docs/FAQ.md`
  - `docs/CHANGELOG.md`
- `src/README.md` actualizado para reflejar solo `dist/PC_Diagnostics.bat`.

### IA

- Modelo por defecto `gemini-3.5-flash-lite`.
- Key manual por defecto; no se lee de `.env`.
- Opción de embeber la key solo en el HTML de una ejecución.
- `maxOutputTokens: 4096`.

### Reporte

- Modal IA rediseñado: backdrop, dos columnas, respuesta amplia y botón **Ampliar respuesta**.
- Render Markdown reescrito sin backticks literales ni `$1`/`$2`.
- Soporte de listas anidadas, numeración con `start`, tablas, código, citas y enlaces.
- Corrección de mojibake de chevrons (entidades/escapes Unicode).
- Tema claro/oscuro, búsqueda, filtro “solo problemas”, copiar/exportar y scrollspy.

### Build y ejecución

- Fuente modular en `src/` y ensamblado con `build.ps1` en un único `dist/PC_Diagnostics.bat`.
- `run-dev.ps1` para ejecutar desde fuente.
- El lanzador escribe el `.ps1` temporal con **UTF-8 BOM** para evitar mojibake en Windows PowerShell 5.1.
- Eliminadas las copias en la raíz (`PC_Diagnostics.bat`, `PC_Diagnostics-source.txt`) del build.

---

## 1.x — Base funcional

- 15 módulos de diagnóstico.
- Menú interactivo con perfiles, ping, salida e IA.
- Score de salud y alertas/recomendaciones.
- Reporte HTML autocontenido.
- Exportación JSON y Markdown.
- Re-ejecución sin cerrar la ventana.
- Enmascarado de seriales y claves.

---

## Cómo registrar cambios

1. Añade una sección con la versión/fecha.
2. Describe el cambio en términos de usuario y, si aplica, técnicos.
3. Actualiza la documentación afectada (`docs/`).
4. Si cambia el comportamiento, actualiza el README y el manual.
