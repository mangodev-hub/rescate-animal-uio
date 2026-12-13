# RF07 (HU07 / RR-007) — Código de Seguimiento y Confirmación del Reporte

## 1. Descripción General
- **ID Requerimiento:** RF07 (`RR-007`)
- **ID Product Backlog / Sprint Backlog:** `PB007` / `S2.1` (16H)
- **Historia de Usuario:** HU07 — Código de Seguimiento y Confirmación del Reporte
- **Usuario:** Ciudadano (Anónimo)
- **Prioridad del Negocio:** Alta
- **Riesgo para el Desarrollo:** Baja
- **Desarrollador Responsable:** Carlos Puente

> **Como** ciudadano anónimo que envía un reporte,  
> **quiero** recibir un código único al enviar mi reporte y poder copiarlo o compartirlo,  
> **para** dar seguimiento al caso sin crear una cuenta ni entregar datos personales.

---

## 2. Enunciado del Requerimiento (`RR-007`) y Alcance

Para el código de seguimiento y la confirmación del reporte se requiere:
1. **Generación de Código Alfanumérico Único:**
   - Al enviar el reporte, el backend debe generar un código de seguimiento alfanumérico único e irrepetible de **8 a 10 caracteres**.
2. **Persistencia y Pantalla de Confirmación:**
   - Persistir el reporte junto con su código único en PostgreSQL.
   - Mostrar una pantalla de confirmación indicando que los rescatistas cercanos ya pueden visualizar el reporte.
   - *Restricción de alcance:* No se envían notificaciones por correo electrónico ni SMS a usuarios anónimos.
3. **Acciones de Difusión y Seguimiento Rápido:**
   - **«Copiar código»:** Copia el código alfanumérico al portapapeles del dispositivo con retroalimentación visual.
   - **«Compartir en WhatsApp»:** Genera y abre un enlace directo de WhatsApp con una URL que permite abrir el estado del caso directamente sin necesidad de digitar el código manualmente.
   - **«Ver el estado de mi reporte»:** Navega directamente a la vista de consulta de seguimiento con el código recién generado.
   - **«Hacer otro reporte»:** Reinicia el formulario para capturar un nuevo incidente.

---

## 3. Criterios de Aceptación (`HU07`)

- **CA01 — Generación de Código de 8 a 10 Caracteres:** El sistema debe generar y mostrar un código único de 8 a 10 caracteres alfanuméricos al completar el reporte.
- **CA02 — Copiado y Enlace Directo por WhatsApp:** El usuario debe poder copiar el código y compartir un enlace por WhatsApp que abra directamente el caso.
- **CA03 — Persistencia y Confirmación en Pantalla:** El sistema debe persistir el reporte en PostgreSQL y mostrar el mensaje de confirmación en pantalla con las acciones disponibles.

---

## 4. Tareas de Implementación (`Sprint Backlog S2.1`)

- Generador de código alfanumérico único (8 a 10 caracteres) indexado en el modelo `Report` de Prisma/PostgreSQL (`trackingCode @unique`).
- Pantalla de confirmación (`STEP_3_DONE`) mostrando el código e informando la alerta a rescatistas cercanos.
- Botones funcionales para copiar al portapapeles (`Clipboard` de Flutter), compartir por WhatsApp (`https://wa.me/?text=...` con enlace directo al caso), «Ver el estado de mi reporte» y «Hacer otro reporte».

