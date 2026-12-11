# Módulo 2 · Licencias y activación

- **Id:** `licenses`
- **Función:** `Invoke-Module-Licenses`
- **Archivo:** [`src/modules/02-licenses.ps1`](../../src/modules/02-licenses.ps1)
- **Área:** Sistema
- **Tiempo:** rápido
- **Perfiles:** Completo, Rápido, Solo seguridad

---

## Para qué sirve

Verifica el estado de activación de Windows y Office, localiza la clave OEM embebida en el firmware y detecta servidores KMS configurados manualmente (posible indicio de activación no corporativa).

## Qué recopila

| Dato | Fuente |
|---|---|
| Clave OEM embebida en BIOS/UEFI | `SoftwareLicensingService.OA3xOriginalProductKey` |
| Productos Windows/Office con clave parcial | `SoftwareLicensingProduct` |
| Estado de licencia traducido | `LicenseStatus` |
| Canal/descripción de la licencia | `Description` |
| Servidor KMS configurado | Registro `SoftwareProtectionPlatform\KeyManagementServiceName` |

### Traducción de `LicenseStatus`

| Código | Estado |
|---|---|
| 0 | Sin licencia |
| 1 | Licenciado (activo) |
| 2 | Periodo de gracia OOB |
| 3 | Periodo de gracia OOT |
| 4 | No genuino |
| 5 | Notificación |
| 6 | Periodo extendido |

## Alertas y recomendaciones

| Condición | Severidad | Recomendación | Comando sugerido |
|---|---|---|---|
| Windows no activo | MEDIUM | Reactivar la licencia | `slmgr /ato` |
| KMS manual detectado | HIGH | Eliminar KMS no autorizado si no es corporativo | `slmgr /ckms` |

> La clave OEM se muestra enmascarada. El botón **Copiar** del reporte permite obtenerla completa de forma explícita.

## Cómo interpretarlo

- **“Licenciado (Activo)”** es el estado esperado.
- **“No genuino”** o **gracia** indica un problema de activación que puede deberse a cambios de hardware, clave inválida o servidor KMS caído.
- Un **KMS manual** en un equipo doméstico es sospechoso; en una empresa puede ser legítimo. Confirma con el área de TI.

## Limitaciones

- En algunos equipos la clave OEM no es legible desde el sistema.
- Office puede no aparecer si usa una instalación Click-to-Run con otro mecanismo de licencia.
- Las licencias por suscripción (Microsoft 365) pueden no reflejarse igual que una licencia permanente.

## Privacidad

- La clave OEM y las claves parciales se enmascaran por defecto.
- No se envía nada a internet; todo es consulta local.
