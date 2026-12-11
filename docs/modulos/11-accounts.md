# Módulo 11 · Usuarios, administradores, updates y PATH

- **Id:** `accounts`
- **Función:** `Invoke-Module-Accounts`
- **Archivo:** [`src/modules/11-accounts.ps1`](../../src/modules/11-accounts.ps1)
- **Área:** Sistema
- **Tiempo:** rápido
- **Perfiles:** Completo, Rápido, Solo seguridad

---

## Para qué sirve

Revisa cuentas locales, privilegios de administrador, actualizaciones recientes y variables `PATH`. Detecta configuraciones de riesgo y equipos desactualizados.

## Qué recopila

### Usuarios locales (`Get-LocalUser`)

- Nombre, habilitado, último inicio de sesión, si requiere contraseña.

### Administradores (`S-1-5-32-544`)

- Nombre, tipo (cuenta local / grupo / dominio), origen.

### Actualizaciones (`Get-HotFix`)

- Últimos 12 hotfixes: KB, fecha, quién instaló, tipo.

### PATH

- Variable de usuario.
- Variable de sistema.

## Alertas y recomendaciones

| Condición | Severidad | Recomendación | Comando sugerido |
|---|---|---|---|
| Cuenta `Administrator` integrada habilitada | HIGH | Deshabilitarla | `net user Administrator /active:no` |
| Último hotfix > 45 días | MEDIUM | Buscar e instalar actualizaciones | `start ms-settings:windowsupdate` |

## Cómo interpretarlo

- La cuenta **Administrator integrada** habilitada es un objetivo clásico de ataque; en la mayoría de casos debe estar deshabilitada.
- **Muchos administradores locales** aumentan la superficie de ataque; revisa si todos son necesarios.
- **Hotfix antiguo** sugiere actualizaciones pendientes o un equipo sin mantenimiento.
- **PATH** con rutas inesperadas o escribibles por usuarios puede permitir secuestro de DLL/ejecutables.

## Limitaciones

- `Get-LocalUser` no muestra cuentas de dominio.
- `Get-HotFix` no lista todas las actualizaciones (solo las que registran un KB en Win32_QuickFixEngineering); puede haber parches acumulativos no listados.
- El umbral de 45 días es orientativo y no distingue equipos con actualizaciones diferidas por política.
- Las cuentas Microsoft pueden aparecer de forma distinta.

## Buenas prácticas

- Deshabilita cuentas integradas que no uses.
- Revisa periódicamente el grupo Administradores.
- Mantén Windows Update al día o usa un sistema de gestión corporativo.
- Revisa el `PATH` si sospechas de ejecutables no deseados.
