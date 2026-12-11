# Seguridad y privacidad

PC Diagnostics recopila información sensible del equipo. Este documento explica qué datos maneja, cómo se protegen y qué precauciones tomar.

---

## 1. Principios

1. **Solo lectura**: la herramienta no modifica configuraciones, no borra archivos y no instala nada.
2. **Mínimo privilegio necesario**: requiere Administrador porque varias consultas (Defender, firewall, BitLocker, discos, servicios) lo exigen.
3. **Datos sensibles enmascarados por defecto**.
4. **Nada sale del equipo** salvo que el usuario envíe contenido a la IA.
5. **Sin secretos en el código**: la API key no se hardcodea ni se lee de `.env`.

---

## 2. Qué datos recopila

| Categoría | Ejemplos |
|---|---|
| Identificación | Nombre de equipo, usuario, fabricante, modelo, seriales (enmascarados), BIOS. |
| Sistema | Versión de Windows, build, uptime, TPM, Secure Boot, HVCI. |
| Licencias | Estado de activación, clave OEM/parcial (enmascarada), KMS. |
| Seguridad | Defender, firewall, exclusiones, SMBv1, RDP, UAC, LSA, certificados raíz. |
| Privacidad | Nivel de telemetría, ID de publicidad, Timeline, ubicación. |
| Hardware | CPU, RAM por ranura, GPU, temperaturas, batería. |
| Almacenamiento | Discos, salud SMART, volúmenes, espacio libre, basura. |
| Red | Adaptadores, MAC, IP, gateway, DNS, Wi-Fi, resultados de ping. |
| Procesos | Top CPU/RAM, líneas de comando, inicio, servicios. |
| Cuentas | Usuarios locales, administradores, hotfixes, PATH. |
| Persistencia | Tareas programadas, shares, proxy, hosts. |
| Programas | Inventario instalado. |

---

## 3. Enmascarado

### Cómo funciona

Los valores sensibles se generan con `Mask-Secret` y `Make-SecretHtml`:

- Seriales: se conservan los últimos 4 caracteres.
- Claves de producto: formato `XXXXX-XXXXX-XXXXX-XXXXX-<últimos 5>`.
- Otros secretos: se conservan los últimos `N` caracteres.

En el HTML se renderizan como:

```html
<span class="secret-val" data-raw="valor-real" data-masked="valor-enmascarado">valor-enmascarado</span>
```

### Toggle de privacidad

- Por defecto se muestra el valor enmascarado.
- El botón **Privacidad** alterna entre enmascarado y real.
- Los botones **Copiar** permiten copiar el valor completo de forma explícita.

### Importante

El valor real **sí está** en el HTML (en `data-raw`) para permitir el toggle. Si el HTML se comparte, un tercero técnico podría extraerlo. Si necesitas compartir un reporte sin secretos, revisa o elimina esos campos antes.

---

## 4. API key de IA

### Modo manual (default)

- Se ingresa en el panel IA del HTML.
- No se escribe en el HTML ni en el `.bat`.
- Opcionalmente se guarda en `localStorage` del navegador.
- Se envía solo a `generativelanguage.googleapis.com`.

### Modo embebido

- Se elige en el menú del `.bat`.
- Se inserta en el HTML generado.
- Cualquiera con acceso al HTML puede extraerla.
- **No compartas** ese archivo.
- Rótala si se filtró.

### Lo que nunca hace

- No lee ningún archivo `.env`.
- No lee ningún `.env`.
- No incluye la key en el prompt.
- No la envía a terceros.

---

## 5. Envío a la IA

- Solo ocurre al pulsar **Enviar a Gemini**.
- Se envía el texto del alcance elegido y tu instrucción.
- El texto respeta el estado del toggle de privacidad.
- Si el toggle está en **OFF**, se envían los valores reales.
- La respuesta se escapa antes de insertarse en el DOM.

### Recomendaciones

- Usa el alcance “Solo alertas + recomendaciones”.
- Mantén la privacidad en **ON** si el equipo no es tuyo.
- Revisa el prompt antes de enviarlo.
- Usa “Copiar prompt” si prefieres control manual.

---

## 6. Superficie de riesgo

| Riesgo | Mitigación |
|---|---|
| Reporte con seriales/claves | Enmascarado por defecto; revisar antes de compartir. |
| HTML con key embebida | No compartir; rotar key; usar modo manual. |
| `localStorage` en equipo compartido | No marcar “Recordar key”; limpiar datos del navegador. |
| Ejecutar comandos sugeridos sin criterio | Validar cada comando; hacer backup. |
| Falsos positivos/negativos | El reporte es orientativo; complementar con otras herramientas. |
| IA con datos confidenciales | Política de la organización; usar “Copiar prompt” en entorno aprobado. |

---

## 7. Qué no hace la herramienta

- No elimina archivos.
- No desinstala programas.
- No cambia políticas ni claves.
- No envía telemetría propia.
- No descarga binarios.
- No se actualiza sola.
- No requiere una cuenta.

---

## 8. Recomendaciones de uso seguro

1. Ejecuta el `.bat` desde una fuente confiable.
2. Verifica el hash si lo recibiste por correo/USB.
3. No lo ejecutes en equipos de terceros sin autorización.
4. Revisa el reporte antes de compartirlo.
5. Si embebiste una key, no distribuyas ese HTML.
6. Guarda los reportes en una carpeta con permisos adecuados.
7. Elimina reportes antiguos con datos sensibles.
8. Usa una key de IA con cuotas/restricciones.
9. Ante dudas, usa “Copiar prompt” en lugar de la API.

---

## 9. Cumplimiento y entornos corporativos

Antes de usar la herramienta en una organización:

- Verifica la política de recopilación de datos.
- Confirma si se permite enviar información a servicios de IA externos.
- Ajusta el alcance de la IA o desactívala.
- Documenta el uso y el almacenamiento de reportes.
- Considera anonimizar nombres de equipo/usuario si el reporte se comparte.

La herramienta no incluye un modo de anonimización total; el enmascarado cubre seriales y claves, no nombres de usuario/equipo.
