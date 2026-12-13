# RF06 (HU06 / RR-006) — Aviso de Posible Duplicado al Reportar

## 1. Descripción General
- **ID Requerimiento:** RF06 (`RR-006`)
- **ID Product Backlog / Sprint Backlog:** `PB006` / `S2.4` (28H)
- **Historia de Usuario:** HU06 — Aviso de Posible Duplicado al Reportar
- **Usuario:** Ciudadano
- **Prioridad del Negocio:** Muy Alta
- **Riesgo para el Desarrollo:** Alta
- **Desarrollador Responsable:** Carlos Puente

> **Como** ciudadano que reporta un animal en riesgo,  
> **quiero** que el sistema me avise si ya existe un reporte cercano del mismo animal,  
> **para** evitar reportes repetidos del mismo caso y sumar mi información al reporte existente.

---

## 2. Enunciado del Requerimiento (`RR-006`) y Alcance

Para el aviso de posible duplicado al reportar se requiere:
1. **Filtro Espacio-Temporal Configurable:**
   - Al registrar o confirmar la ubicación del incidente, el backend busca reportes activos cercanos y recientes empleando:
     - **Proximidad geográfica:** Cálculo de distancia mediante la **fórmula de Haversine** dentro de un radio configurable.
     - **Proximidad temporal:** Reportes generados dentro de una ventana de tiempo configurable.
2. **Similitud Semántica de la Descripción:**
   - Calcular la similitud semántica entre las descripciones textuales de los reportes candidatos mediante la **similitud del coseno**.
3. **Interfaz de Verificación Ciudadana (`¿Es este animal?`):**
   - Si el motor detecta un posible duplicado dentro de los umbrales configurados, muestra al usuario el aviso **«¿Es este animal?»** presentando:
     - Distancia aproximada al reporte existente.
     - Tiempo transcurrido desde que fue reportado.
     - Descripción (y referencia visual) del reporte existente.
   - Presenta dos opciones de decisión:
     - **«Sí, es el mismo»:** El nuevo reporte se asocia/une al caso existente, incrementando el contador de reportes vinculados sin duplicar la alerta operativa.
     - **«No, es otro»:** El reporte se registra como un caso nuevo e independiente.
   - **Privacidad de códigos de seguimiento:** El endpoint público `POST /api/v1/reports/check-duplicates` no expone el `trackingCode` de los candidatos cercanos para evitar la enumeración de casos ajenos (coherente con HU08). Tampoco permite asociar reportes nuevos a casos ya cerrados o descartados (`HTTP 409 Conflict`).

---

## 3. Criterios de Aceptación (`HU06`)

- **CA01 — Detección Espacio-Temporal:** El sistema debe mostrar el aviso cuando exista un reporte dentro del radio geográfico y la ventana de tiempo configurados.
- **CA02 — Información Contextual del Candidato:** El aviso debe indicar la distancia, el tiempo transcurrido y la descripción del reporte existente.
- **CA03 — Asociación o Creación Independiente:** Si el usuario elige «Sí, es el mismo», el reporte debe asociarse al caso existente; si elige «No, es otro», debe crearse como un caso independiente.

---

## 4. Tareas de Implementación (`Sprint Backlog S2.4`)

- Implementación del filtro de distancia de Haversine y ventana de tiempo configurable en el backend (siguiendo arquitectura hexagonal mediante puerto/adaptador de detección de duplicados).
  - **Preselección en PostGIS:** `PrismaDuplicateDetectionAdapter` busca en la base los reportes activos, principales y recientes con `ST_DWithin(location, punto, radio)`, apoyado en el índice GIST de la columna `location`.
  - **Puntaje en el dominio:** `domain/duplicates.ts` (`rankDuplicateCandidates`) calcula la distancia exacta con Haversine, la similitud del coseno y el puntaje combinado (cercanía, recencia y texto). Así la regla es la misma en producción y en las pruebas.
- Cálculo de similitud del coseno sobre la descripción textual del reporte.
- Modal/pantalla interactiva «¿Es este animal?» en el flujo de reporte del frontend.
- Lógica de asociación al caso principal (`parentReportId` / reportes unidos) o creación de caso independiente en PostgreSQL.

