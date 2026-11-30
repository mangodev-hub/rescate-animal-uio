# RF05 (HU05 / RR-005) — Indicación de Gravedad y Condición del Animal

## 1. Descripción General
- **ID Requerimiento:** RF05 (`RR-005`)
- **ID Product Backlog / Sprint Backlog:** `PB005` / `S1.4` (12H)
- **Historia de Usuario:** HU05 — Indicación de Gravedad y Condición del Animal
- **Usuario:** Ciudadano
- **Prioridad del Negocio:** Alta
- **Riesgo para el Desarrollo:** Baja
- **Desarrollador Responsable:** Carlos Puente

> **Como** ciudadano que reporta un animal en riesgo,  
> **quiero** indicar cómo se ve el animal y qué le pasa,  
> **para** que los rescatistas conozcan su estado aparente y puedan priorizar la atención.

---

## 2. Enunciado del Requerimiento (`RR-005`) y Alcance

Para la indicación de gravedad y condición del animal se requiere:
1. **Selección obligatoria de nivel de gravedad (`¿Cómo se ve?`):**
   - Exigir la selección de uno de los tres niveles de gravedad antes de permitir el envío del reporte:
     - **Estable:** *camina bien*
     - **Necesita ayuda:** *flaco o cojea*
     - **Urgente:** *herido o en peligro*
2. **Selección opcional de condiciones (`¿Qué le pasa?`):**
   - Permitir la selección opcional de una o varias condiciones observadas en el animal:
     - `Herido`
     - `Atropellado`
     - `Sin comida`
     - `Atrapado`
   - *Restricción de alcance:* La selección se basa en la observación ciudadana superficial; no incluye ni reemplaza un diagnóstico veterinario.
3. **Persistencia para Priorización Multicriterio:**
   - Guardar el nivel de gravedad y las condiciones seleccionadas dentro del registro del reporte en PostgreSQL para que estén disponibles en el cálculo algorítmico de prioridad de rescate.

---

## 3. Criterios de Aceptación (`HU05`)

- **CA01 — Obligatoriedad del Nivel de Gravedad:** El sistema debe exigir la selección de un nivel de gravedad (`Estable`, `Necesita ayuda` o `Urgente`) antes de enviar el reporte.
- **CA02 — Selección Múltiple Opcional de Condiciones:** El sistema debe permitir seleccionar de forma opcional una o varias condiciones del animal (`Herido`, `Atropellado`, `Sin comida`, `Atrapado`).
- **CA03 — Persistencia y Disponibilidad para Priorización:** La gravedad y las condiciones seleccionadas deben guardarse en el reporte y estar disponibles para el cálculo de prioridad en el backend.

---

## 4. Tareas de Implementación (`Sprint Backlog S1.4`)

- Selector interactivo de gravedad (`Estable`, `Necesita ayuda`, `Urgente`) en el paso 2 del formulario de reporte.
- Selector multiselección opcional de condiciones (`Herido`, `Atropellado`, `Sin comida`, `Atrapado`).
- Validación en cliente y servidor (rechazo `HTTP 400` si no se especifica gravedad) y persistencia en la entidad `Report` de PostgreSQL/Prisma.

