# RF11 (HU11 / RR-011) — Atención del Caso, Cambio de Estado y Bitácora

## 1. Descripción General
- **ID Requerimiento:** RF11 (`RR-011`)
- **ID Product Backlog / Sprint Backlog:** `PB011` / `S3.1`
- **Historia de Usuario:** HU11 — Atención del Caso, Cambio de Estado y Bitácora
- **Usuario:** Rescatista / Fundación
- **Prioridad del Negocio:** Alta
- **Riesgo para el Desarrollo:** Baja
- **Desarrollador Responsable:** Carlos Puente

> **Como** rescatista o fundación verificada,  
> **quiero** asignarme un caso, actualizar su estado y registrar notas de bitácora,  
> **para** mantener trazabilidad del rescate e informar el avance al ciudadano que reportó.

---

## 2. Enunciado del Requerimiento (`RR-011`) y Alcance

Desde la ficha de cada caso en el panel de rescate (protegido por `authenticateJWT` + `requireVerifiedRescuer`):
1. **Autoasignación (`PATCH /api/v1/rescuer/reports/:id/assign`):** Permite usar **`Asignarme este caso`**, guardando `assigned_to_id` y `assigned_at` para que el caso aparezca en la pestaña **`Asignados`**.
2. **Descarte de falsos positivos (`PATCH /api/v1/rescuer/reports/:id/discard`):** Para reportes `POR_VERIFICAR` con *«Descartar: no es un animal»*.
3. **Cambio de estado (`PATCH /api/v1/rescuer/reports/:id/status`):** Avance unidireccional (`Reportado → En ruta → Rescatado → Cerrado`) con nota opcional.
4. **Bitácora inmutable (`POST /api/v1/rescuer/reports/:id/notes`):** Permite escribir y **`Guardar nota`** manteniendo el estado actual. Cada acción inserta un registro en `report_notes` con fecha, hora y `author_id`, reflejándose inmediatamente en la consulta pública (`HU08`). No incluye informes clínicos veterinarios.

---

## 3. Criterios de Aceptación (`HU11`)

- **CA01 — Asignación operativa:** El rescatista debe poder asignarse un caso abierto y visualizarlo en la pestaña *«Asignados»*.
- **CA02 — Transición y bitácora inmutable:** El sistema debe permitir avanzar estados y registrar notas con fecha y usuario responsable en PostgreSQL.
- **CA03 — Visibilidad pública:** El nuevo estado y la última nota deben reflejarse inmediatamente en la consulta pública por código.
- **CA04 — Control de acceso estricto:** Solo usuarios con rol `RESCATISTA`, `FUNDACION` (en estado `ACTIVO`) o `ADMIN` pueden ejecutar estas acciones; en caso contrario el servidor responde **`HTTP 403 Forbidden`**.
