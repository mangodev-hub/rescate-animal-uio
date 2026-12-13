# RF09 (HU09 / RR-009) — Panel de Rescate con Priorización de Casos

## 1. Descripción General
- **ID Requerimiento:** RF09 (`RR-009`)
- **ID Product Backlog / Sprint Backlog:** `PB009` / `S3.1`
- **Historia de Usuario:** HU09 — Panel de Rescate con Priorización de Casos
- **Usuario:** Rescatista / Fundación
- **Prioridad del Negocio:** Muy Alta
- **Riesgo para el Desarrollo:** Media
- **Desarrollador Responsable:** Carlos Puente

> **Como** rescatista o fundación verificada,  
> **quiero** ver los casos ordenados por prioridad, con su gravedad, tiempo y distancia hasta mi posición,  
> **para** atender primero los casos más urgentes y optimizar los tiempos de respuesta.

---

## 2. Enunciado del Requerimiento (`RR-009`) y Alcance

El panel de rescate (`GET /api/v1/rescuer/reports`, protegido por `authenticateJWT` + `requireVerifiedRescuer`) debe:
1. Mostrar las pestañas **`Por prioridad`**, **`Asignados`**, **`Posibles duplicados`**, **`Por verificar`** y **`Todos`**.
2. Mostrar en cada tarjeta: número de orden (`#1`, `#2`…), título/descripción, sector, tiempo transcurrido, cantidad de reportes unidos, nivel de gravedad con color distintivo (`Urgente` rojo ladrillo, `Necesita ayuda` terracota/ámbar, `Estable` verde), distancia desde la posición del rescatista y puntaje calculado.
3. Calcular en el *backend* (`computeMulticriteriaPriority` en `domain/reportLifecycle.ts`) el puntaje ponderado normalizado mediante **Modelo de Suma Ponderada (WSM)** usando los pesos vigentes definidos por el administrador en `system_config`:
   $$\text{Puntaje} = 100 \times \left(w_1 \cdot \text{Gravedad} + w_2 \cdot \text{Antigüedad} + w_3 \cdot \text{Distancia}\right)$$
4. Incrementar dinámicamente el factor de antigüedad conforme pasan las horas (horizonte de 24 h) para evitar que ningún caso quede rezagado indefinidamente (*anti-inanición*). No calcula rutas de navegación paso a paso.

---

## 3. Criterios de Aceptación (`HU09`)

- **CA01 — Listado ordenado por puntaje multicriterio:** El sistema debe listar los casos pendientes ordenados de mayor a menor puntaje de prioridad y mostrar el puntaje del caso.
- **CA02 — Identificación visual y distancia:** Cada caso debe mostrar su nivel de gravedad con un color distintivo y la distancia en metros/kilómetros desde el rescatista (cuando comparte ubicación).
- **CA03 — Envejecimiento dinámico y pesos configurables:** El puntaje debe aumentar con la antigüedad y usar los pesos vigentes (`w1`, `w2`, `w3`) definidos por el administrador (`HU12`).
