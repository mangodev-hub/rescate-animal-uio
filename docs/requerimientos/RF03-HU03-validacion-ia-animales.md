# RF03 (HU03) — Validación de Fotos sin Animal con IA

## 1. Descripción General
- **ID Requerimiento:** RF03
- **Historia de Usuario:** HU03 — Validación de Fotos sin Animal con IA
- **Prioridad:** Alta
- **Estado:** Implementado

> **Como** sistema de recepción de reportes y rescatista verificado,  
> **quiero** que las fotografías subidas sean analizadas automáticamente con Inteligencia Artificial para detectar si contienen un animal,  
> **para** advertir al ciudadano ante fotos confusas o irrelevantes, marcar casos dudosos como «por verificar» y permitir a los rescatistas descartar reportes falsos con el motivo `'no es un animal'`.

---

## 2. Reglas de Negocio y Especificación Funcional

1. **Arquitectura Hexagonal para Visión Artificial:**
   - **Puerto (`AnimalDetectionPort`):** Define el contrato `detectAnimal(fileBuffer, originalName, mimeType)` que retorna `{ hasAnimal, confidence, label }`.
   - **Adaptador (`SmartVisionAdapter`):** Implementa la clasificación de imágenes *zero-shot* ejecutando localmente el modelo **CLIP** (`Xenova/clip-vit-base-patch32` vía `@huggingface/transformers`).
   - Evalúa etiquetas positivas de animales (`dog/puppy`, `cat/kitten`, `bird/horse/cow/wild animal`) frente a etiquetas negativas (`person/selfie`, `room/furniture`, `street/car/building`, `screenshot/text`, `cartoon/drawing/emoji/sticker/meme`).
   - Exige un umbral mínimo (`ANIMAL_THRESHOLD = 0.60`) y un margen de ventaja sobre etiquetas negativas (`ANIMAL_MARGIN = 0.12`) para evitar falsos positivos con dibujos, memes o personas.

2. **Integridad del Resultado de IA en el Servidor:**
   - El resultado de detección se registra en la tabla `photo_uploads` (`PrismaPhotoUploadRepository`) con un TTL configurable (`PHOTO_TTL_MINUTES`, `120` minutos por defecto), validación de pertenencia por sesión (`uploaderKey` / `uploaderId`), reserva atómica (`consumedAt`) y limpieza periódica de fotos huérfanas (`CleanupOrphanPhotos`).
   - El cliente no puede falsificar el estado de verificación: el servidor determina `verificationStatus` a partir de su propio registro persistido.

3. **Flujo de Advertencia al Usuario:**
   - Si `isAnimalDetected` es `false`, el frontend despliega un diálogo modal de advertencia informando que no se detectó un animal en la imagen y ofreciendo dos opciones:
     - **«Cambiar foto»:** Reinicia la selección para adjuntar una imagen más clara.
     - **«Continuar de todos modos»:** Permite completar el formulario de reporte, mostrando una insignia indicando que la foto quedará marcada como **«por verificar»**.

4. **Estados de Verificación (`VerificationStatus`):**
   - `VERIFICADO`: La IA detectó un animal con confianza suficiente y el usuario no forzó una foto rechazada.
   - `POR_VERIFICAR`: La IA no detectó un animal (o no pudo analizar la imagen) y el usuario eligió «Continuar de todos modos».
   - `DESCARTADO`: Un rescatista verificado revisó el reporte y lo descartó.

5. **Revisión y Descarte por Rescatista Verificado:**
   - En el **Panel de Rescatista Verificado**, los usuarios con rol `RESCATISTA`, `FUNDACION` o `ADMIN` y estado `ACTIVO` pueden:
     - Filtrar la bandeja para ver únicamente los reportes con estado `POR_VERIFICAR` (`GET /api/v1/rescuer/reports?filter=POR_VERIFICAR`).
     - Visualizar la etiqueta detectada por la IA y el porcentaje de confianza.
     - Descartar un reporte (`PATCH /api/v1/rescuer/reports/:id/discard`), cambiando su estado a `DESCARTADO` y registrando el motivo `'no es un animal'`.
   - Solo se pueden descartar reportes **`POR_VERIFICAR` que siguen abiertos**: descartar uno verificado, uno ya descartado o uno cerrado responde `HTTP 409 Conflict`, y uno inexistente `HTTP 404`. El panel solo muestra el botón «No es un animal» cuando el descarte está permitido.

---

## 3. Criterios de Aceptación

- **CA01 — Detección Positiva:** Al subir una foto clara de un perro o gato, el endpoint `/api/v1/reports/upload-photo` responde con `isAnimalDetected: true` y `warning: null`, guardando el reporte posterior con `verificationStatus = VERIFICADO`.
- **CA02 — Advertencia ante Foto sin Animal:** Al subir una foto de un objeto, paisaje o persona, el backend retorna `isAnimalDetected: false` y el mensaje de advertencia; el frontend muestra el modal con los botones «Cambiar foto» y «Continuar de todos modos».
- **CA03 — Persistencia como `POR_VERIFICAR`:** Si el usuario selecciona «Continuar de todos modos» y envía el reporte, este se almacena en la base de datos con `verificationStatus = POR_VERIFICAR`.
- **CA04 — Filtro y Descarte por Rescatista:** Un rescatista verificado puede filtrar los reportes `POR_VERIFICAR` y descartarlos; tras el descarte, el reporte queda con `verificationStatus = DESCARTADO` y `discardReason = "no es un animal"`.

---

## 4. Componentes Técnicos Relacionados

- **Puerto:** `apps/backend/src/application/ports/AnimalDetectionPort.ts` (y `PhotoPorts.ts` / `PrismaPhotoUploadRepository.ts` para el registro persistente en `photo_uploads`).
- **Adaptador:** `apps/backend/src/infrastructure/adapters/SmartVisionAdapter.ts`
- **Reglas y casos de uso:** `domain/report.ts` (`discardError`), `application/use-cases/reports/UploadReportPhoto.ts`, `application/use-cases/rescuer/DiscardReport.ts` y `ListRescuerReports.ts`.
- **Endpoints (`apps/backend/src/infrastructure/http/routes/`):**
  - `POST /api/v1/reports/upload-photo`
  - `POST /api/v1/reports`
  - `GET /api/v1/rescuer/reports` (protegido con `authenticateJWT` + `requireVerifiedRescuer`)
  - `PATCH /api/v1/rescuer/reports/:id/discard` (protegido con `authenticateJWT` + `requireVerifiedRescuer`)
- **App Flutter (`apps/flutter_app/lib/features/`):**
  - `report/presentation/widgets/report_dialogs.dart`: diálogo «Foto no válida» con «Cambiar foto» / «Continuar de todos modos»; `details_step.dart` muestra la etiqueta «por verificar».
  - `cases/domain/usecases/get_rescuer_reports.dart` y `discard_report.dart`, `cases/presentation/pages/cases_page.dart`: filtro «Por verificar» y descarte «no es un animal».

