# Módulo 15 · Tareas programadas, shares, proxy y hosts

- **Id:** `persistence`
- **Función:** `Invoke-Module-Persistence`
- **Archivo:** [`src/modules/15-persistence.ps1`](../../src/modules/15-persistence.ps1)
- **Área:** Seguridad
- **Tiempo:** medio
- **Perfiles:** Completo, Solo seguridad (no en Rápido)

---

## Para qué sirve

Revisa mecanismos habituales de persistencia y redirección: tareas programadas, carpetas compartidas, proxy y archivo `hosts`. Es un módulo de apoyo para detección de software no deseado y configuraciones sospechosas.

## Qué recopila

### Tareas programadas

- Tareas habilitadas que no sean de Microsoft (por autor o ruta `\Microsoft\`).
- Tarea, estado, autor y acción (ejecutable + argumentos).
- Máximo 60.

### Carpetas compartidas (`Get-SmbShare`)

- Nombre, ruta, tipo, descripción.
- Se separan las administrativas (`ADMIN$`, `C$`, `IPC$`).

### Proxy

- WinHTTP: `netsh winhttp show proxy`.
- WinINET del usuario: `ProxyEnable`, `ProxyServer`, `AutoConfigURL`.

### Archivo hosts

- Líneas activas (no comentadas), máximo 40.

## Alertas y recomendaciones

| Condición | Severidad | Recomendación | Comando sugerido |
|---|---|---|---|
| Shares no administrativos | MEDIUM | Revisar permisos y necesidad | `Get-SmbShare` |
| Proxy WinINET habilitado | MEDIUM | Verificar legitimidad | `inetcpl.cpl` |
| Entradas activas en hosts | LOW | Revisar si son legítimas | `notepad C:\Windows\System32\drivers\etc\hosts` |

## Cómo interpretarlo

- **Tareas no-Microsoft**: muchas son legítimas (actualizadores, agentes). Revisa autor y acción; nombres aleatorios o rutas en `%TEMP%` son sospechosos.
- **Shares**: un recurso compartido no administrativo expone datos; confirma permisos.
- **Proxy**: puede ser corporativo o malicioso; verifica el servidor y el `AutoConfigURL`.
- **Hosts**: se usa para bloqueos legítimos (adblock) o para redirigir dominios (malware).

## Limitaciones

- El filtro de tareas Microsoft es heurístico; puede omitir tareas maliciosas que imitan rutas de Microsoft.
- No inspecciona el contenido de los scripts de las tareas.
- Solo WinHTTP y WinINET; no cubre proxies de aplicaciones específicas.
- Las entradas de hosts se truncan a 220 caracteres.

## Buenas prácticas

- Verifica la firma y ruta de los ejecutables de tareas sospechosas.
- No elimines tareas del sistema sin confirmar su función.
- Revisa permisos de shares con `Get-SmbShareAccess`.
- Si el proxy o el hosts no los configuraste tú, investiga.
