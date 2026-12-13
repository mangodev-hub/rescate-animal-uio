# RF10 (HU10 / RR-010) — Revisión y Unión de Posibles Duplicados

## 1. Descripción General
- **ID Requerimiento:** RF10 (`RR-010`)
- **ID Product Backlog / Sprint Backlog:** `PB010` / `S3.1`
- **Historia de Usuario:** HU10 — Revisión y Unión de Posibles Duplicados
- **Usuario:** Rescatista / Fundación
- **Prioridad del Negocio:** Alta
- **Riesgo para el Desarrollo:** Alta
- **Desarrollador Responsable:** Carlos Puente

> **Como** rescatista o fundación verificada,  
> **quiero** revisar los reportes que podrían ser el mismo animal y decidir si se unen o se mantienen separados,  
> **para** evitar enviar varios equipos al mismo caso y optimizar los recursos de rescate.

---

## 2. Enunciado del Requerimiento (`RR-010`) y Alcance

1. La pestaña **`Posibles duplicados`** (`GET /api/v1/rescuer/duplicates`) evalúa pares de casos principales activos que superen los umbrales configurados (`system_config`):
   - **Distancia de Haversine** $\le$ `duplicateRadiusMeters`.
   - **Diferencia de tiempo** $\le$ `duplicateWindowMinutes`.
   - **Similitud del coseno** sobre descripciones normalizadas $\ge$ `duplicateMinTextSimilarity` (si ambas tienen texto comparable).
2. Excluye automáticamente los pares previamente marcados como *«Son distintos»* en `dismissed_duplicate_pairs`.
3. Presenta cada par con su tiempo, sector, distancia en metros y porcentaje de similitud textual, ofreciendo los botones **`Unir reportes`** (`POST /api/v1/rescuer/duplicates/merge`) y **`Son distintos`** (`POST /api/v1/rescuer/duplicates/dismiss`).
4. Los casos consolidados heredan la gravedad más alta (`maxSeverity`), combinan condiciones, reasignan reportes hijos e incrementan `linkedReportsCount` mediante trigger. No incluye comparación visual automática de fotografías.

---

## 3. Criterios de Aceptación (`HU10`)

- **CA01 — Umbrales configurados:** El sistema debe mostrar pares candidatos únicamente cuando la correlación espacio-temporal y semántica cumpla los umbrales vigentes.
- **CA02 — Métricas visibles en el par:** El panel debe indicar la distancia entre reportes, la diferencia de tiempo y el nivel de similitud del texto.
- **CA03 — Consolidación o descarte:** Al elegir *«Unir reportes»*, debe consolidarlos en un solo caso; al elegir *«Son distintos»*, debe descartar la sugerencia para no volver a mostrarla.
