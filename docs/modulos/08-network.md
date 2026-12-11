# Módulo 8 · Red, Wi-Fi y estabilidad

- **Id:** `network`
- **Función:** `Invoke-Module-Network`
- **Archivo:** [`src/modules/08-network.ps1`](../../src/modules/08-network.ps1)
- **Área:** Red
- **Tiempo:** variable (depende del ping)
- **Perfiles:** Completo, Rápido, Solo red

---

## Para qué sirve

Diagnostica conectividad y estabilidad: adaptadores, IP, gateway, DNS, Wi-Fi y una prueba de ping configurable con métricas de pérdida y jitter. Es el módulo que más tarda y el más útil para problemas intermitentes de red.

## Qué recopila

### Adaptadores (`Get-NetAdapter`)

- Nombre, descripción de interfaz.
- Estado (`Up`/`Down`).
- Velocidad de enlace.
- MAC.

### Configuración IP (`Get-NetIPConfiguration`)

- IPv4 e IPv6 (excluye link-local `fe80*`).
- Gateway.
- DNS.
- DHCP.

### Rutas por defecto

- Hasta 10 rutas `0.0.0.0/0` con métrica.
- Gateway por defecto seleccionado.

### Wi-Fi (`netsh wlan show interfaces`)

- SSID, señal, radio, canal, RX/TX, autenticación.

### Diagnóstico y ping

- `netsh interface ipv4 show interfaces`.
- Prueba de estabilidad por objetivo con `System.Net.NetworkInformation.Ping` (fallback a `ping.exe`).

Métricas por objetivo:

- Enviados, pérdida %, mínimo, promedio, máximo, jitter.
- Estado: `Estable`, `Fluctuacion menor`, `Inestable / Perdida`, `Inalcanzable / Timeout`.

## Alertas y recomendaciones

| Condición | Severidad | Recomendación | Comando sugerido |
|---|---|---|---|
| Interfaz `Up` a 100 Mbps | MEDIUM | Cable Cat5e/6 y puerto Gigabit | N/A |
| Sin gateway por defecto | HIGH | Renovar DHCP / revisar adaptador | `ipconfig /renew` |
| Señal Wi-Fi < 55 % | MEDIUM | Acercarse al AP, usar 5 GHz o cable | N/A |
| Pérdida ≥ 5 % o jitter ≥ 30 ms | HIGH | Revisar cable/Wi-Fi/router/ISP | `ipconfig /flushdns` |
| Fluctuación menor | MEDIUM | Revisar estabilidad | — |

## Cómo interpretarlo

- **Pérdida de paquetes** es más grave que latencia alta para videollamadas y juegos.
- **Jitter** alto causa cortes aunque el ping promedio sea bueno.
- **Inalcanzable** puede deberse a bloqueo de ICMP en el router, no necesariamente a una falla.
- **100 Mbps** en un enlace que debería ser Gigabit sugiere cable, puerto o negociación.
- **Señal Wi-Fi** por debajo del 55 % suele provocar inestabilidad.

## Limitaciones

- El ping usa ICMP; algunos equipos/routers lo bloquean.
- La duración crece con `objetivos × paquetes × (timeout + intervalo)`.
- La información Wi-Fi puede no estar disponible si el adaptador está deshabilitado o no hay interfaz inalámbrica.
- En equipos con VPN, el gateway por defecto puede ser el túnel.

## Configuración

Se controla desde el menú `8. Configurar ping / estabilidad`:

- Activar/desactivar.
- Paquetes (5–200).
- Timeout (200–5000 ms).
- Intervalo (0–2000 ms).
- Objetivos.
- Presets rápido/normal/exhaustivo.

## Buenas prácticas

- Prueba en distintos momentos si el problema es intermitente.
- Compara gateway local vs. internet para aislar el tramo con problemas.
- Si sospechas DNS, prueba otro servidor y usa `ipconfig /flushdns`.
