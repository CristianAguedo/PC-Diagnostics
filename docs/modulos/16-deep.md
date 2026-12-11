# 16 - Diagnostico profundo (SFC/DISM) (`deep`)

## Objetivo
Ejecutar verificaciones de integridad del sistema en modo lectura/verificacion (sin reparar automaticamente).

## Estado por defecto
- **Desactivado por defecto** (opt-in desde "Personalizar modulos").
- Marcado como **[LENTO]** en el menu.

## Que hace
- `DISM /Online /Cleanup-Image /CheckHealth` (timeout 180s)
- `SFC /VerifyOnly` (timeout 300s)

## Datos que reporta
- Estado DISM (sin corrupcion / reparable / posible corrupcion / timeout)
- Estado SFC (sin violaciones / violaciones detectadas / no pudo completar / timeout)
- Salida resumida y salida completa (en HTML)

## Alertas / recomendaciones
- Si DISM detecta corrupcion reparable: alerta HIGH + recomendacion de `DISM /Online /Cleanup-Image /RestoreHealth`.
- Si SFC detecta violaciones: alerta HIGH + recomendacion de `sfc /scannow`.

## Notas
- Solo lectura/verificacion. No aplica reparaciones.
- Puede tardar varios minutos.
- Puede requerir permisos de administrador para resultados completos.
