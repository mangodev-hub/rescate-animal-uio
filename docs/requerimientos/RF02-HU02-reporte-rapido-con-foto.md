# RF02 (HU02) — Reporte Rápido con Foto sin Cuenta

## 1. Descripción General
- **ID Requerimiento:** RF02
- **Historia de Usuario:** HU02 — Reporte Rápido con Foto sin Cuenta
- **Prioridad:** Alta
- **Estado:** Implementado

> **Como** ciudadano que encuentra un animal en situación de riesgo en Quito,  
> **quiero** iniciar un reporte rápidamente subiendo una foto desde mi cámara o galería sin necesidad de crear una cuenta,  
> **para** alertar de inmediato a los rescatistas cercanos sin fricción ni demoras.

---

## 2. Reglas de Negocio y Especificación Funcional

1. **Acceso Público y Opcionalmente Autenticado:**
   - El flujo de reporte está disponible en la pantalla principal sin exigir registro ni inicio de sesión (`optionalAuth`).
   - Si el usuario tiene una sesión activa al enviar el reporte, el caso se vincula automáticamente a su `userId` para que pueda consultarlo en su historial («Mis casos»).

2. **Captura y Selección de Fotografía (Paso 1):**
   - El reporte inicia adjuntando una fotografía mediante tres vías según el dispositivo:
     - **Cámara del dispositivo móvil:** Botón principal que abre directamente la cámara trasera (`image_picker` con `ImageSource.camera` y `CameraDevice.rear`).
     - **Galería de imágenes:** Selector de archivos del dispositivo.
     - **Arrastrar y soltar (*Drag & Drop*):** Zona interactiva en escritorio.
   - Se muestran **recomendaciones de seguridad** antes de tomar la foto:
     1. *«Acércate solo si es seguro para ti.»*
     2. *«Procura que se vea el animal completo.»*
     3. *«Una foto es suficiente para empezar.»*

3. **Restricciones de Archivo:**
   - **Formatos permitidos:** Exclusivamente `image/jpeg` (`image/jpg`) e `image/png`.
   - **Formatos prohibidos:** Videos u otros tipos de documentos o imágenes animadas son rechazados tanto en el cliente como en el backend (`HTTP 400 Bad Request`). En ambos lados el tipo se decide por la **firma real del archivo** (*magic bytes* JPEG/PNG), no por la extensión ni por el `Content-Type` declarado.
   - **Tamaño máximo:** Hasta `8 MB` por imagen.

4. **Previsualización y Envío del Reporte (Paso 2 y Paso 3):**
   - Una vez cargada la foto, el usuario visualiza una previsualización completa de la imagen y dispone del botón **«Cambiar foto»** en cualquier momento antes de enviar.
   - Permite ingresar una descripción breve o referencia opcional (por defecto `"Reporte rápido"`).
   - Al confirmar el envío, el sistema registra el reporte con estado inicial `REPORTADO` y muestra la pantalla de confirmación con el **código de seguimiento** alfanumérico de 10 caracteres (ver RF07) y el sector.

---

## 3. Criterios de Aceptación

- **CA01 — Reporte sin Cuenta:** Un usuario anónimo puede subir una foto válida y registrar el reporte exitosamente recibiendo `HTTP 201 Created` y su código de seguimiento.
- **CA02 — Rechazo de Formatos No Permitidos:** Si el usuario intenta adjuntar un video (`.mp4`) o archivo no soportado, el sistema bloquea la subida y muestra el mensaje indicando que solo se permiten imágenes JPEG y PNG.
- **CA03 — Previsualización y Cambio de Imagen:** Antes de confirmar el reporte, el usuario puede ver la fotografía cargada y reemplazarla usando la opción «Cambiar foto».
- **CA04 — Asociación Opcional con Usuario Autenticado:** Si el usuario envía el reporte con un token JWT activo, el reporte guarda su `userId` y aparece listado en la pestaña de seguimiento de casos.

---

## 4. Componentes Técnicos Relacionados

- **Backend (`apps/backend/src/`):**
  - `domain/photo.ts`: detección del tipo de imagen por su firma y límite de 8 MB.
  - `application/use-cases/reports/`: `UploadReportPhoto`, `CreateReport`, `ListMyReports`.
  - `infrastructure/adapters/PhotoAdapters.ts`: `SupabasePhotoStorage` (bucket público `reportes` en Supabase Storage) y `LocalPhotoStorage` (carpeta `/uploads`, solo desarrollo sin `SUPABASE_SECRET_KEY`).
  - `infrastructure/adapters/PrismaPhotoUploadRepository.ts`: persistencia de fotos subidas y resultado de IA en la tabla `photo_uploads` (reemplaza la antigua caché en memoria).
  - `infrastructure/http/routes/reports.routes.ts`: `multer` con `memoryStorage`, límite de `8 MB` y filtro previo por `Content-Type`.
    - `POST /api/v1/reports/upload-photo`: almacenamiento y análisis inicial.
    - `POST /api/v1/reports`: creación del registro en la tabla `reports`.
    - `GET /api/v1/user/reports`: reportes del usuario autenticado.
  - `infrastructure/http/rateLimiters.ts`: máx. 10 subidas/min y 20 reportes/min por IP.
- **App Flutter (`apps/flutter_app/lib/features/`):**
  - `report/domain/services/photo_validator.dart` + `report/domain/usecases/analyze_report_photo.dart`: valida JPEG/PNG por sus bytes reales y el límite de 8 MB antes de subir la foto.
  - `report/presentation/`: flujo guiado en 3 pasos (`ReportStep.photo`, `details`, `done`) con cámara, galería y arrastrar-soltar (`photo_step.dart`), previsualización y «Cambiar foto» (`details_step.dart`).
  - `cases/domain/usecases/get_my_reports.dart`: historial «Mis casos» del usuario autenticado.

