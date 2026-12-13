# RF12 (HU12 / RR-012) — Indicadores Operativos y Parametrización de Umbrales

## 1. Descripción General
- **ID Requerimiento:** RF12 (`RR-012`)
- **ID Product Backlog / Sprint Backlog:** `PB012` / `S3.2`
- **Historia de Usuario:** HU12 — Indicadores Operativos y Parametrización de Umbrales
- **Usuario:** Administrador
- **Prioridad del Negocio:** Media
- **Riesgo para el Desarrollo:** Baja
- **Desarrollador Responsable:** Carlos Puente

> **Como** administrador de la plataforma,  
> **quiero** ver indicadores de operación y ajustar los parámetros de detección de duplicados y de priorización,  
> **para** evaluar el desempeño del sistema y calibrar los algoritmos según la demanda de Quito.

---

## 2. Enunciado del Requerimiento (`RR-012`) y Alcance

El panel de administración (`/admin`, protegido por `authenticateJWT` + `requireAdmin`) incorpora:
1. **Indicadores operativos (`GET /api/v1/admin/metrics`):** Consultados directamente desde PostgreSQL (`PrismaReportRepository.getOperationalMetrics`):
   - **Tiempo medio de atención** (minutos transcurridos desde `reports.created_at` hasta la primera nota en `report_notes`).
   - **Casos resueltos** (`RESCATADO`, `CERRADO`, `RESUELTO`) frente al total de casos principales.
   - **Duplicados detectados** (`parent_report_id IS NOT NULL`).
   - **Alertas críticas abiertas** (`status IN ('REPORTADO', 'EN_RUTA') AND severity = 'URGENTE'`).
   - **Zonas de mayor incidencia** (top sectores por cantidad de reportes).
2. **Parametrización (`GET` y `PATCH /api/v1/admin/config`):** Formulario persistido en la tabla **`system_config`** para editar:
   - Radio de distancia en metros (`20` a `10 000 m`).
   - Ventana de tiempo en minutos (`5` a `43 200 min`).
   - Umbral mínimo de similitud del texto (`0` a `1`).
   - Pesos de priorización (`weightSeverity`, `weightAge`, `weightDistance`), normalizados automáticamente a suma `1.0` al usar **`Guardar parámetros`**.
   - Los cambios aplican de inmediato en `CheckDuplicates`, `ListDuplicatePairs` y `ListRescuerReports`.

---

## 3. Criterios de Aceptación (`HU12`)

- **CA01 — Indicadores desde base relacional:** El panel debe calcular y mostrar las métricas mediante consultas reales a PostgreSQL.
- **CA02 — Persistencia de configuración:** El administrador debe poder modificar los umbrales y pesos y guardarlos en la tabla `system_config`.
- **CA03 — Efecto inmediato:** Las nuevas evaluaciones de duplicados y priorizaciones deben utilizar de inmediato los parámetros actualizados.
