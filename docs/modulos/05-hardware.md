# Módulo 5 · CPU, RAM, pagefile y GPU

- **Id:** `hardware`
- **Función:** `Invoke-Module-Hardware`
- **Archivo:** [`src/modules/05-hardware.ps1`](../../src/modules/05-hardware.ps1)
- **Área:** Rendimiento
- **Tiempo:** rápido
- **Perfiles:** Completo, Rápido, Solo hardware

---

## Para qué sirve

Documenta el hardware principal y detecta presión de memoria. Es clave para explicar lentitud, paginación excesiva o cuellos de botella.

## Qué recopila

### CPU (`Win32_Processor`)

- Modelo.
- Núcleos físicos / hilos lógicos.
- Velocidad base y actual.
- Caché L2/L3.
- Socket y carga actual.

### Memoria

- RAM total, libre, usada y porcentaje.
- Pagefile: archivo, tamaño asignado, uso actual y pico (`Win32_PageFileUsage`).
- Módulos instalados (`Win32_PhysicalMemory`): ranura, banco, capacidad, tipo (DDR3/DDR4/DDR5/LPDDR…), velocidad y part number.

### GPU (`Win32_VideoController`)

- Nombre.
- VRAM (o `N/A` en integradas).
- Resolución y frecuencia.
- Versión y fecha del driver.
- Estado.

## Alertas y recomendaciones

| Condición | Severidad | Recomendación |
|---|---|---|
| RAM usada > 85 % | MEDIUM | Cerrar apps/pestañas; considerar ampliar RAM |
| RAM usada > 90 % | Estado `WARN` | Igual que arriba |

## Cómo interpretarlo

- **RAM al 85–90 %** de forma sostenida provoca paginación y lentitud. Revisa el módulo `processes` para ver qué consume.
- **Pagefile con pico alto** sugiere falta de memoria física en algún momento.
- **Un solo módulo de RAM** puede indicar que no hay dual channel; no es un error, pero afecta rendimiento.
- **VRAM `N/A`** es normal en gráficas integradas que comparten memoria del sistema.
- **Driver de GPU antiguo** puede causar crashes o bajo rendimiento; el módulo solo lo muestra, no lo actualiza.

## Limitaciones

- La VRAM reportada por WMI puede ser imprecisa en GPUs modernas (> 4 GB).
- En equipos con memoria soldada (LPDDR) puede no listarse ningún módulo.
- La carga de CPU es una foto instantánea, no un promedio.
- Algunos campos requieren que `system` se haya ejecutado antes (usa `$script:OS` y `$script:CS`).

## Buenas prácticas

- Para diagnosticar lentitud, combina este módulo con `processes`, `storage` y `events`.
- Si amplías RAM, verifica tipo, velocidad y límite del equipo antes de comprar.
- Actualiza drivers de GPU desde el fabricante, no solo desde Windows Update.
