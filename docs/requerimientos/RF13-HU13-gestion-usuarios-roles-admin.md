# RF13 (HU13 / RR-013) — Gestión de Usuarios y Roles

## 1. Descripción General
- **ID Requerimiento:** RF13 (`RR-013`)
- **ID Product Backlog / Sprint Backlog:** `PB013` / `S3.2`
- **Historia de Usuario:** HU13 — Gestión de Usuarios y Roles
- **Usuario:** Administrador
- **Prioridad del Negocio:** Media
- **Riesgo para el Desarrollo:** Baja
- **Desarrollador Responsable:** Carlos Puente

> **Como** administrador de la plataforma,  
> **quiero** ver los usuarios registrados, verificar las cuentas de rescate y editar sus roles,  
> **para** garantizar que solo el personal autorizado atienda casos y modifique su estado.

---

## 2. Enunciado del Requerimiento (`RR-013`) y Alcance

El módulo de **Usuarios y roles** dentro de `/admin` (protegido exclusivamente por `authenticateJWT` + `requireAdmin` en Express/TypeScript) permite:
1. **Listar cuentas (`GET /api/v1/admin/accounts`):** Con filtros para cuentas de rescate (`Pendientes`, `Verificadas`, `Solo rescate`) y vista completa de todos los usuarios registrados (`Todos` mediante `?includeAll=true`), mostrando nombre, correo, rol (`CIUDADANO`, `RESCATISTA`, `FUNDACION`, `ADMIN`), estado (`Activa` / `Pendiente`) y número de reportes.
2. **Verificar o retirar verificación (`PATCH /api/v1/admin/accounts/:id/status`):** Activa cuentas de rescatistas o fundaciones en estado `PENDIENTE_VERIFICACION` (o revoca su acceso al panel operativo en tiempo real).
3. **Editar rol (`PATCH /api/v1/admin/accounts/:id/role`):** Permite cambiar el rol de cualquier usuario registrado mediante la acción **`Editar rol`**, impidiendo que el propio administrador se revoque su rol `ADMIN` por error (`HTTP 409`).

---

## 3. Criterios de Aceptación (`HU13`)

- **CA01 — Listado con rol y estado:** El administrador debe visualizar la lista de usuarios registrados junto con su rol y estado actual.
- **CA02 — Verificación y edición de rol:** El administrador debe poder aprobar cuentas de rescate pendientes y modificar el rol de un usuario.
- **CA03 — Restricción estricta de acceso:** Cualquier petición de un usuario sin rol `ADMIN` activo a `/api/v1/admin/*` debe recibir **`HTTP 403 Forbidden`**.
