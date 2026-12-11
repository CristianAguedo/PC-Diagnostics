# Historial de cambios

Registro de hitos relevantes del proyecto. No pretende ser un changelog exhaustivo lÃ­nea por lÃ­nea.

---

## 2.0 â€” DocumentaciÃ³n y consolidaciÃ³n

### DocumentaciÃ³n

- README raÃ­z reescrito con propÃ³sito, beneficios, requisitos, inicio rÃ¡pido, estructura, flujo, score, privacidad y troubleshooting.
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
- OpciÃ³n de embeber la key solo en el HTML de una ejecuciÃ³n.
- `maxOutputTokens: 4096`.

### Reporte

- Modal IA rediseÃ±ado: backdrop, dos columnas, respuesta amplia y botÃ³n **Ampliar respuesta**.
- Render Markdown reescrito sin backticks literales ni `$1`/`$2`.
- Soporte de listas anidadas, numeraciÃ³n con `start`, tablas, cÃ³digo, citas y enlaces.
- CorrecciÃ³n de mojibake de chevrons (entidades/escapes Unicode).
- Tema claro/oscuro, bÃºsqueda, filtro â€œsolo problemasâ€, copiar/exportar y scrollspy.

### Build y ejecuciÃ³n

- Fuente modular en `src/` y ensamblado con `build.ps1` en un Ãºnico `dist/PC_Diagnostics.bat`.
- `run-dev.ps1` para ejecutar desde fuente.
- El lanzador escribe el `.ps1` temporal con **UTF-8 BOM** para evitar mojibake en Windows PowerShell 5.1.
- Eliminadas las copias en la raÃ­z (`PC_Diagnostics.bat`, `PC_Diagnostics-source.txt`) del build.

---

## 1.x â€” Base funcional

- 15 mÃ³dulos de diagnÃ³stico.
- MenÃº interactivo con perfiles, ping, salida e IA.
- Score de salud y alertas/recomendaciones.
- Reporte HTML autocontenido.
- ExportaciÃ³n JSON y Markdown.
- Re-ejecuciÃ³n sin cerrar la ventana.
- Enmascarado de seriales y claves.

---

## CÃ³mo registrar cambios

1. AÃ±ade una secciÃ³n con la versiÃ³n/fecha.
2. Describe el cambio en tÃ©rminos de usuario y, si aplica, tÃ©cnicos.
3. Actualiza la documentaciÃ³n afectada (`docs/`).
4. Si cambia el comportamiento, actualiza el README y el manual.

