# Módulo 9 · Puertos y conexiones activas

- **Id:** `ports`
- **Función:** `Invoke-Module-Ports`
- **Archivo:** [`src/modules/09-ports.ps1`](../../src/modules/09-ports.ps1)
- **Área:** Red
- **Tiempo:** rápido
- **Perfiles:** Completo, Rápido, Solo red

---

## Para qué sirve

Ofrece una foto de los puertos TCP en escucha y de las conexiones establecidas, con el proceso responsable. Es útil para detectar servicios expuestos o conexiones salientes inesperadas.

## Qué recopila

### Puertos en escucha

- Hasta 60, únicos por puerto.
- Dirección local, puerto, PID y nombre del proceso.

### Conexiones establecidas

- Hasta 60, únicas por remoto.
- Dirección local, dirección remota, PID y nombre del proceso.

Usa el mapa `$script:ProcMap` cargado por el módulo `system` para resolver nombres de proceso.

## Alertas

Este módulo **no genera alertas**. La revisión es manual.

## Cómo interpretarlo

- Un servicio escuchando en `0.0.0.0` está disponible en todas las interfaces; si no lo necesitas, puede ser un riesgo.
- Un servicio escuchando en `127.0.0.1` es local y generalmente menos expuesto.
- Conexiones establecidas a IPs desconocidas o puertos raros merecen investigación.
- Compara el PID con el nombre del proceso; un nombre genérico (`svchost.exe`, `node.exe`) puede ocultar algo.

## Limitaciones

- Solo TCP; no incluye UDP.
- Se limita a 60 filas por tabla, por lo que puede omitir conexiones en equipos muy cargados.
- El nombre del proceso depende de que `system` se haya ejecutado antes.
- No resuelve nombres DNS de los remotos.

## Buenas prácticas

- Si ves un puerto inesperado, identifica el proceso y su ruta (`Get-Process -Id <PID>`).
- No cierres procesos del sistema sin confirmar qué son.
- Para análisis profundo, complementa con `netstat -abno`, TCPView o Wireshark.
