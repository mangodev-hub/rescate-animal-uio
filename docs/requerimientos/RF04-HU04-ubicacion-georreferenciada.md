# RF04 (HU04) — Ubicación Georreferenciada del Animal

## 1. Descripción General
- **ID Requerimiento:** RF04
- **Historia de Usuario:** HU04 — Ubicación Georreferenciada del Animal
- **Prioridad:** Alta
- **Estado:** Implementado

> **Como** ciudadano que reporta un animal en riesgo en Quito,  
> **quiero** que la aplicación detecte mi ubicación actual automáticamente y me permita ajustarla sobre un mapa interactivo viendo el sector aproximado,  
> **para** que los rescatistas conozcan con precisión el punto del incidente y el barrio/parroquia de referencia.

---

## 2. Reglas de Negocio y Especificación Funcional

1. **Detección Automática de Ubicación:**
   - Al avanzar al formulario del reporte (`STEP_2_FORM`), el caso de uso `DetectCurrentLocation` solicita automáticamente las coordenadas actuales del dispositivo con `geolocator` (**API de Geolocalización de HTML5** en web y servicios nativos en Android/iOS, con precisión alta).
   - Cuando se obtiene la posición GPS, se muestra la insignia **«Ubicación detectada»** junto con el nombre del sector y las coordenadas (`latitude`, `longitude`).
   - Si el usuario rechaza el permiso o falla el GPS, se establece una ubicación referencial por defecto en el Distrito Metropolitano de Quito (`-0.180653, -78.467834` — *La Carolina, Quito*) indicando **«Ubicación referencial (Quito)»** y permitiendo reintentar con el botón **«Usar mi ubicación»** o ajustarla manualmente en el mapa.

2. **Visor Cartográfico Interactivo («Ajustar en el mapa»):**
   - El botón **«Ajustar en el mapa»** abre `LocationMapPage`, construido con **flutter_map** (equivalente de Leaflet en Flutter) sobre capas de **OpenStreetMap**.
   - **Adaptabilidad Móvil y Escritorio:**
     - En dispositivos móviles se despliega a **pantalla completa** con un indicador flotante guía (*«Toca el mapa o mueve el pin»*).
     - En escritorio se presenta como un modal centrado de alta visibilidad con controles de zoom y pin personalizable arrastrable (`draggable: true`).
   - El usuario puede afinar la ubicación arrastrando el marcador o tocando/haciendo clic en cualquier punto del mapa, o centrar nuevamente el mapa en su GPS con el botón flotante «Usar mi ubicación».
   - Al pulsar **«Confirmar ubicación»**, la insignia cambia a **«Ubicación confirmada en mapa»**.

3. **Cálculo en Tiempo Real del Sector Aproximado (Arquitectura Hexagonal):**
   - **Puerto (`GeocodingPort`):** Define el método `reverseGeocode(latitude, longitude): Promise<ReverseGeocodeResult>`.
   - **Adaptador (`NominatimGeocodingAdapter`):**
     - Consulta el servicio de geocodificación inversa de **Nominatim (OpenStreetMap)** con `zoom=16` e idioma español (`es,es-EC`).
     - Prioriza campos representativos de barrios y parroquias de Quito (`suburb`, `neighbourhood`, `quarter`, `city_district`, `village`, `road`).
     - Incluye caché en memoria de 1 hora (con precisión de 4 decimales, ~11 metros) y *timeout* de 4 segundos para cumplir las políticas de uso y optimizar tiempos de respuesta.
     - **Fallback Zonal en Quito:** Si no hay conexión externa o Nominatim no responde, estima el sector del DMQ por rangos geográficos (*Norte de Quito - Calderón/Carcelén*, *Centro Norte - La Carolina/Iñaquito*, *Centro Histórico / San Juan*, *Sur de Quito - Quitumbe/Villaflora*, *Valles de Quito - Cumbayá/Tumbaco*).
   - En el mapa interactivo, las consultas de sector al mover el pin aplican *debounce* (`400 ms`) para actualizar el barrio en tiempo real sin saturar la red.

4. **Persistencia y Visualización para Rescatistas:**
   - Al enviar el reporte (`POST /api/v1/reports`), se persisten en PostgreSQL los campos `latitude` (`Float`), `longitude` (`Float`) y `sector` (`String`). Si el cliente envía coordenadas sin sector, el backend resuelve el sector automáticamente mediante `GeocodingPort`.
   - **PostGIS:** la base calcula a partir de esas coordenadas la columna `location` (`geography(Point, 4326)`, WGS84) con un índice espacial GIST. No requiere código de escritura adicional y permite consultas geográficas indexadas, como la búsqueda de reportes cercanos de RF06.
   - Tanto en el panel de rescatistas como en el historial del usuario se muestra el `sector` confirmado junto con un enlace directo para abrir las coordenadas exactas en **Google Maps**.

---

## 3. Criterios de Aceptación

- **CA01 — Etiqueta «Ubicación detectada»:** Al conceder permisos de ubicación en el navegador, el formulario muestra la etiqueta «Ubicación detectada», las coordenadas actuales y el sector correspondiente en Quito.
- **CA02 — Ajuste en Mapa con Pin Arrastrable:** Al pulsar «Ajustar en el mapa», se abre el visor flutter_map/OpenStreetMap (pantalla completa en móvil) permitiendo arrastrar el pin o tocar el mapa y confirmar la nueva posición.
- **CA03 — Actualización del Sector en Tiempo Real:** Al desplazar el pin en el mapa, el texto de «Sector aproximado» se actualiza dinámicamente con el barrio/parroquia correspondiente.
- **CA04 — Persistencia de Coordenadas y Sector:** El reporte creado en base de datos almacena `latitude`, `longitude` y `sector`, los cuales se visualizan en la confirmación del ticket y en el panel de rescatistas.

---

## 4. Componentes Técnicos Relacionados

- **Puerto:** `apps/backend/src/application/ports/GeocodingPort.ts`
- **Adaptador:** `apps/backend/src/infrastructure/adapters/NominatimGeocodingAdapter.ts`
- **Casos de uso:** `application/use-cases/reports/ResolveSector.ts` y `CreateReport.ts`.
- **Endpoints (`apps/backend/src/infrastructure/http/routes/reports.routes.ts`):**
  - `GET /api/v1/location/reverse-geocode?lat=...&lng=...`
  - `POST /api/v1/reports` (recibe y persiste `latitude`, `longitude`, `sector`)
- **App Flutter (`apps/flutter_app/lib/features/report/`):**
  - `domain/usecases/detect_current_location.dart` y `resolve_sector.dart`; `domain/services/quito_sector_estimator.dart` (respaldo zonal del DMQ) y `LocationData.quitoDefault`.
  - `data/datasources/location_data_sources.dart` (`geolocator` + endpoint de geocodificación inversa) y `data/repositories/location_repository_impl.dart`.
  - `presentation/widgets/details_step.dart` (tarjeta de ubicación) y `location_map_page.dart` (mapa a pantalla completa en móvil, pin arrastrable y *debounce* de 400 ms).

