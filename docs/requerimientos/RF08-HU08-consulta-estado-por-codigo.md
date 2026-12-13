# RF08 (HU08 / RR-008) — Consulta del Estado del Reporte por Código

## 1. Descripción General
- **ID Requerimiento:** RF08 (`RR-008`)
- **ID Product Backlog / Sprint Backlog:** `PB008` / `S2.2` (16H)
- **Historia de Usuario:** HU08 — Consulta del Estado del Reporte por Código
- **Usuario:** Ciudadano (Anónimo)
- **Prioridad del Negocio:** Alta
- **Riesgo para el Desarrollo:** Baja
- **Desarrollador Responsable:** Carlos Puente

> **Como** ciudadano anónimo que realizó un reporte,  
> **quiero** ingresar mi código de seguimiento para ver el avance de mi reporte,  
> **para** saber si el animal está siendo atendido y cuándo llegará la ayuda.

---

## 2. Enunciado del Requerimiento (`RR-008`) y Alcance

Para la consulta del estado del reporte por código se requiere:
1. **Vista Pública de Consulta sin Inicio de Sesión:**
   - Proveer una interfaz pública accesible sin autenticación donde cualquier ciudadano pueda ingresar su código alfanumérico de seguimiento (o acceder directamente mediante el enlace compartido de `HU07`).
2. **Información Pública del Avance del Caso:**
   - Al consultar un código válido, el sistema debe mostrar exclusivamente la información pública del caso:
     - **Título / descripción** del caso.
     - **Nivel de gravedad** del animal.
     - **Tiempo transcurrido** desde que se registró el reporte.
     - **Línea de estados del ciclo de vida del rescate:** `Reportado` → `En ruta` → `Rescatado` → `Cerrado`.
     - **Última nota del rescatista** (bitácora pública de atención).
     - **Ubicación del caso en el mapa** (visor cartográfico con el punto/sector del incidente).
3. **Manejo Seguro de Códigos Inexistentes:**
   - Cuando se consulte un código que no exista, el sistema debe responder con un mensaje de error claro (`HTTP 404 Not Found`), sin exponer datos ni revelar información de otros reportes registrados.
4. **Actualización Inmediata:**
   - Los cambios de estado y notas registrados por el rescatista deben reflejarse inmediatamente al consultar el código.
   - **Refresco automático:** con un caso abierto en pantalla, la app vuelve a consultar el código cada **20 segundos** sin que la persona recargue, y avisa con un mensaje cuando cambia el estado o hay una nota nueva. Se pausa cuando la app pasa a segundo plano o se cambia de pestaña (al volver consulta enseguida), y se detiene cuando el caso queda cerrado, cancelado o descartado. Si un refresco falla por red, conserva lo último consultado y sigue reintentando. El backend responde con `Cache-Control: no-store` para no servir datos viejos. Implementación: `TrackingController` (`features/tracking/presentation/controllers`).
5. **Ciclo de vida que solo avanza:**
   - El rescatista puede avanzar el caso (y saltar pasos), pero no retrocederlo ni reabrir un caso `CERRADO` o `DESCARTADO`; tampoco puede actualizar un reporte unido a otro caso (RF06), sino el caso principal. Estos intentos responden `HTTP 409 Conflict`. La regla vive en `domain/reportLifecycle.ts` (`statusTransitionError`) y la app la replica en `nextCaseSteps` para ofrecer solo los estados válidos, incluido cerrar un caso «Rescatado».

---

## 3. Criterios de Aceptación (`HU08`)

- **CA01 — Visualización Completa de Estado Público:** Al ingresar un código válido, el sistema debe mostrar el estado actual del caso dentro de la línea de estados (`Reportado`, `En ruta`, `Rescatado`, `Cerrado`), la última nota del rescatista y la ubicación en el mapa.
- **CA02 — Error Claro para Códigos Inexistentes:** Si el código no existe, el sistema debe mostrar un mensaje de error claro sin revelar información de otros reportes.
- **CA03 — Reflejo Inmediato de Actualizaciones:** Los cambios de estado realizados por el rescatista deben reflejarse de inmediato en la consulta por código.

---

## 4. Tareas de Implementación (`Sprint Backlog S2.2`)

- Endpoint público `GET /api/v1/reports/track/:code` que retorna los campos públicos del caso y su bitácora/última nota.
- Vista pública en el frontend para búsqueda por código de seguimiento (con soporte de lectura automática por parámetro en la URL desde el enlace de WhatsApp).
- Componente de línea de tiempo de estados (`Reportado`, `En ruta`, `Rescatado`, `Cerrado`), visualización de la última nota del rescatista, mapa de ubicación del incidente y mensaje de error ante códigos no encontrados.

