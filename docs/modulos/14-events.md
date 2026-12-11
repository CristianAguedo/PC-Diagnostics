# Módulo 14 · Eventos críticos y reinicio pendiente

- **Id:** `events`
- **Función:** `Invoke-Module-Events`
- **Archivo:** [`src/modules/14-events.ps1`](../../src/modules/14-events.ps1)
- **Área:** Estabilidad
- **Tiempo:** medio
- **Perfiles:** Completo, Solo seguridad (no en Rápido)

---

## Para qué sirve

Detecta si el equipo necesita reiniciarse para completar cambios y recopila eventos críticos/error recientes de Sistema y Aplicación. Ayuda a explicar fallos, cierres y comportamientos extraños.

## Qué recopila

### Reinicio pendiente

| Indicador | Fuente |
|---|---|
| CBS RebootPending | `Component Based Servicing\RebootPending` |
| Windows Update RebootRequired | `WindowsUpdate\Auto Update\RebootRequired` |
| Pending File Rename Operations | `Session Manager\PendingFileRenameOperations` |

### Eventos

- Logs `System` y `Application`.
- Niveles 1 (Critical) y 2 (Error).
- Ventana configurable (`EventHours`, por defecto 24 h; 12 h en perfil Rápido).
- Máximo 40 eventos, con fecha, nivel, origen, ID y mensaje truncado a 220 caracteres.

## Alertas y recomendaciones

| Condición | Severidad | Recomendación | Comando sugerido |
|---|---|---|---|
| Reinicio pendiente | MEDIUM | Reiniciar para completar cambios | `shutdown /r /t 120` |
| Eventos críticos recientes | MEDIUM | Revisar el Visor de eventos | `eventvwr.msc` |

## Cómo interpretarlo

- **Reinicio pendiente** puede deberse a updates, instaladores o cambios de controladores. No ignores una actualización a medio aplicar.
- **Errores** son más frecuentes que los críticos; muchos son benignos (por ejemplo, un servicio que se reinicia).
- **Críticos** suelen coincidir con BSOD, fallos de disco o de energía.
- El **origen** (`ProviderName`) y el **ID** son la pista principal para investigar.

## Limitaciones

- Solo System y Application; no Security, Setup ni logs de aplicaciones específicas.
- Nivel 1/2; no incluye advertencias (nivel 3).
- El mensaje se trunca; para el texto completo usa el Visor de eventos.
- La ventana de tiempo es configurable y puede dejar fuera eventos anteriores.

## Buenas prácticas

- Si hay reinicio pendiente, programa el reinicio y guarda el trabajo.
- Correlaciona la hora del evento con el síntoma reportado por el usuario.
- Para BSOD, combina con el módulo `power` (minidumps).
- No borres logs antes de analizarlos.
