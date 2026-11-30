# Documentación de Requerimientos — Rescate Animal UIO

Bienvenido a la documentación técnica y funcional del proyecto **Plataforma Web Georreferenciada con Detección Inteligente de Alertas Duplicadas para el Reporte y Seguimiento de Fauna Urbana en Riesgo (DMQ - Quito)**.

## 1. Información General del Proyecto
- **Proyecto:** Plataforma PWA de Reporte y Rescate Animal en el Distrito Metropolitano de Quito (DMQ)
- **Institución:** Escuela Politécnica Nacional — Escuela de Formación de Tecnólogos (ESFOT)
- **Desarrollador Responsable:** Carlos Daniel Puente Castro
- **Directora:** Ing. Yadira Guissela Franco Rocha
- **Arquitectura Backend:** Arquitectura Hexagonal (*Ports & Adapters*) con Node.js, Express, TypeScript y Prisma ORM sobre **Supabase** (PostgreSQL + PostGIS, Auth y Storage).
- **Arquitectura Frontend:** App Flutter multiplataforma (Web/PWA, Android, iOS) en `apps/flutter_app` con **Clean Architecture** (capas `domain` / `data` / `presentation`, casos de uso, resultados tipados `Result<T>` e inyección de dependencias con `get_it`) y `flutter_map` sobre OpenStreetMap.

---

> **¿Cómo ejecutarlo?** Ver la [Guía de ejecución local](./GUIA-EJECUCION-LOCAL.md): instalación, cuentas de prueba y guion de demostración de RF01–RF08.

---

## 2. Índice de Requerimientos Funcionales (`RF01` – `RF08`) y No Funcionales

| Código | ID Tesis | Historia de Usuario | Prioridad | Iteración / Sprint | Estado Actual | Documento Detallado |
| :--- | :---: | :--- | :---: | :---: | :---: | :--- |
| **RF01** | `RR-001` | **HU01:** Registro e Inicio de Sesión con Rol | Alta | Sprint 1 (`S1.1` - 40H) | Implementado | [RF01-HU01-autenticacion-y-roles.md](./requerimientos/RF01-HU01-autenticacion-y-roles.md) |
| **RF02** | `RR-002` | **HU02:** Reporte Rápido con Foto sin Necesidad de Cuenta | Muy Alta | Sprint 1 (`S1.2` - 20H) | Implementado | [RF02-HU02-reporte-rapido-con-foto.md](./requerimientos/RF02-HU02-reporte-rapido-con-foto.md) |
| **RF03** | `RR-003` | **HU03:** Validación de Fotos sin Animal con IA | Media | Sprint 2 (`S2.3` - 24H) | Implementado | [RF03-HU03-validacion-ia-animales.md](./requerimientos/RF03-HU03-validacion-ia-animales.md) |
| **RF04** | `RR-004` | **HU04:** Ubicación Georreferenciada del Animal | Muy Alta | Sprint 1 (`S1.3` - 24H) | Implementado | [RF04-HU04-ubicacion-georreferenciada.md](./requerimientos/RF04-HU04-ubicacion-georreferenciada.md) |
| **RF05** | `RR-005` | **HU05:** Indicación de Gravedad y Condición del Animal | Alta | Sprint 1 (`S1.4` - 12H) | Implementado | [RF05-HU05-gravedad-y-condicion-animal.md](./requerimientos/RF05-HU05-gravedad-y-condicion-animal.md) |
| **RF06** | `RR-006` | **HU06:** Aviso de Posible Duplicado al Reportar | Muy Alta | Sprint 2 (`S2.4` - 28H) | Implementado | [RF06-HU06-aviso-posible-duplicado.md](./requerimientos/RF06-HU06-aviso-posible-duplicado.md) |
| **RF07** | `RR-007` | **HU07:** Código de Seguimiento y Confirmación del Reporte | Alta | Sprint 2 (`S2.1` - 16H) | Implementado | [RF07-HU07-codigo-seguimiento-y-confirmacion.md](./requerimientos/RF07-HU07-codigo-seguimiento-y-confirmacion.md) |
| **RF08** | `RR-008` | **HU08:** Consulta del Estado del Reporte por Código | Alta | Sprint 2 (`S2.2` - 16H) | Implementado | [RF08-HU08-consulta-estado-por-codigo.md](./requerimientos/RF08-HU08-consulta-estado-por-codigo.md) |
| **RNF** | — | Requerimientos No Funcionales, Arquitectura y API | Alta | Transversal | Implementado | [requerimientos-no-funcionales-y-arquitectura.md](./requerimientos/requerimientos-no-funcionales-y-arquitectura.md) |

