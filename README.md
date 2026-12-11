# PC Diagnostics

> Diagnóstico técnico de PC para Windows 10/11 en un solo archivo `.bat`: recopila estado del sistema, seguridad, hardware, discos, red, rendimiento y persistencia; calcula un score de salud y genera un reporte HTML interactivo con análisis opcional por IA (Gemini).

![Plataforma](https://img.shields.io/badge/Windows-10%20%2F%2011-0078D4)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE)
![Dependencias](https://img.shields.io/badge/dependencias-ninguna-22c55e)
![Salida](https://img.shields.io/badge/salida-HTML%20%7C%20JSON%20%7C%20MD-0ea5e9)

---

## 1. Qué es

**PC Diagnostics** es una herramienta de diagnóstico y auditoría rápida para equipos Windows. Se ejecuta como Administrador, recorre 16 módulos de diagnóstico (15 estándar + 1 profundo opcional), detecta problemas con severidad (HIGH, MEDIUM, LOW) y genera un **reporte HTML autocontenido** (sin servidor, sin internet obligatorio) que se puede abrir, filtrar, exportar y compartir.

El proyecto está pensado para:

- Técnicos de soporte que necesitan un relevamiento completo en minutos.
- Usuarios avanzados que quieren entender el estado real de su equipo.
- Entornos de mantenimiento preventivo y auditoría básica.
- Diagnóstico remoto asistido (se comparte el HTML/JSON/MD).
- Análisis asistido por IA con control explícito de privacidad.

No instala nada, no modifica configuraciones y no borra archivos: **solo lee y reporta**. Las acciones correctivas se muestran como comandos sugeridos que el usuario decide ejecutar.

---

## 2. Para qué se usa

| Necesidad | Qué aporta PC Diagnostics |
|---|---|
| Equipo lento o inestable | Uso de CPU/RAM, pagefile, top procesos, servicios de inicio, eventos críticos, crashes y reinicios pendientes. |
| Posible infección o manipulación | Estado de Defender, tamper protection, exclusiones, firewall, SMBv1, RDP, UAC, LSA, Secure Boot/TPM/VBS/HVCI, certificados raíz no estándar, tareas/shares/hosts/proxy. |
| Disco en riesgo | Salud SMART, temperatura, desgaste, horas encendido, errores no corregidos, eventos de disco/controlador, espacio libre, TRIM y basura acumulada. |
| Problemas de red | Adaptadores, IP, gateway, DNS, perfil de red, proxy, prueba de resolución DNS y estabilidad por ping con pérdida/jitter. |
| Drivers faltantes | Dispositivos PnP con error y enlaces de descarga sugeridos. |
| Licencias | Estado de activación Windows/Office, clave OEM enmascarada y detección de KMS manual. |
| Hardware | CPU, RAM por ranura, GPU, batería (salud/ciclos), temperaturas ACPI. |
| Inventario | Programas instalados, usuarios locales, administradores, hotfixes, updates pendientes, tareas programadas. |
| Entrega profesional | Reporte HTML moderno con score, alertas, recomendaciones, exportación JSON/MD e IA opcional. |

---

## 3. Beneficios

- **Un solo archivo distribuible**: dist/PC_Diagnostics.bat, sin instalador ni dependencias externas.
- **Sin Python, sin Node, sin servicios**: solo Windows PowerShell 5.1+ (incluido en Windows 10/11).
- **Dos interfaces**: TUI ligera (flechas/click) o menú clásico; selección automática con fallback. El menú muestra qué se incluirá/omitirá antes de ejecutar.
- **Rápido de ejecutar**: perfiles predefinidos (Completo, Esencial, Rápido, Solo red, Solo seguridad, Solo hardware).
- **Modular y mantenible**: código fuente separado por etapas en src/, ensamblado por uild.ps1.
- **Reporte moderno**: tema oscuro/claro, navegación lateral, búsqueda global, filtro "solo problemas", secciones colapsables, copiar/exportar.
- **Privacidad por diseño**: enmascarado de seriales y claves, toggle de privacidad y control de qué se envía a la IA.
- **IA opcional y explícita**: la API key se carga manualmente en el HTML por defecto; nunca se lee de un .env.
- **Acciones seguras**: no aplica cambios; entrega comandos y rutas para que el usuario decida.
- **Trazabilidad**: salida con timestamp, perfil usado, duración, score y módulos omitidos.

---

## 4. Características principales

### 16 módulos de diagnóstico

1. Sistema, BIOS y sensores térmicos
2. Licencias y activación
3. Seguridad y vulnerabilidades
4. Telemetría, privacidad y servicios
5. CPU, RAM, pagefile y GPU
6. Drivers y errores de dispositivos (PnP)
7. Discos, SMART, TRIM y limpieza
8. Red, Wi-Fi y estabilidad (ping)
9. Puertos y conexiones activas
10. Procesos, inicio y servicios
11. Usuarios, administradores, updates y PATH
12. Energía, batería, dumps y crashes
13. Inventario de programas
14. Eventos críticos y reinicio pendiente
15. Tareas programadas, shares, proxy y hosts
16. Diagnóstico profundo (SFC/DISM) [opcional, lento, desactivado por defecto]

Cada módulo puede activarse o desactivarse individualmente. Ver referencia completa en **[docs/MODULOS.md](docs/MODULOS.md)**.

### Reporte HTML

- Resumen ejecutivo con score y KPIs.
- Alertas y recomendaciones con severidad/prioridad.
- Tablas colapsables por sección.
- Búsqueda global y filtro "solo problemas".
- Copiar/exportar Markdown y JSON por sección o completo.
- Toggle de privacidad para exportación.
- Panel IA (Gemini) opcional con control de contexto.

### Interfaz

- **TUI** (flechas/click/Enter/Esc, rueda): muestra panel de módulos incluidos/omitidos antes de iniciar.
- **Clásica** (Read-Host): misma funcionalidad, compatible en cualquier consola.
- UiMode: Auto (default), Tui, Classic.

## 5. Uso rápido

`at
dist\PC_Diagnostics.bat
`

- Recomendado: ejecutar como Administrador.
- Por defecto abre menú, permite elegir perfil/módulos y genera el reporte HTML.
- El módulo profundo (SFC/DISM) es opt-in por ser lento.

## 6. Documentación

- [Manual de uso](docs/MANUAL_USO.md)
- [Configuración](docs/CONFIGURACION.md)
- [Módulos](docs/MODULOS.md)
- [Reporte HTML](docs/REPORTE_HTML.md)
- [IA (Gemini)](docs/IA_GEMINI.md)
- [Seguridad y privacidad](docs/SEGURIDAD_PRIVACIDAD.md)
- [Arquitectura](docs/ARQUITECTURA.md)
- [Desarrollo](docs/DESARROLLO.md)
- [Solución de problemas](docs/SOLUCION_PROBLEMAS.md)
- [FAQ](docs/FAQ.md)
- [Changelog](docs/CHANGELOG.md)
