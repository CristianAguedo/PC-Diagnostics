# Módulo 7 · Discos, SMART, TRIM y limpieza

- **Id:** `storage`
- **Función:** `Invoke-Module-Storage`
- **Archivo:** [`src/modules/07-storage.ps1`](../../src/modules/07-storage.ps1)
- **Área:** Almacenamiento
- **Tiempo:** medio
- **Perfiles:** Completo, Rápido, Solo hardware

---

## Para qué sirve

Evalúa la salud de los discos, el espacio libre, el estado de los volúmenes y el espacio recuperable en temporales. Es uno de los módulos más importantes para prevenir pérdida de datos.

## Qué recopila

### Discos físicos (`Get-PhysicalDisk`)

- Nombre, tipo (SSD/HDD), bus (SATA/NVMe/USB).
- Tamaño.
- Estado de salud (`Healthy`, `Warning`, `Unhealthy`).
- Contadores de confiabilidad (`Get-StorageReliabilityCounter`): temperatura, errores de lectura, desgaste, horas encendido.
- Estado operativo si no es saludable.

### Volúmenes (`Get-Volume`)

- Letra, etiqueta, sistema de archivos.
- Tamaño, libre, porcentaje usado.
- Salud.
- TRIM en `C:` (según `fsutil`).

### Espacio temporal / junk (solo cálculo)

| Categoría | Ruta |
|---|---|
| Temp usuario | `%TEMP%` |
| Temp Windows | `C:\Windows\Temp` |
| Windows Update cache | `C:\Windows\SoftwareDistribution\Download` |
| WER ReportQueue | `C:\ProgramData\Microsoft\Windows\WER\ReportQueue` |
| CrashDumps | `C:\Windows\Minidump` |

## Alertas y recomendaciones

| Condición | Severidad | Recomendación | Comando sugerido |
|---|---|---|---|
| Disco no saludable | HIGH | Backup inmediato y diagnóstico del fabricante | `chkdsk C: /scan` |
| `C:` con < 15 GB libres | MEDIUM | Liberar espacio | `cleanmgr /sagerun:1` |
| Junk > 1 GB | MEDIUM | Ejecutar limpieza | `cleanmgr.exe` |
| Disco principal ≠ Healthy | Estado `WARN` | Igual que arriba | — |

## Cómo interpretarlo

- **Salud distinta de Healthy** es la señal más crítica: haz copia de seguridad antes de cualquier otra acción.
- **Desgaste** (wear) alto en SSD indica vida útil avanzada; no es una falla inmediata.
- **Horas encendido** ayuda a estimar antigüedad.
- **Poco espacio en `C:`** afecta actualizaciones, hibernación y rendimiento.
- **Junk**: el módulo **no borra nada**; solo mide.

## Limitaciones

- Algunos discos USB o controladoras no exponen temperatura/desgaste/errores.
- `Get-PhysicalDisk` puede no mostrar todos los discos en configuraciones RAID.
- El cálculo de junk recorre esas rutas; puede tardar si hay muchos archivos.
- TRIM se detecta de forma indirecta con `fsutil` y no se verifica por disco.

## Buenas prácticas

- Ante un disco en riesgo, prioriza el backup sobre cualquier “reparación”.
- Mantén al menos 15–20 % libre en `C:`.
- En SSD, verifica que TRIM esté activo y que el firmware esté actualizado.
- No ejecutes `chkdsk /f` a ciegas; primero usa `/scan`.
