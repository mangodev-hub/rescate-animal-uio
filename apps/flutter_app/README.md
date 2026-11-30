# Huellas UIO — App Flutter (Web/PWA, Android, iOS)

Cliente Flutter (Web/PWA, Android, iOS) de la plataforma de reporte y rescate animal en Quito.
Cubre **RF01–RF08** y consume la API del backend en `apps/backend`.

## Ejecutar

```bash
# 1. Backend (desde apps/backend)
pnpm dev                        # http://localhost:3000

# 2. App web (desde apps/flutter_app)
flutter pub get
flutter run -d chrome --web-port 8080 --dart-define=API_URL=http://localhost:3000
```

El backend solo acepta orígenes listados en `CORS_ORIGIN` (`apps/backend/.env`). Agrega el puerto de Flutter:

```env
CORS_ORIGIN="http://localhost:5173,http://localhost:8080"
```

| Destino | Comando |
| :-- | :-- |
| Android (emulador) | `flutter run -d emulator-5554` (usa `http://10.0.2.2:3000` por defecto) |
| Android (teléfono físico) | `flutter run --dart-define=API_URL=http://<IP-de-tu-PC>:3000` |
| Build PWA | `flutter build web --release --dart-define=API_URL=https://api.tu-dominio.ec --dart-define=PUBLIC_APP_URL=https://tu-dominio.ec` |

`PUBLIC_APP_URL` se usa en el enlace de WhatsApp (RF07). En web se toma el origen actual si no se define.
Al publicar la PWA, configura el servidor para responder `index.html` en rutas desconocidas
(p. ej. `/seguimiento/ABC123`), ya que la app usa URLs limpias.

## Pruebas

```bash
flutter analyze
flutter test
```

## Arquitectura: Clean Architecture

Regla de dependencias: **`presentation → domain ← data`**. El dominio es Dart puro y no conoce
Flutter, la red ni el almacenamiento. `test/architecture_test.dart` falla si alguien rompe la regla.

```
lib/
├── main.dart                     arranque: initDependencies() + runApp
├── app.dart                      MaterialApp + providers (controladores y casos de uso)
├── core/
│   ├── di/injection_container.dart   raíz de composición (get_it)
│   ├── domain/                   núcleo compartido: Severity, AnimalCondition, CaseStep, validadores
│   ├── error/                    excepciones (data) y Failure sellados (domain)
│   ├── result/result.dart        Result<T> = Ok | Err  +  guard()
│   ├── usecase/usecase.dart      contrato UseCase<T, Params>
│   ├── network/api_client.dart   cliente HTTP de la API REST v1
│   └── theme/, widgets/, router/, pwa/, config/, utils/   (presentación compartida)
└── features/<módulo>/
    ├── domain/
    │   ├── entities/             objetos de negocio
    │   ├── repositories/         contratos (abstract interface class)
    │   ├── services/             reglas puras (PhotoValidator, QuitoSectorEstimator)
    │   └── usecases/             un caso de uso por archivo
    ├── data/
    │   ├── datasources/          API, GPS (geolocator), shared_preferences
    │   ├── models/               JSON ⇄ entidades
    │   └── repositories/         implementaciones; excepciones → Failure
    └── presentation/
        ├── controllers/          ChangeNotifier que invocan casos de uso
        ├── pages/  widgets/
```

| Módulo | Casos de uso |
| :-- | :-- |
| `auth` (RF01) | `LoginUser`, `RegisterUser`, `SocialLogin`, `RequestPasswordReset`, `RestoreSession`, `RefreshSession`, `LogoutUser` |
| `report` (RF02–RF07) | `AnalyzeReportPhoto`, `DetectCurrentLocation`, `ResolveSector`, `FindPossibleDuplicates`, `SubmitReport` |
| `tracking` (RF08) | `GetCaseStatus` |
| `cases` (RF01, RF03, RF08) | `GetMyReports`, `GetRescuerReports`, `DiscardReport`, `UpdateCaseStatus` |
| `admin` (RF01) | `GetManagedAccounts`, `VerifyAccount`, `RevokeVerification` — ruta privada `/admin`, solo rol ADMIN |
| `shell` | solo presentación (navegación) |

Los casos de uso devuelven `Result<T>`; la UI distingue el tipo de fallo (`ValidationFailure`,
`ForbiddenFailure` para el 403 del rescatista pendiente, `NotFoundFailure` para un código inexistente, etc.).
Las pruebas de dominio usan repositorios falsos (`test/helpers/fakes.dart`), sin red ni Flutter.

## Diseño

Se conserva la paleta de la PWA: verde bosque `#2D4A3E` / `#24513F` (acción), verde hoja `#2D8060`,
terracota `#C87A53` / `#D66D43` (acento), ladrillo `#B54A3A` (urgencias) y fondos crema `#FDFBF7`.
Tipografías: Plus Jakarta Sans (títulos) y Geist (texto). El estilo sigue la referencia: banner con
degradado e ilustración, campos tipo píldora, botón principal con degradado y sombra, accesos sociales.

## Correspondencia con los requerimientos

| RF | Dónde |
| :-- | :-- |
| RF01 | `features/auth` — roles, teléfono y zona obligatorios para rescatista/fundación, 403 visible en el panel si la cuenta está pendiente |
| RF02 | `report/presentation/widgets/photo_step.dart` — cámara, galería y arrastrar-soltar; JPG/PNG validados por bytes reales, máx. 8 MB |
| RF03 | `report_dialogs.dart` — «Foto no válida» con «Cambiar foto» / «Continuar de todos modos»; filtro «Por verificar» y descarte en el panel |
| RF04 | `details_step.dart` + `location_map_page.dart` — GPS, mapa OSM (`flutter_map`) a pantalla completa en móvil, pin arrastrable, sector con debounce de 400 ms |
| RF05 | `details_step.dart` — gravedad obligatoria y condiciones opcionales |
| RF06 | `report_page.dart` + `report_dialogs.dart` — aviso «¿Es este animal?» con distancia, tiempo y descripción |
| RF07 | `done_step.dart` — código de 10 caracteres, copiar, WhatsApp, ver estado, nuevo reporte |
| RF08 | `features/tracking` — línea de estados, última nota, mapa y error claro si el código no existe |
