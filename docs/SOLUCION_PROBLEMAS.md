# Solución de problemas

Guía de errores y situaciones comunes al ejecutar PC Diagnostics o al usar el reporte.

---

## 1. El `.bat` no se ejecuta o se cierra

| Síntoma | Causa probable | Solución |
|---|---|---|
| “Se requiere Administrador” | El archivo no se lanzó elevado. | Clic derecho → **Ejecutar como administrador**. |
| La ventana se abre y cierra al instante | Error temprano o cierre por política. | Ejecuta desde una consola PowerShell elevada para ver el error. |
| SmartScreen bloquea el archivo | Archivo sin firma descargado de internet. | Verifica el origen y usa **Más información → Ejecutar de todas formas** solo si confías. |
| Antivirus lo pone en cuarentena | Heurística por ser un `.bat` que ejecuta PowerShell. | Revisa el archivo; añade una exclusión solo si es de confianza. |
| “No se puede encontrar PowerShell” | `PATH` dañado o edición mínima. | Ejecuta `%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe` manualmente. |

---

## 2. No se genera el reporte

| Causa | Solución |
|---|---|
| Sin permisos de escritura en el Escritorio | Elige otra carpeta en **Opciones de salida**. |
| La carpeta configurada no existe | Créala o deja la ruta vacía para usar el Escritorio. |
| Antivirus bloquea la escritura | Revisa la cuarentena y las reglas del AV. |
| Disco lleno | Libera espacio; el HTML puede ocupar varios MB. |
| Ruta con caracteres especiales | Usa una ruta simple, por ejemplo `C:\Reportes`. |

La ruta exacta se muestra en consola al finalizar. Si usaste el menú post-ejecución, revisa la opción **Abrir carpeta del reporte**.

---

## 3. Faltan datos o aparecen como `N/A`

Es normal en varios casos:

- **Sensores térmicos**: el hardware/driver no expone `MSAcpi_ThermalZoneTemperature`.
- **SMART/temperatura de disco**: discos USB, RAID o controladoras que no pasan los contadores.
- **Batería**: equipos de escritorio no tienen batería.
- **BitLocker**: no disponible en Windows Home o sin privilegios.
- **TPM/Secure Boot**: equipos legacy o virtualizados.
- **Wi-Fi**: sin interfaz inalámbrica o adaptador deshabilitado.
- **GPU VRAM**: integradas comparten memoria y WMI puede reportar `N/A`.

Si falta casi todo, probablemente el script no se ejecutó como Administrador o PowerShell está restringido por política.

---

## 4. Errores de PowerShell

| Mensaje | Causa | Solución |
|---|---|---|
| `... no se reconoce como nombre de cmdlet` | Módulo/edición sin el cmdlet. | Verifica Windows 10/11 y PowerShell 5.1+. |
| `No se puede cargar el archivo ... porque la ejecución de scripts está deshabilitada` | Política de ejecución. | El lanzador usa `-ExecutionPolicy Bypass`; si persiste, revisa política de grupo. |
| `Acceso denegado` | Falta elevación. | Ejecuta como administrador. |
| `Get-MpComputerStatus` falla | Defender desinstalado/deshabilitado o servidor con otro AV. | Es esperado; el módulo continúa. |
| `Get-BitLockerVolume` falla | Edición Home o falta de privilegios. | Es esperado; el reporte lo refleja como no disponible. |

Los errores críticos se guardan en `%TEMP%\pc_diag_error_<fecha>.log`.

---

## 5. El ping tarda demasiado

La duración aproximada es:

```text
objetivos × paquetes × (timeout + intervalo)
```

Ejemplo: 2 objetivos × 30 paquetes × (1 s + 0.35 s) ≈ 81 s en el peor caso.

Soluciones:

- Usa el perfil **Rápido** (10 paquetes).
- Reduce los objetivos a uno.
- Baja el timeout o el intervalo en **Configurar ping**.
- Desactiva el ping si no lo necesitas.

---

## 6. Problemas con la IA (Gemini)

| Error | Causa | Solución |
|---|---|---|
| Falta la API key | No se ingresó y no está embebida. | Pega la key o usa **Copiar prompt**. |
| `HTTP 400` | Modelo o payload inválido. | Revisa el campo **Modelo** y la key. |
| `HTTP 403` | Key sin permisos o API deshabilitada. | Revisa el proyecto de Google AI Studio. |
| `HTTP 404` | Modelo inexistente en tu cuenta/región. | Cambia el modelo por uno disponible. |
| `HTTP 429` | Cuota excedida. | Espera o usa otra key. |
| Error de red/CORS | Proxy, firewall o bloqueo del navegador. | Usa **Copiar prompt** o revisa la red. |
| Respuesta vacía | Filtro de seguridad. | Reformula la pregunta. |

Más detalle en [IA_GEMINI.md](IA_GEMINI.md).

---

## 7. El reporte se ve mal o con caracteres raros

| Síntoma | Causa | Solución |
|---|---|---|
| `â–¼`, `Ã±`, `Â` | Reporte generado con una versión anterior o codificación incorrecta. | Regenera el reporte con el build actual. |
| Chevrons como texto | HTML antiguo con entidades mal escapadas. | Usa el build actual. |
| Tablas desalineadas | Navegador muy antiguo o zoom extremo. | Usa Chrome/Edge/Firefox actualizado. |
| El tema no se guarda | `localStorage` bloqueado. | Permite almacenamiento para el archivo o usa el toggle manualmente. |
| Botones no responden | JavaScript bloqueado o error de sintaxis. | Abre la consola del navegador (F12) y reporta el error. |

---

## 8. La ventana se cierra antes de leer

El menú post-ejecución está pensado para evitarlo. Si aun así se cierra:

- Ejecuta el `.bat` desde una consola PowerShell ya abierta.
- O abre el reporte desde la carpeta de salida.

---

## 9. “No hay módulos activos”

Ocurrió al desactivar todos los módulos en **Personalizar módulos**. Activa al menos uno o elige un perfil.

---

## 10. El reporte no se actualiza

El HTML es estático: refleja el momento de la ejecución. Para actualizarlo, ejecuta otro diagnóstico. El JSON/MD se generan junto al HTML o desde el menú post-ejecución.

---

## 11. Cómo recopilar información para soporte

1. Ejecuta el diagnóstico con perfil **Completo**.
2. Adjunta el HTML (revisa que no tenga key embebida) o el JSON.
3. Indica:
   - Versión de Windows y build.
   - Perfil usado.
   - Módulos omitidos.
   - Hora del problema y síntomas.
4. Si hay error crítico, adjunta `%TEMP%\pc_diag_error_*.log`.

---

## 12. Cuándo no usar la herramienta

- En equipos con evidencia de compromiso activo: usa respuesta a incidentes y forense, no solo diagnóstico.
- En producción crítica sin ventana de mantenimiento: algunas consultas pueden tardar.
- Como sustituto de un antivirus, backup o diagnóstico de hardware profesional.
