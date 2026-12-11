# Referencia de módulos

Detalle de los 16 módulos de diagnóstico (15 estándar + 1 profundo opcional): qué leen, qué datos exponen, qué alertas generan y qué acciones sugieren.

> Todos los módulos son de **solo lectura**. Los comandos de la columna "Acción sugerida" no se ejecutan automáticamente.

> Documentación detallada por módulo: **[docs/modulos/](modulos/README.md)**.

## Resumen

| # | Id | Nombre | Área | Tiempo | Archivo |
|---|---|---|---|---|---|
| 1 | system | Sistema, BIOS y sensores térmicos | Sistema | Rápido | [01-system.md](modulos/01-system.md) |
| 2 | licenses | Licencias y activación | Sistema | Rápido | [02-licenses.md](modulos/02-licenses.md) |
| 3 | security | Seguridad y vulnerabilidades | Seguridad | Medio | [03-security.md](modulos/03-security.md) |
| 4 | 	elemetry | Telemetría, privacidad y servicios | Privacidad | Rápido | [04-telemetry.md](modulos/04-telemetry.md) |
| 5 | hardware | CPU, RAM, pagefile y GPU | Rendimiento | Rápido | [05-hardware.md](modulos/05-hardware.md) |
| 6 | drivers | Drivers y errores de dispositivos | Hardware | Rápido | [06-drivers.md](modulos/06-drivers.md) |
| 7 | storage | Discos, SMART, TRIM y limpieza | Almacenamiento | Medio | [07-storage.md](modulos/07-storage.md) |
| 8 | 
etwork | Red, Wi-Fi y estabilidad | Red | Variable | [08-network.md](modulos/08-network.md) |
| 9 | ports | Puertos y conexiones activas | Red | Rápido | [09-ports.md](modulos/09-ports.md) |
| 10 | processes | Procesos, inicio y servicios | Rendimiento | Medio | [10-processes.md](modulos/10-processes.md) |
| 11 | ccounts | Usuarios, admins, updates y PATH | Sistema | Rápido | [11-accounts.md](modulos/11-accounts.md) |
| 12 | power | Energía, batería, dumps y crashes | Estabilidad | Medio | [12-power.md](modulos/12-power.md) |
| 13 | programs | Inventario de programas | Sistema | Medio | [13-programs.md](modulos/13-programs.md) |
| 14 | events | Eventos críticos y reinicio pendiente | Estabilidad | Medio | [14-events.md](modulos/14-events.md) |
| 15 | persistence | Tareas, shares, proxy y hosts | Seguridad | Medio | [15-persistence.md](modulos/15-persistence.md) |
| 16 | deep | Diagnóstico profundo (SFC/DISM) | Sistema | Lento (opcional, OFF) | [16-deep.md](modulos/16-deep.md) |

## Notas
- "Tiempo" es orientativo y depende del hardware, cantidad de datos y configuración de ping.
- El módulo deep está desactivado por defecto porque puede tardar varios minutos (DISM/SFC).
- El menú muestra antes de ejecutar qué módulos se incluirán y cuáles se omitirán.