---

## 3. Resumen de Funcionalidades por Requerimiento

1. **RF01 (`RR-001` / `HU01`) — Registro e Inicio de Sesión con Rol:**
   - Roles `CIUDADANO`, `RESCATISTA`, `FUNDACION` y `ADMIN`.
   - Cuentas de rescate requieren teléfono y zona de atención (`coverageZone`) e inician en estado `PENDIENTE_VERIFICACION` con bloqueo `HTTP 403` al panel de rescate hasta su validación.
   - Autenticación con **Supabase Auth**: correo y contraseña (`bcrypt` + `JWT` ES256) con verificación del correo, social (`Google`, `Facebook`) y sesiones anónimas para reportar sin cuenta. Configuración en [SUPABASE-CONFIGURACION.md](./SUPABASE-CONFIGURACION.md).

2. **RF02 (`RR-002` / `HU02`) — Reporte Rápido con Foto sin Cuenta:**
   - Captura anónima o identificada iniciando con una fotografía desde cámara (`image_picker`, cámara trasera), galería o arrastre de archivos.
   - Acepta exclusivamente `image/jpeg` e `image/png` (hasta 8 MB), mostrando recomendaciones de seguridad y previsualización antes del formulario.

3. **RF03 (`RR-003` / `HU03`) — Validación de Fotos sin Animal con IA:**
   - Verificación con modelo de visión local **CLIP** (`SmartVisionAdapter` implementando `AnimalDetectionPort`).
   - Advertencia con opciones «Cambiar foto» o «Continuar de todos modos» (marcando el caso como `POR_VERIFICAR`) y opción de descarte por rescatistas verificados.

4. **RF04 (`RR-004` / `HU04`) — Ubicación Georreferenciada del Animal:**
   - Detección automática GPS HTML5 («Ubicación detectada») y visor **flutter_map / OpenStreetMap** con pin movible (pantalla completa en móvil).
   - Geocodificación inversa del sector/barrio de Quito (`NominatimGeocodingAdapter` implementando `GeocodingPort`) y persistencia de coordenadas y sector.

5. **RF05 (`RR-005` / `HU05`) — Indicación de Gravedad y Condición del Animal:**
   - Selección obligatoria del nivel de gravedad («¿Cómo se ve?»): `Estable` (camina bien), `Necesita ayuda` (flaco o cojea) o `Urgente` (herido o en peligro).
   - Selección opcional de una o varias condiciones («¿Qué le pasa?»): `Herido`, `Atropellado`, `Sin comida`, `Atrapado`.
   - Persistencia en el reporte para el cálculo de prioridad.

6. **RF06 (`RR-006` / `HU06`) — Aviso de Posible Duplicado al Reportar:**
   - Búsqueda de reportes cercanos y recientes mediante distancia de **Haversine** y ventana de tiempo configurables, combinada con **similitud del coseno** sobre las descripciones.
   - Muestra el aviso «¿Es este animal?» con distancia, tiempo transcurrido y descripción, permitiendo asociar el reporte («Sí, es el mismo») o crearlo como caso independiente («No, es otro»).

7. **RF07 (`RR-007` / `HU07`) — Código de Seguimiento y Confirmación del Reporte:**
   - Generación de un código alfanumérico único e irrepetible de **8 a 10 caracteres** al completar el reporte.
   - Pantalla de confirmación con opciones para copiar el código, compartir enlace directo por **WhatsApp**, «Ver el estado de mi reporte» y «Hacer otro reporte».

8. **RF08 (`RR-008` / `HU08`) — Consulta del Estado del Reporte por Código:**
   - Vista pública sin inicio de sesión para consultar el avance ingresando el código de seguimiento.
   - Muestra título, gravedad, tiempo transcurrido, línea de estados (`Reportado`, `En ruta`, `Rescatado`, `Cerrado`), última nota del rescatista y ubicación en el mapa, o un error claro si el código no existe.
