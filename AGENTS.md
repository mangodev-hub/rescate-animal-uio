# AGENTES.MD - Contexto, Requerimientos y Skills del Proyecto

## 1. Información General
- **Proyecto:** Plataforma PWA de Reporte y Rescate Animal en Quito
- **Desarrollador Responsable:** Carlos Puente
- **Arquitectura:** Hexagonal (Ports & Adapters) en Backend | Feature-Sliced Design en Frontend PWA.

## 2. Requerimientos de Software Activos (Alcance Entrega 1: RF01 - RF03 / HU01 - HU03)
- **RF01 (HU01 - Registro e Inicio de Sesión con Rol):**
  - Roles: `CIUDADANO`, `RESCATISTA`, `FUNDACION`, `ADMIN`.
  - Si se registra como `RESCATISTA` o `FUNDACION`, exige teléfono y zona de atención (`coverageZone`), y queda en estado `PENDIENTE_VERIFICACION`.
  - Los rescatistas en `PENDIENTE_VERIFICACION` reciben `HTTP 403 Forbidden` al intentar acceder al panel de rescate.
  - Autenticación local (email/password con Bcrypt salt 10) y social (Google y Facebook) retornando JWT.
- **RF02 (HU02 - Reporte Rápido con Foto sin Cuenta):**
  - El reporte inicia adjuntando una foto desde cámara o galería/drag-and-drop.
  - No requiere iniciar sesión (público/anónimo).
  - Solo acepta formatos `image/jpeg` e `image/png` (prohibido videos u otros formatos).
  - Muestra recomendaciones de seguridad y permite previsualizar o cambiar la foto antes de continuar.
- **RF03 (HU03 - Validación de Fotos sin Animal con IA):**
  - Al cargar la foto, el backend verifica mediante un puerto de visión (`AnimalDetectionPort`) si contiene un animal.
  - Si no detecta un animal, devuelve advertencia al cliente para mostrar opciones: «Cambiar foto» o «Continuar de todos modos».
  - Si el usuario elige «Continuar de todos modos», el reporte se persiste con estado `POR_VERIFICAR`.
  - El rescatista verificado puede filtrar reportes `POR_VERIFICAR` y descartarlos con el motivo `'no es un animal'`.

## 3. Skills de Agentes (Antigravity / Argon)
- **Skill 1 (`hexagonal-scaffolder`):** Todo caso de uso en `apps/backend` debe separar interfaz del puerto (`application/ports`) de su adaptador (`infrastructure/adapters`).
- **Skill 2 (`security-auditor`):** Verificar que ningún endpoint de rescatista quede expuesto sin los middlewares `authenticateJWT` y `requireVerifiedRescuer`.