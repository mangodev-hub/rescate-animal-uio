# Correcciones, Complementos y Guía de Alineación Técnica — TIC «Huellas UIO»

**Trabajo de Integración Curricular:** *Desarrollo de una plataforma web georreferenciada con detección inteligente de alertas duplicadas para el reporte y seguimiento de fauna urbana en riesgo*  
**Autor:** Carlos Daniel Puente Castro — ESFOT (Tecnología Superior en Desarrollo de Software)  
**Directora:** Ing. Yadira Guissela Franco Rocha  
**Documento analizado:** `BorradorTIC_CPuente.pdf` / `BorradorTIC_CPuente.docx` (43 páginas) — **sin modificar los archivos originales de tesis**  

> [!IMPORTANT]
> **Dos alertas clave antes de editar el documento Word:**
> 1. **Desfase de pila tecnológica en el borrador actual:** El Capítulo 1 (`1.4 Marco Teórico`, págs. 7–8 del contenido) y las tablas metodológicas aún describen **React + Tailwind CSS + Leaflet + Sequelize/Prisma + contraseñas con Bcrypt en PostgreSQL + Apple OAuth**. La plataforma implementada y probada en el repositorio utiliza **Flutter Web (PWA) + Dart + `flutter_map` (OpenStreetMap) + Nominatim** en el frontend, y **Node.js + Express 5 + TypeScript (Arquitectura Hexagonal) + Prisma + PostgreSQL/PostGIS + Supabase Auth (JWT ES256/JWKS, Google y Facebook) + Supabase Storage + CLIP (`Xenova/clip-vit-base-patch32`)** en el backend. Todo el texto corregido en esta guía refleja exactamente el sistema real (incluidas las historias **HU01 a HU13** ya implementadas y probadas).
> 2. **Cero datos fabricados:** Las métricas de pruebas unitarias e integración reportadas en la **Sección 9** corresponden a ejecuciones reales observadas (**`43` pruebas backend** + **`52` pruebas Flutter** = **95 pruebas automatizadas aprobadas**). Para los experimentos aún no ejecutados (evaluación cuantitativa de CLIP sobre un banco de imágenes etiquetado y capturas/URL de despliegue en producción) se entrega el protocolo exacto, las fórmulas y las tablas listas con marcadores `[COMPLETAR CON RESULTADO DE EJECUCIÓN]`.

---

## Índice de Navegación por Observación de la Tutora

| N.º | Observación de la Ing. Yadira Franco | Hallazgo principal en el borrador (43 págs.) | Sección de este documento |
| :-: | :--- | :--- | :--- |
| **1** | Completar apartados pendientes y eliminar instrucciones de plantilla | Hay páginas en blanco (p. 2, p. 35), `(Opcional)` en Dedicatoria/Agradecimiento, `(Máximo 250 palabras)` en Resumen/Abstract, texto de ejemplo en Cap. 3 (`Tabla RESULTADOS.3`, `Figura RESULTADOS.2`), e instrucciones de formato al final (págs. 41–43). | [Sección 1](#1-observación-1-y-12--limpieza-de-plantilla-redacción-numeración-y-acuerdos-tsds) |
| **2** | Revisar coherencia entre objetivos, alcance, requerimientos e HU | Objetivos y alcance usan verbos en futuro (contra Acuerdo 2), omiten verificación admin (`ADMIN`) y validación IA (`RF03`), mencionan Apple OAuth/Leaflet/estaciones antiguas de estados (`Pendiente/Resuelto/Cancelado`) en vez de `Reportado → En ruta → Rescatado → Cerrado`, y el Marco Teórico menciona React/Tailwind. | [Sección 2](#2-observación-2--coherencia-entre-objetivos-alcance-marco-teórico-rr-y-hu) |
| **3** | Completar artefactos Scrum y revisar planificación de horas | El *Product Backlog* tiene `Pendiente` en 7 de 9 historias y cabecera partida (`ITERACIÓ\nN`). El *Sprint Backlog* suma **242 H** (supera el límite declarado de **240 H**) y mezcla `HU01` en `S0` sin incluir pruebas, evaluación IA ni despliegue. | [Sección 3](#3-observación-3--artefactos-de-scrum-y-replanificación-a-240-horas) |
| **4** | Completar diseño de interfaces, arquitectura, BD y herramientas | Secciones `2.2`, `2.3` y `2.4` tienen placeholders (`SIU`, `Recuerde que deben incluir UN ejemplo`), `Aplicación Móvil` fuera de alcance, y tablas vacías de herramientas. Falta el modelo relacional/PostGIS y diagramas de arquitectura Hexagonal + Clean Architecture. | [Sección 4](#4-observación-4--diseño-de-interfaces-arquitectura-base-de-datos-y-herramientas) |
| **5** | Fundamentar, documentar y validar algoritmo de alertas duplicadas | Solo aparece descrito en prosa breve; faltan las ecuaciones de Haversine y Similitud del Coseno, el flujo de preselección PostGIS (`ST_DWithin`), normalización/stopwords y tabla de validación. | [Sección 5](#5-observación-5--fundamentación-documentación-y-validación-del-algoritmo-de-duplicados) |
| **6** | Justificar y evaluar algoritmo de priorización multicriterio | Solo se cita la fórmula lineal sin justificación matemática, normalización ni análisis de sensibilidad, y existe brecha con la heurística actual del código. | [Sección 6](#6-observación-6--justificación-y-evaluación-del-algoritmo-de-priorización-multicriterio) |
| **7** | Presentar resultados cuantitativos de evaluación del modelo IA | No existe evaluación cuantitativa de `Xenova/clip-vit-base-patch32` (matriz de confusión, Exactitud, Precisión, Recall, F1, latencia y justificación de umbrales). | [Sección 7](#7-observación-7--evaluación-cuantitativa-del-modelo-de-ia-clip) |
| **8** | Documentar desarrollo de cada Sprint con evidencias | Cap. 3 (`3 RESULTADOS`, págs. 36–37) contiene únicamente las instrucciones de la plantilla (`Sprint 0`, `Sprint 1.`, `Sprint N.`). | [Sección 8](#8-observación-8--documentación-del-desarrollo-de-cada-sprint-capítulo-3) |
| **9** | Ejecutar y documentar pruebas de software (énfasis en aporte diferenciador) | Faltan las pruebas funcionales, de integración, arquitectura y usabilidad basadas en ISO/IEC 25010 (mínimo 3 pruebas por componente, Acuerdo 8). | [Sección 9](#9-observación-9--ejecución-y-documentación-de-pruebas-de-software) |
| **10** | Evidenciar despliegue y funcionamiento de la aplicación | No existe subsección de despliegue en la nube (Supabase + API + PWA) ni evidencias en entorno real. | [Sección 10](#10-observación-10--evidencia-de-despliegue-y-funcionamiento) |
| **11** | Completar conclusiones, recomendaciones, referencias y anexos | Capítulos 4, 5, 6 y Anexo I están vacíos o con instrucciones de plantilla (`L. Carvajal`, `Es necesario utilizar viñetas`). | [Sección 11](#11-observación-11--conclusiones-recomendaciones-referencias-ieee-y-anexos) |
| **12** | Redacción académica, numeración y referencias cruzadas | Erratas (`de del Ecuador`, `los roloes`, `el el incremento`, `reporte emitida`, mayúsculas inconsistentes, citas pegadas sin espacio `informe[4]`, `Tabla METODOLOGÍA.1`, `Tabla RESULTADOS.3`). | [Sección 1](#1-observación-1-y-12--limpieza-de-plantilla-redacción-numeración-y-acuerdos-tsds) |

---

## 1. Observación 1 y 12 — Limpieza de Plantilla, Redacción, Numeración y Acuerdos TSDS

### 1.1 Checklist de elementos de plantilla a eliminar o corregir en el Word

1. **Portada (pág. 1):** Actualizar el mes a la fecha oficial de entrega del calendario académico vigente (**Acuerdo Interno 1**: actualmente dice `DMQ, enero 2027`).
2. **Página en blanco (pág. 2):** Eliminar el salto de página adicional entre la carátula y `CERTIFICACIONES`.
3. **Certificaciones (pág. 3 / I):** Unificar el nombre de la directora: en carátula dice `ING. YADIRA GUISSELA FRANCO ROCHA` y en Certificaciones `Ing. Yadira Franco`. Usar el nombre completo en ambos lugares.
4. **Dedicatoria y Agradecimiento (págs. 5–6 / III–IV):** Reemplazar `(Opcional)` por texto real o eliminar esas páginas (si se eliminan, actualizar los números romanos del Índice).
5. **Índice de Contenido (págs. 7–8 / V–VI):** Regenerar automáticamente en Word *después* de eliminar las instrucciones finales; asegurarse de **no** incluir subniveles bajo `ANEXO I` / `ANEXO II` (**Acuerdo 7**: *"la parte del índice de ANEXOS solo el título 2 (no detallar)"*) y **no** añadir índice de tablas ni índice de figuras (**Acuerdo 7**). Verificar que las páginas coincidan exactamente (en el borrador el índice dice `1.1 Objetivo general ... 4`, correcto en arábigo, pero lista `ASPECTOS DE FORMATO ... I` al final).
6. **Resumen y Abstract (págs. 9–10 / VII–VIII):** Reemplazar `(Máximo 250 palabras)` y `palabra1...` con el texto listo de la subsección **1.3** más abajo.
7. **Página en blanco (pág. 35 / 25 arábigo):** Eliminar el salto sobrante entre `2.4 Herramientas de desarrollo` y `3 RESULTADOS`.
8. **Instrucciones internas de la plantilla en Secciones 2.2, 2.4, 3, 4, 5, 6 y Anexo I:**
   - Pág. 33 (23 arábigo): eliminar `"Recuerde que deben incluir UN ejemplo del diseño"` (aparece dos veces) y la imagen de ejemplo `SIU` (`https://siu.com`).
   - Pág. 34 (24 arábigo): eliminar `"Delimitar únicamente herramientas que forman parte de la arquitectura y redactar la justificación del PORQUE..."` y eliminar las tablas de `"Aplicación Móvil"` (el proyecto es PWA, no app móvil nativa).
   - Págs. 36–37 (26–27 arábigo): eliminar todo el bloque de ejemplo (`Tabla RESULTADOS.3`, `Figura RESULTADOS.2`, `"Describa de manera sucinta..."`, `"En este punto se debe tener un listado de tareas..."`, `"Importante: El Modelo de la Base de Datos..."`).
   - Pág. 38 (28 arábigo): eliminar los párrafos guía y `"Es necesario utilizar viñetas"` de Conclusiones y Recomendaciones.
   - Pág. 39 (29 arábigo): eliminar la instrucción y el ejemplo `[1] L. Carvajal...`.
   - Pág. 40 (30 arábigo): reemplazar `"Incluir el contenido del Anexo I."` por el certificado Turnitin (≤ 12 %) y crear `ANEXO II` (Manual Técnico).
   - **Págs. 41–43:** Eliminar por completo (`ASPECTOS DE FORMATO (Eliminar esta página)`, `Parte práctica`, `ACUERDOS INTERNOS TSDS`).

### 1.2 Correcciones de redacción, ortografía, tiempos verbales y formato

* **Acuerdo 2 (Tiempos verbales — presente o pretérito perfecto):** En `1.3 Alcance` todo está redactado en futuro (`comprenderá`, `contará`, `contemplará`, `incorporará`, `desarrollará`, `utilizará`, `será sometida`, `será desplegada`). Cambiar a **presente o pretérito perfecto** (p. ej., *"El proyecto comprende..."*, *"La aplicación cuenta con..."*, *"Se ha desarrollado como una aplicación web progresiva..."*).
* **Acuerdo 3 (Consistencia terminológica):**
  - Definir un solo nombre del sistema en todo el documento: **plataforma web progresiva «Huellas UIO»** (no alternar entre *"plataforma web"*, *"aplicación web progresiva"*, *"ecosistema digital"* sin aclaración).
  - Respetar las mayúsculas/grafía oficial de tecnologías en todo el documento: `TypeScript`, `Node.js`, `Express.js`, `PostgreSQL`, `PostGIS`, `Prisma`, `Flutter Web`, `Dart`, `Supabase Auth`, `OpenStreetMap`, `CLIP`, `JWT`, `JSON`, `API REST`, `PWA`, `DMQ`.
* **Acuerdo 4 y 5 (Numeración de tablas, figuras y ecuaciones + referencias cruzadas):**
  - El borrador usa rótulos autogenerados rotos de plantilla: `Figura METODOLOGÍA.1`, `Tabla METODOLOGÍA.1`, `Tabla RESULTADOS.3`, `Figura RESULTADOS.2`. Deben llevar el **número del capítulo en arábigo**: `Figura 2.1`, `Figura 2.2`, `Tabla 2.1`, `Tabla 3.1`, `Ecuación (2.1)`, `Ecuación (3.1)`, etc.
  - En los Anexos, reiniciar la numeración en arábigo **sin número de capítulo** (**Acuerdo 6**): `Tabla 1`, `Figura 1`, etc.
  - Toda tabla, figura y ecuación debe tener una referencia cruzada explícita en el párrafo anterior (usando *Referencias → Referencia cruzada* en Word: *"como se observa en la Tabla 2.1"*, *"mediante la Ecuación (2.1)"*).
  - **Ubicación de rótulos** (pág. 41): Títulos de **Tabla** arriba centrados; pies de **Figura** y **Ecuación** abajo centrados.
* **Tipografía y extensión** (pág. 41): Fuente **Arial**, texto normal `11 pt` justificado, interlineado `1,5` (tablas con interlineado simple), extensión total entre **30 y 50 páginas** desde el Capítulo 1 hasta Recomendaciones (actualmente tiene 30 páginas contando plantillas vacías; al completar Metodología, Resultados, Conclusiones y Recomendaciones quedará idealmente en **38–46 páginas**).
* **Erratas puntuales detectadas para corregir en Capítulo 1 y 2:**
  - Pág. 11 (1 arábigo): dice *"realidad de del Ecuador"* → corregir a **"realidad del Ecuador"**.
  - Pág. 11 (1 arábigo): dice *"según su informe[4] revelan una grieta alarmante, se calcula que del DMQ existe"* → corregir a **"según su informe [4], revelan una brecha alarmante: se estima que en el DMQ existe"** (agregar espacio antes de `[4]`).
  - Pág. 11 (1 arábigo): dice *"los reportes emitida"* → corregir a **"los reportes emitidos"**.
  - Pág. 11 (1 arábigo): *"cualquier mascota comunitaria"* / *"70% sin un hogar formal"* → revisar que los datos `[1]` y `[4]` tengan respaldo real en las referencias IEEE.
  - Pág. 12 (2 arábigo): repetición textual casi idéntica entre párrafos 1 y 3 (*"la labor de rescate recae principalmente en fundaciones privadas y rescatistas independientes. Estas organizaciones operan de forma voluntaria, pero carecen..."*). Fusionar o diferenciar ambos párrafos para evitar redundancia.
  - Pág. 13 (3 arábigo): dice *"el identificador/token único"* → unificar al término real del sistema: **"código alfanumérico de seguimiento"** (y reservar *token* únicamente para el JWT de autenticación).
  - Pág. 16 (6 arábigo): dice *"desorganiza la respuesta oportuna que la ciudadanía emita reportes repetitivos"* → corregir a **"desorganiza la respuesta oportuna y provoca que la ciudadanía emita reportes repetitivos"**.
  - Págs. 17–19 (7–9 arábigo): añadir espacio antes de todas las citas entre corchetes (`completa.[6]` → `completa [6].`, `React[7].` → `React [7].`, `JWT)[11]` → `JWT) [11]`, `reales[14].` → `reales [14].`). Además, en pág. 19 dice *"gestión de catálogos de reportes entornos estáticos"* → falta *"en"*: **"...en entornos estáticos."**.
  - Pág. 20 (10 arábigo): dice *"Trabajo de Integración curricular"* y *"Distrito metropolitano de Quito"* → usar mayúsculas iniciales consistentes (**Trabajo de Integración Curricular**, **Distrito Metropolitano de Quito**); al final dice *"similitud semántica de texto"* → añadir punto final.
  - Pág. 21 (11 arábigo): dice *"los roloes operativos"* → **"los roles operativos"**; dice *"el el incremento"* → **"el incremento"**; menciona *"además de usar herramientas como Jira que facilita..."* → eliminar si no se usó Jira o cambiar a la herramienta realmente usada (p. ej., **GitHub Projects / Issues** o tableros Kanban). Si menciona *"en el equipo"*, recordar que en pág. 20 declaró *"para un único estudiante"*; redactar en singular/individual adaptado a TIC.

---

### 1.3 Textos listos para pegar: RESUMEN y ABSTRACT (≤ 250 palabras)

#### **RESUMEN** *(196 palabras)*

En el Distrito Metropolitano de Quito, la atención de fauna urbana en situación de calle o riesgo se canaliza de manera fragmentada a través de redes sociales y mensajería instantánea, lo que genera duplicidad de traslados, pérdida de trazabilidad y ausencia de criterios objetivos para priorizar emergencias. El presente Trabajo de Integración Curricular desarrolla **Huellas UIO**, una plataforma web progresiva (PWA) georreferenciada orientada al reporte ciudadano, validación inteligente, priorización y seguimiento operativo de animales en riesgo.

La solución sigue un diseño desacoplado compuesto por un cliente PWA en Flutter Web bajo *Clean Architecture* con cartografía abierta (*OpenStreetMap* y geocodificación inversa mediante *Nominatim*), y un *backend* en Node.js, Express y TypeScript estructurado con Arquitectura Hexagonal sobre PostgreSQL/PostGIS y Supabase. Como aporte diferenciador, el sistema integra validación automática de fotografías mediante el modelo de visión por computadora CLIP (*zero-shot*) para filtrar imágenes sin presencia animal, un algoritmo híbrido de detección y consolidación de reportes duplicados basado en preselección espacial PostGIS (`ST_DWithin`), distancia de Haversine y similitud del coseno sobre descripciones normalizadas, y un algoritmo de priorización multicriterio ponderado (gravedad, antigüedad y cercanía al rescatista) parametrizable junto con indicadores operativos. Las pruebas automatizadas ejecutadas en *backend* (43 pruebas) y cliente (52 pruebas), junto con el despliegue en la nube, validan la fiabilidad funcional, el control de acceso por roles y la trazabilidad pública sin registro mediante códigos alfanuméricos de seguimiento.

**PALABRAS CLAVE:** fauna urbana, georreferenciación, detección de duplicados, aplicación web progresiva, visión por computadora, arquitectura hexagonal.

#### **ABSTRACT** *(195 words)*

In the Metropolitan District of Quito, emergency reporting and rescue coordination for urban fauna in distress rely heavily on fragmented social media posts and instant messaging, causing duplicate dispatches, loss of traceability, and lack of objective triage criteria. This Curricular Integration Project presents **Huellas UIO**, a georeferenced Progressive Web Application (PWA) designed for citizen reporting, intelligent validation, prioritization, and operational tracking of at-risk urban animals.

The system follows a decoupled design comprising a responsive Flutter Web client structured under Clean Architecture with open cartography (OpenStreetMap and reverse geocoding via Nominatim), and a Node.js, Express, and TypeScript backend built on Hexagonal Architecture using PostgreSQL/PostGIS and Supabase. As its core differentiating contribution, the platform integrates automated photograph validation through the CLIP vision model (zero-shot classification) to flag non-animal submissions, a hybrid duplicate-alert detection and consolidation workflow combining PostGIS spatial-temporal preselection (`ST_DWithin`), Haversine distance, and cosine similarity over normalized Spanish descriptions, and a configurable multi-criteria prioritization algorithm (severity, age, and distance) paired with operational metrics. Automated backend (43 tests) and client (52 tests) verification suites, together with cloud deployment, confirm functional reliability, role-based access control, and anonymous public case tracking via unique alphanumeric codes.

**KEYWORDS:** urban fauna, georeferencing, duplicate detection, progressive web application, computer vision, hexagonal architecture.

---

## 2. Observación 2 — Coherencia entre Objetivos, Alcance, Marco Teórico, RR y HU

### 2.1 Diagnóstico de incoherencias encontradas

1. **Tiempos verbales en Alcance:** Están en futuro cuando la tesis reporta un producto ya construido (Acuerdo 2).
2. **Tecnologías desactualizadas en Marco Teórico (`1.4`) y RR/HU:** El texto cita React, Tailwind CSS, Leaflet, Sequelize, Bcrypt en PostgreSQL local y Apple OAuth. En el código real son Flutter Web (PWA), `flutter_map` (OpenStreetMap), Nominatim, Prisma, Supabase Auth (ES256/JWKS con Google y Facebook) y CLIP (`Xenova/clip-vit-base-patch32`).
3. **Estados del ciclo de vida inconsistentes:**
   - `1.3 Alcance (Rescatista)` dice: `Pendiente, En ruta, Rescatado o Cancelado`.
   - `RR-008 / HU08` dicen: `Reportado, En ruta, Rescatado, Cerrado`.
   - El código real (`reportLifecycle.ts`) usa como línea principal **`Reportado → En ruta → Rescatado → Cerrado`**, más los estados terminales **`Descartado`** (por validación IA `POR_VERIFICAR`) y **`Cancelado`**.
4. **Roles y verificación administrativa:** Ahora **HU09–HU13** completan íntegramente todo lo declarado en `1.3 Alcance`: priorización ponderada (`w1·Gravedad + w2·Antigüedad + w3·Distancia`) en `HU09`, pestaña «Posibles duplicados» con *«Unir reportes»* / *«Son distintos»* en `HU10`, autoasignación (`Asignarme este caso`) y bitácora inmutable en `HU11`, tablero de indicadores operativos + configuración de parámetros (`system_config`) en `HU12`, y verificación de cuentas + edición de roles en `HU13`. Además, el rol `Rescatista` y `Fundación` comparten el panel operativo verificado, diferenciándose en perfil/registro (`RESCATISTA` vs. `FUNDACION`).
5. **Alcance móvil vs. web PWA:** En el índice (`2.2` y `2.4`) aparece `"Aplicación Móvil"` como sección vacía, aunque `1.3 Limitaciones` excluye apps nativas y define una PWA responsiva (instalable en escritorio y navegador móvil).

### 2.2 Texto corregido para `1.1`, `1.2` y `1.3` (listo para pegar)

#### **1.1 Objetivo general**
Desarrollar una plataforma web progresiva georreferenciada con detección inteligente de alertas duplicadas, validación visual con inteligencia artificial y priorización de casos para el reporte y seguimiento de fauna urbana en riesgo en el Distrito Metropolitano de Quito.

#### **1.2 Objetivos específicos**
1. Determinar los requerimientos funcionales, no funcionales e historias de usuario de la plataforma web progresiva considerando los roles de ciudadano, rescatista/fundación y administrador.
2. Diseñar la arquitectura de software desacoplada, el modelo de datos geoespacial y las interfaces de usuario responsivas para escritorio y dispositivos móviles.
3. Implementar la aplicación web progresiva y el servicio REST integrando validación fotográfica mediante visión por computadora, detección espacio-temporal y semántica de alertas duplicadas, y priorización de rescates.
4. Ejecutar pruebas funcionales, de integración y de arquitectura para validar el correcto funcionamiento de los módulos desarrollados, con énfasis en el aporte diferenciador del sistema.
5. Desplegar la plataforma en un entorno en la nube para verificar su operatividad y disponibilidad en condiciones reales de uso.

#### **1.3 Alcance** *(redactado en presente/pretérito perfecto según Acuerdo 2)*
El proyecto comprende el análisis, diseño, desarrollo, pruebas y despliegue de **Huellas UIO**, una aplicación web progresiva (PWA) georreferenciada orientada al reporte ciudadano, clasificación y seguimiento operativo de fauna urbana en situación de riesgo en el Distrito Metropolitano de Quito (DMQ).

La solución cuenta con una arquitectura cliente-servidor desacoplada, una API REST bajo Arquitectura Hexagonal para el procesamiento de la lógica de negocio y un esquema de persistencia relacional con extensión geoespacial PostGIS para almacenar perfiles, fotografías verificadas, coordenadas, alertas, vínculos de duplicidad y bitácoras de atención.

El sistema contempla cuatro roles con control de acceso basado en roles (RBAC): **Ciudadano** (reporte anónimo o autenticado), **Rescatista**, **Fundación** y **Administrador**.

**Funcionalidades por rol**
* **Ciudadano:**
  * Registro e inicio de sesión opcional mediante correo electrónico o proveedores sociales (Google y Facebook), con vinculación automática de reportes anónimos previos al autenticarse.
  * Reporte rápido en tres pasos sin necesidad de cuenta mediante carga o captura fotográfica (exclusivamente formatos JPEG/PNG validados por firma binaria).
  * Validación visual asistida por inteligencia artificial para advertir cuando la imagen no muestra un animal y ofrecer las opciones *«Cambiar foto»* o *«Continuar de todos modos»* (marcando el caso como `POR_VERIFICAR`).
  * Georreferenciación del incidente mediante geolocalización HTML5, visor cartográfico abierto (*OpenStreetMap*) con marcador ajustable y cálculo automático de sector/barrio mediante geocodificación inversa.
  * Selección obligatoria de gravedad aparente (`Estable`, `Necesita ayuda`, `Urgente`) y condiciones opcionales (`Herido`, `Atropellado`, `Sin comida`, `Atrapado`).
  * Notificación de posibles casos duplicados cercanos antes de confirmar el envío, permitiendo asociar el reporte a un caso activo existente o registrarlo como caso independiente.
  * Generación de código alfanumérico único de seguimiento (8 a 10 caracteres), copiado rápido, enlace directo compartible por WhatsApp y consulta pública del avance y bitácora del caso sin iniciar sesión.
* **Rescatista y Fundación (cuentas sujetas a verificación):**
  * Registro con teléfono de contacto y zona de cobertura, iniciando en estado `PENDIENTE_VERIFICACION` (con acceso restringido `HTTP 403` al panel operativo hasta su aprobación).
  * Acceso al panel de rescate ordenado por prioridad multicriterio (`HU09`), con pestañas `Por prioridad`, `Asignados`, `Posibles duplicados`, `Por verificar` y `Todos`.
  * Revisión y consolidación manual de pares sugeridos (*«Unir reportes»* / *«Son distintos»*) con distancia, diferencia de tiempo y similitud textual (`HU10`).
  * Autoasignación de casos abiertos (*«Asignarme este caso»*), descarte de falsos positivos (*«no es un animal»*), avance unidireccional de estado (`Reportado` → `En ruta` → `Rescatado` → `Cerrado`) y registro de notas públicas inmutables en bitácora (`HU11`).
* **Administrador:**
  * Consulta de indicadores operativos desde la base relacional (tiempo medio de atención, casos resueltos, duplicados detectados, alertas críticas abiertas y zonas de mayor incidencia) y parametrización en tiempo real de umbrales de duplicidad y pesos de priorización (`HU12`).
  * Gestión completa de usuarios, verificación/revocación de cuentas de rescate y edición de roles (`HU13`).

**Mecanismos inteligentes implementados**
* **Detección inteligente de alertas duplicadas:** Evalúa reportes activos mediante preselección espacial PostGIS (`ST_DWithin`) en un radio configurable (300 m por defecto) y ventana temporal (48 horas / 2880 min por defecto), refinamiento exacto por distancia de Haversine, análisis de similitud del coseno sobre descripciones normalizadas en español y un puntaje compuesto de cercanía, recencia y coincidencia textual.
* **Priorización multicriterio ponderada:** Clasifica las alertas en la bandeja del rescatista mediante la función `Puntaje = 100 · (w1·Gravedad + w2·Antigüedad + w3·Distancia)` utilizando los pesos vigentes configurados en `system_config`, con envejecimiento dinámico (24 h) para prevenir la inanición de casos y cálculo de distancia mediante Haversine.

**Limitaciones del alcance**
* La plataforma se entrega como aplicación web progresiva (PWA) responsiva e instalable en navegadores modernos de escritorio y dispositivos móviles; no contempla compilación ni publicación en tiendas nativas (Google Play Store / App Store) dentro del presente alcance.
* No realiza diagnóstico veterinario clínico ni calcula rutas de navegación paso a paso en tiempo real.
* La validación visual determina únicamente la presencia general de un animal para reducir ruido operativo; no identifica especies, razas ni realiza reconocimiento biométrico entre fotografías distintas.
* Las pruebas de funcionamiento y el despliegue se validan en entorno en la nube bajo los parámetros configurados para el DMQ.

---

### 2.3 Reemplazos técnicos para `1.4 Marco Teórico` (págs. 17–19 / 7–9 arábigo)

Reemplazar **únicamente** los párrafos que describen el stack incorrecto (pág. 17 párrafos 1–2 sobre React/Tailwind/Leaflet, y pág. 18 párrafos 2–3 sobre Sequelize y Bcrypt en PostgreSQL):

* **Reemplazo para pág. 17 (Frontend PWA — en lugar de SPA/React/Tailwind/Leaflet):**
  > Desde la perspectiva del desarrollo de clientes multiplataforma, las Aplicaciones Web Progresivas (PWA) permiten ofrecer una experiencia fluida e instalable directamente desde el navegador, unificando la operación en equipos de escritorio y teléfonos inteligentes sin fragmentar el código base [6]. En este proyecto se adopta **Flutter Web** con el lenguaje **Dart** estructurado bajo *Clean Architecture*, separando las reglas de negocio puras (*Domain*) de las fuentes de datos (*Data*) y las vistas reactivas (*Presentation*) [7]. El tipado fuerte de Dart reduce errores en tiempo de compilación, mientras que su motor de renderizado y diseño responsivo adaptan la interfaz desde tarjetas compactas en escritorio hasta hojas modales flotantes en pantalla móvil. Para la captura y visualización espacial, el cliente integra la librería cartográfica **flutter_map** sobre teselas abiertas de **OpenStreetMap**, conectada con la API de Geolocalización de HTML5 y complementada con geocodificación inversa mediante **Nominatim**, evitando licencias comerciales privativas [8].

* **Reemplazo para pág. 18 párrafo 1 (Visión IA + Priorización):**
  > En lo relativo al componente diferenciador del sistema, el *backend* centraliza tres mecanismos de apoyo a la decisión. En primer lugar, la validación fotográfica emplea el modelo multimodal preentrenado **CLIP** (*Contrastive Language–Image Pretraining*, variante `Xenova/clip-vit-base-patch32`) ejecutado localmente en el servidor mediante clasificación *zero-shot*, contrastando etiquetas positivas de fauna frente a etiquetas de descarte (objetos, paisajes, personas o ilustraciones) para detectar reportes sin presencia animal [10]. En segundo lugar, la detección de posibles duplicados combina un filtrado geográfico y temporal con la fórmula de Haversine y técnicas de Procesamiento de Lenguaje Natural (PLN) basadas en normalización léxica y similitud del coseno sobre descripciones textuales [11]. Finalmente, el mecanismo de priorización ordena la bandeja del rescatista asignando mayor jerarquía a las alertas activas con mayor gravedad y condiciones críticas de vulnerabilidad.

* **Reemplazo para pág. 18 párrafo 2 (Base de datos + PostGIS):**
  > En el nivel de persistencia, la plataforma emplea **PostgreSQL** enriquecido con la extensión espacial **PostGIS**, garantizando propiedades ACID, integridad referencial entre perfiles, reportes y bitácoras, y consultas geográficas indexadas mediante índices **GiST** sobre tipos `geography(Point, 4326)` [12]. El acceso desde TypeScript se realiza mediante el ORM **Prisma**, que sincroniza los tipos de las entidades con el esquema de base de datos, previene inyecciones SQL mediante consultas parametrizadas y encapsula la ejecución segura de consultas geoespaciales nativas.

* **Reemplazo para pág. 18 párrafo 3 (Seguridad y Supabase Auth):**
  > Para la gestión de identidad y control de accesos, el sistema adopta **Supabase Auth** junto con un esquema de Control de Acceso Basado en Roles (RBAC) respaldado en `public.users`. La autenticación soporta credenciales locales (con hash criptográfico y verificación por correo electrónico), proveedores OAuth 2.0 (Google y Facebook) y sesiones anónimas temporales para permitir el reporte ciudadano sin fricción. El *backend* opera como arquitectura sin estado validando los JSON Web Tokens (JWT) firmados con criptografía asimétrica (**ES256**) contra el punto de enlace JWKS del servidor de identidad [13], mientras consulta en cada petición el rol y estado vigentes en base de datos para revocar privilegios en tiempo real si el administrador suspende una cuenta. El ciudadano que reporta sin cuenta recibe un código alfanumérico único generado de manera criptográficamente segura (`crypto.randomInt`) para consultar el avance público sin exponer datos personales.

---

### 2.4 Ajustes puntuales a Requerimientos (`RR`) e Historias de Usuario (`HU`)

| ID | Corrección exacta requerida para coherencia con el sistema real |
| :--- | :--- |
| **RR-001 / HU01** | Eliminar referencias a *«Apple»* (solo Google y Facebook están habilitados), eliminar *"Cifrar las contraseñas en PostgreSQL con bcrypt"* y sustituirlo por: **"Gestionar credenciales, cifrado y verificación de correo mediante Supabase Auth (JWT ES256 validado por JWKS en el backend)"**. Añadir mención a sesión anónima de Supabase y vinculación automática de reportes previos al iniciar sesión. |
| **RR-002 / HU02** | Precisar tamaño máximo real: validar peso máximo de imagen de **8 MB** (`config.uploads`) y tipo real mediante inspección de firma binaria (*magic bytes*: `image/jpeg` / `image/png`) para evitar videos renombreados (`CA02`). |
| **RR-003 / HU03** | Sustituir *"bandera `por_verificar: true`"* por **`verification_status: POR_VERIFICAR`** (enum `VERIFICADO`, `POR_VERIFICAR`, `DESCARTADO`), precisar que usa CLIP *zero-shot* (`SmartVisionAdapter`) y agregar que el rescatista verificado puede filtrar `POR_VERIFICAR` y descartar con el motivo `'no es un animal'`. |
| **RR-004 / HU04** | Cambiar *"Leaflet sobre OpenStreetMap"* por **`flutter_map` sobre OpenStreetMap** y especificar el adaptador `NominatimGeocodingAdapter` para calcular el sector aproximado en Quito. |
| **RR-006 / HU06** | Aclarar expresamente por privacidad que el aviso *«¿Es este animal?»* muestra distancia, tiempo transcurrido, sector y descripción, **sin revelar el código de seguimiento (`trackingCode`)** de terceros; y que el sistema impide vincular reportes a casos ya `CERRADO` o `DESCARTADO` (`HTTP 409`). |
| **RR-009 / HU09** | Verificar que las pestañas del panel coincidan con la implementación real (`Por prioridad`, `Asignados`, `Posibles duplicados`, `Por verificar`, `Todos`) y referenciar el cálculo normalizado WSM (`w1·Gravedad + w2·Antigüedad + w3·Distancia`) persistido en `system_config`. |
| **RR-010 a RR-013 / HU10–HU13** *(Nuevas incorporadas)* | Incorporar al capítulo metodológico (o Anexo II sin duplicar, Acuerdo 9) las 4 historias finales ya implementadas: **HU10** (*Revisión y Unión de Posibles Duplicados*), **HU11** (*Atención del Caso, Cambio de Estado y Bitácora*), **HU12** (*Indicadores Operativos y Parametrización de Umbrales*) y **HU13** (*Gestión de Usuarios y Roles*). |

> [!NOTE]
> **Cumplimiento del Acuerdo Interno 9 y 10:** Si colocas las fichas completas de Requerimientos, Historias de Usuario, Product Backlog y Sprint Backlog en el **Capítulo 2** (págs. 12–23 del documento), **no** vuelvas a pegarlas idénticas en el **ANEXO II**. Alternativamente, en el Capítulo 2 deja las tablas resumen (Requerimientos, Product Backlog, Sprint Backlog y un ejemplo representativo de HU) y traslada el catálogo extenso de las 10 Historias de Usuario al **ANEXO II (Manual Técnico)**. Consulta con tu tutora si prefiere reducir las fichas HU en el cuerpo principal para cumplir la extensión de 30–50 hojas.

---

## 3. Observación 3 — Artefactos de Scrum y Replanificación a 240 Horas

### 3.1 Corrección a `2.1 Metodología de Desarrollo — Roles`
En lugar de presentar tres roles aislados de equipo grande, añadir este párrafo aclaratorio:
> Debido a que el Trabajo de Integración Curricular es ejecutado por un único estudiante bajo dirección académica, los roles de Scrum se adaptan de la siguiente manera: la **directora del proyecto (Ing. Yadira Franco)** actúa como guía y validadora funcional equivalente al *Product Owner* al término de cada iteración; mientras que el **estudiante desarrollador (Carlos Puente)** asume la planificación del tablero, gestión del tiempo (*Scrum Master*) y la ingeniería completa de diseño, codificación, pruebas y despliegue (*Development Team*).

### 3.2 Product Backlog corregido (arregla cabecera rota `ITERACIÓ\nN` y estados reales)

| ID-PB | ID-HU | Historia de Usuario / Épica | Sprint | Estado real | Prioridad |
| :-: | :-: | :--- | :---: | :---: | :---: |
| PB001 | HU01 | Registro, inicio de sesión (correo/OAuth) y sesión anónima | 1 | Completado | Alta |
| PB002 | HU02 | Reporte rápido con foto (JPEG/PNG) sin necesidad de cuenta | 1 | Completado | Muy Alta |
| PB003 | HU04 | Ubicación georreferenciada con `flutter_map` y sector Nominatim | 1 | Completado | Muy Alta |
| PB004 | HU05 | Indicación de gravedad y condiciones de riesgo del animal | 1 | Completado | Alta |
| PB005 | HU03 | Validación automática de fotos sin animal con modelo IA CLIP | 2 | Completado | Media |
| PB006 | HU06 | Detección inteligente y aviso de posibles reportes duplicados | 2 | Completado | Muy Alta |
| PB007 | HU07 | Código único de seguimiento y confirmación compartible por WhatsApp | 2 | Completado | Alta |
| PB008 | HU08 | Consulta pública del estado del reporte y bitácora por código | 2 | Completado | Alta |
| PB009 | HU09 | Panel de rescate con priorización multicriterio ponderada | 3 | Completado | Muy Alta |
| PB010 | HU10 | Revisión, unión («Unir reportes») y descarte de posibles duplicados | 3 | Completado | Alta |
| PB011 | HU11 | Autoasignación de casos, transiciones de estado y bitácora inmutable | 3 | Completado | Alta |
| PB012 | HU12 | Indicadores operativos desde PostgreSQL y parametrización de umbrales | 3 | Completado | Media |
| PB013 | HU13 | Gestión de usuarios, verificación de rescate y edición de roles (`ADMIN`) | 3 | Completado | Media |

### 3.3 Sprint Backlog replanificado exactamente a **240 horas**

Tu tabla actual suma **242 horas** (`30+40+20+24+12+16+16+24+28+32 = 242 H`), deja por fuera las horas de pruebas formales, evaluación cuantitativa de IA y despliegue en la nube, y asigna `HU01` al Sprint 0. Esta distribución respeta el tope estricto de **240 horas** repartidas en **5 iteraciones (Sprint 0 a Sprint 4)**:

| Sprint | ID-SB | Nombre del Incremento / Actividad | ID-HU | Tareas principales ejecutadas | Horas |
| :---: | :---: | :--- | :---: | :--- | :---: |
| **Sprint 0** | **S0** | Configuración de ambiente, arquitectura y modelo BD | Base | Recopilación de requerimientos; diseño de Arquitectura Hexagonal (*backend*) y *Clean Architecture* (*frontend*); diseño e implementación del modelo PostgreSQL/PostGIS (`supabase/migrations` + Prisma); configuración inicial de Supabase Auth/Storage y repositorio Git. | **24 H** |
| **Sprint 1** | **S1.1** | Autenticación por roles y sesión anónima | HU01 | Integración Supabase Auth (correo, Google, Facebook, sesión anónima); validación JWT ES256/JWKS; triggers `on_auth_user_created_huellas`; registro segmentado con `PENDIENTE_VERIFICACION`; pantallas de login, registro y opciones de perfil. | **26 H** |
| **Sprint 1** | **S1.2** | Reporte rápido con foto, mapa y gravedad | HU02, HU04, HU05 | Endpoint `upload-photo` con validación binaria (*magic bytes*, máx. 8 MB) y almacenamiento temporal (`photo_uploads`); geolocalización HTML5 + `flutter_map` + `NominatimGeocodingAdapter`; selector de gravedad y condiciones. | **38 H** |
| **Sprint 2** | **S2.1** | Validación inteligente de imágenes con IA | HU03 | Integración local de `Xenova/clip-vit-base-patch32` (`SmartVisionAdapter`); reglas de umbral (`0.60`) y margen (`0.12`); flujo *«Cambiar foto»* / *«Continuar de todos modos»* con estado `POR_VERIFICAR`. | **22 H** |
| **Sprint 2** | **S2.2** | Detección inteligente de alertas duplicadas | HU06 | Preselección espacial PostGIS (`ST_DWithin` + índice GiST); distancia de Haversine; normalización de texto español y similitud del coseno; modal *«¿Es este animal?»* y unión al caso principal (`linked_reports_count`). | **26 H** |
| **Sprint 2** | **S2.3** | Confirmación, código único y seguimiento público | HU07, HU08 | Generación segura `crypto.randomInt` (8–10 caracteres); tarjeta de confirmación y enlace WhatsApp; vista pública `/seguimiento/:code` con línea de tiempo y refresco automático. | **20 H** |
| **Sprint 3** | **S3.1** | Panel de rescate priorizado, duplicados y bitácora | HU09, HU10, HU11 | Algoritmo multicriterio WSM (`computeMulticriteriaPriority`), pestañas `Por prioridad`/`Asignados`/`Posibles duplicados`/`Por verificar`/`Todos`, pares duplicados con unión/descarte, autoasignación y bitácora `ReportNote`. | **32 H** |
| **Sprint 3** | **S3.2** | Indicadores operativos, umbrales y gestión de roles | HU12, HU13 | Consultas SQL de métricas en PostgreSQL, tabla `system_config` con formulario en tiempo real, panel `/admin` para verificación de cuentas y edición de roles protegida con `requireAdmin`. | **20 H** |
| **Sprint 4** | **S4.1** | Pruebas, evaluación cuantitativa IA y despliegue | Calidad y Nube | Construcción y ejecución de **95 pruebas automatizadas** (`43` *backend* + `52` Flutter), pruebas funcionales/usabilidad ISO 25010, benchmark cuantitativo del modelo CLIP, despliegue en la nube (Supabase + API + PWA) y verificación operativa. | **32 H** |
| **TOTAL** | — | **Planificación completa TIC (5 Sprints)** | **HU01–HU13** | **Suma exacta conforme a la normativa ESFOT** | **240 H** |

---

## 4. Observación 4 — Diseño de Interfaces, Arquitectura, Base de Datos y Herramientas

### 4.1 Texto y estructura para `2.2 Diseño de interfaces (mockups)`
> *(Eliminar la subsección `Aplicación Móvil` y reemplazar `Sistema Web` por el enfoque real PWA responsivo.)*

**Herramienta utilizada para el diseño:** El prototipado de baja y media fidelidad se elaboró mediante **Figma** *(o reemplazar por la herramienta que realmente usaste antes de programar, p. ej., Figma / Excalidraw / Draw.io)*, definiendo una guía visual minimalista basada en alto contraste (grafito `#111113`), acento de marca verde rescate (`#17885A`), superficies con desenfoque (*glassmorphism*) sobre mapa en vivo y botones en forma de píldora adaptados a operación táctil con una sola mano.

**Pantallas clave diseñadas para la Plataforma Web Progresiva (móvil y escritorio):**
* **Figura 2.1.** *Prototipo del flujo de reporte ciudadano en móvil y escritorio:* muestra el visor cartográfico en tiempo real con la zona de carga fotográfica (JPG/PNG), la advertencia de IA (`POR_VERIFICAR`) y el modal de detección de posible duplicado (*«¿Es este animal?»*). **[Insertar captura real/mockup de Figma o interfaz limpia]**
* **Figura 2.2.** *Prototipo de confirmación y consulta pública por código:* presenta el código alfanumérico generado, el acceso directo a WhatsApp y la línea de estados (`Reportado`, `En ruta`, `Rescatado`, `Cerrado`) con ubicación en mapa. **[Insertar captura]**
* **Figura 2.3.** *Prototipo de autenticación, opciones de cuenta y panel operativo del rescatista:* incluye el inicio de sesión con correo/OAuth, la bandeja priorizada por urgencia y los controles de actualización de estado y descarte. **[Insertar captura]**

---

### 4.2 Texto y diagramas listos para `2.3 Diseño de la arquitectura`

#### **Arquitectura de Datos (Modelo Relacional y Geoespacial PostgreSQL/PostGIS)**
La persistencia se gestiona en **PostgreSQL** con extensión **PostGIS** (`supabase/migrations/20261116010200_huellas_uio_01_tables.sql`) y se mapea mediante **Prisma** (`apps/backend/prisma/schema.prisma`). La seguridad a nivel de fila (*Row Level Security*, RLS) restringe el acceso directo desde la API pública de Supabase para que toda regla de negocio e integridad pase exclusivamente por el *backend*. El modelo consta de seis entidades principales sincronizadas con `auth.users` (`supabase/migrations/20261116010200` a `20261212103000`):

1. **`public.users` (`id` UUID FK → `auth.users.id ON DELETE CASCADE`):** Almacena perfil aplicativo (`email`, `name`, `role` [`CIUDADANO`, `RESCATISTA`, `FUNDACION`, `ADMIN`], `status` [`ACTIVO`, `PENDIENTE_VERIFICACION`], `phone`, `coverage_zone`, `auth_provider`, `is_anonymous`, `profile_completed`). Se pobla y sincroniza automáticamente mediante los *triggers* `on_auth_user_created_huellas` y `on_auth_user_updated_huellas`.
2. **`public.reports` (`id` PK, `tracking_code` UNIQUE, `photo_url` UNIQUE):** Registra cada alerta animal con el resultado del análisis visual (`is_animal_detected`, `confidence_score`, `detected_label`, `verification_status`), estado operativo (`status`), asignación operativa (`assigned_to_id`, `assigned_at`), coordenadas WGS84 (`latitude`, `longitude`), columna espacial calculada **`location` (`geography(Point, 4326) GENERATED ALWAYS AS ... STORED`)** indexada con **GiST (`reports_location_gist_idx`)**, gravedad (`ESTABLE`, `NECESITA_AYUDA`, `URGENTE`), arreglo de condiciones (`conditions`), autoreferencia `parent_report_id` para consolidar reportes duplicados y contador `linked_reports_count` mantenido automáticamente por el *trigger* `refresh_linked_reports_count`. Incluye restricciones `CHECK` sobre formato del código (`^[A-Z0-9]{8,10}$`), rango válido de coordenadas y condiciones permitidas.
3. **`public.report_notes` (`id` PK, `report_id` FK → `reports.id`):** Bitácora cronológica inmutable de cambios de estado y notas registradas por rescatistas verificados (`author_id`).
4. **`public.photo_uploads` (`id` PK, `photo_url` UNIQUE, `uploader_key`):** Tabla de control previo que almacena el veredicto de CLIP generado en servidor (evitando que el cliente altere `isAnimalDetected`), controla el límite de fotos pendientes por usuario/IP (`MAX_PENDING_PHOTOS_PER_HOUR`) y habilita la limpieza periódica de imágenes huérfanas expiradas (`expires_at`).
5. **`public.dismissed_duplicate_pairs` (`report_a_id`, `report_b_id` UNIQUE):** Registra pares marcados como *«Son distintos»* en `HU10` mediante clave canónica ordenada (`report_a_id < report_b_id`) para no volver a sugerirlos.
6. **`public.system_config` (`id = 'default'`):** Persiste los umbrales de detección de duplicados (`duplicate_radius_meters`, `duplicate_window_minutes`, `duplicate_min_text_similarity`) y los pesos normalizados del algoritmo de priorización multicriterio (`weight_severity`, `weight_age`, `weight_distance`) configurables desde `HU12`.

*(Exportar este diagrama Mermaid como imagen PNG/SVG e insertarlo como **Figura 2.4 Modelo entidad-relación y geoespacial de Huellas UIO**):*

```mermaid
erDiagram
    AUTH_USERS ||--|| USERS : "1:1 trigger on_auth_user_created"
    USERS ||--o{ REPORTS : "user_id (ON DELETE SET NULL)"
    USERS ||--o{ REPORTS : "assigned_to_id (rescatista)"
    USERS ||--o{ REPORT_NOTES : "author_id (ON DELETE SET NULL)"
    USERS ||--o{ PHOTO_UPLOADS : "uploader_id (ON DELETE SET NULL)"
    USERS ||--o{ DISMISSED_DUPLICATE_PAIRS : "dismissed_by_id"
    USERS ||--o{ SYSTEM_CONFIG : "updated_by_id"
    REPORTS ||--o{ REPORTS : "parent_report_id (casos unidos)"
    REPORTS ||--o{ REPORT_NOTES : "report_id (ON DELETE CASCADE)"
    REPORTS ||--o| PHOTO_UPLOADS : "report_id (consumo idempotente)"
    REPORTS ||--o{ DISMISSED_DUPLICATE_PAIRS : "report_a_id / report_b_id"

    USERS {
        uuid id PK
        text email UK
        text name
        Role role
        AccountStatus status
        text phone
        text coverage_zone
        text auth_provider
        boolean is_anonymous
        boolean profile_completed
    }
    REPORTS {
        text id PK
        text tracking_code UK
        text photo_url UK
        boolean is_animal_detected
        float confidence_score
        VerificationStatus verification_status
        text status
        float latitude
        float longitude
        geography location "PostGIS Point 4326 (GIST)"
        Severity severity
        text[] conditions
        text parent_report_id FK
        int linked_reports_count
        uuid user_id FK
        uuid assigned_to_id FK
        timestamp assigned_at
    }
    REPORT_NOTES {
        text id PK
        text report_id FK
        uuid author_id FK
        text status
        text note
        timestamp created_at
    }
    PHOTO_UPLOADS {
        text id PK
        text photo_url UK
        text storage_path
        text uploader_key
        boolean is_animal_detected
        float confidence
        text detected_label
        timestamp expires_at
        timestamp consumed_at
        text report_id FK
    }
    DISMISSED_DUPLICATE_PAIRS {
        text id PK
        text report_a_id FK
        text report_b_id FK
        uuid dismissed_by_id FK
        timestamp created_at
    }
    SYSTEM_CONFIG {
        text id PK
        int duplicate_radius_meters
        int duplicate_window_minutes
        float duplicate_min_text_similarity
        float weight_severity
        float weight_age
        float weight_distance
    }
```

#### **Patrón Arquitectónico**
La plataforma adopta un enfoque desacoplado en dos niveles:
1. **En el servidor (*Backend*) — Arquitectura Hexagonal (Puertos y Adaptadores):** El núcleo del negocio reside en `domain/` (entidades puras, cálculo de Haversine, similitud del coseno, reglas de transición de estados y priorización) y `application/` (casos de uso e interfaces de puertos como `AnimalDetectionPort`, `DuplicateDetectionPort`, `GeocodingPort`, `PhotoStoragePort`, `AccessTokenVerifierPort`, `AccountAdminPort`). La infraestructura concreta (`infrastructure/`) implementa dichos puertos mediante adaptadores intercambiables (`SmartVisionAdapter`, `PrismaDuplicateDetectionAdapter`, `NominatimGeocodingAdapter`, `SupabasePhotoStorage`, `SupabaseJwtVerifier`, `SupabaseAccountAdmin`), inyectados desde una raíz de composición única (`container.ts`). Esto permite ejecutar toda la suite de pruebas de integración sin depender de red ni base externa mediante adaptadores en memoria.
2. **En el cliente (*Frontend PWA*) — *Clean Architecture* por características (*features*):** Organiza cada módulo (`auth`, `report`, `tracking`, `cases`, `admin`) en capas estrictas: `domain` (entidades en Dart puro, contratos de repositorio y un caso de uso por archivo sin dependencias de Flutter), `data` (modelos JSON, fuentes HTTP/Supabase y traducción de excepciones a `Failure`) y `presentation` (controladores reactivos `ChangeNotifier` y vistas). Las dependencias se resuelven mediante `get_it` en `injection_container.dart` y se validan automáticamente con `test/architecture_test.dart`.

*(Exportar como **Figura 2.5 Arquitectura general Hexagonal y Clean Architecture del sistema**):*

```mermaid
flowchart LR
    subgraph Cliente["Frontend PWA · Flutter Web (Clean Architecture)"]
        UI["Presentation: Pages & Widgets\n(flutter_map, GPS HTML5)"] --> UC_F["Domain: Pure Dart UseCases\n(AnalyzePhoto, FindDuplicates, Submit)"]
        UC_F --> DATA_F["Data: ApiClient + SupabaseAuthDataSource"]
    end

    subgraph Nube["Servicios Externos / Nube"]
        SB_AUTH["Supabase Auth\n(OAuth Google/FB, Email, Anónimo, JWKS)"]
        SB_ST["Supabase Storage\n(Bucket reportes)"]
        OSM["OpenStreetMap / Nominatim\n(Teselas y Geocodificación Inversa)"]
    end

    subgraph Backend["Backend REST API · Node.js + Express + TS (Hexagonal)"]
        HTTP["Adaptador Entrada HTTP\n(Routes, JWT ES256, RBAC, Rate Limit)"] --> APP["Application: UseCases + Ports"]
        APP --> DOM["Domain: Haversine, Coseno, Prioridad, Ciclo de Vida"]
        APP --> ADP_CLIP["SmartVisionAdapter\n(CLIP ViT-B/32 Local)"]
        APP --> ADP_PRISMA["Prisma Adapters\n(Users, Reports, PostGIS ST_DWithin)"]
        APP --> ADP_NOM["NominatimGeocodingAdapter"]
        APP --> ADP_ST["SupabasePhotoStorage / AccountAdmin"]
    end

    DB[("PostgreSQL 15 + PostGIS\n(GIST Index + Triggers)")]

    UI -->|Teselas| OSM
    DATA_F -->|Auth / Tokens| SB_AUTH
    DATA_F -->|HTTPS JSON + JWT Bearer| HTTP
    HTTP -->|JWKS ES256| SB_AUTH
    ADP_ST --> SB_ST
    ADP_ST --> SB_AUTH
    ADP_NOM --> OSM
    ADP_PRISMA --> DB
```

#### **Sistema Web (PWA)**
El sistema web se sirve como compilado estático optimizado de Flutter Web con *Service Worker* y manifiesto PWA (`manifest.json`), aplicando diseño adaptativo (*responsive*) con navegación inferior flotante en pantallas móviles y barra superior en escritorio. Todas las comunicaciones hacia el *backend* emplean HTTPS/JSON con cabeceras de seguridad (`nosniff`, `DENY`, `CSP default-src 'none'`, `Referrer-Policy: no-referrer`), control estricto de CORS por lista de orígenes y limitación de tasa (*rate limiting*) por usuario/IP.

---

### 4.3 Tabla completa para `2.4 Herramientas de desarrollo` (Sistema Web PWA)

> *(Eliminar las dos tablas vacías anteriores de `Aplicación Móvil` y reemplazar la de `Sistema Web` por una sola tabla consolidada y justificada con las versiones reales del repositorio `package.json` y `pubspec.yaml`.)*

**Tabla 2.1. Herramientas tecnológicas utilizadas en el desarrollo del sistema web progresivo «Huellas UIO»**

| Categoría | Herramienta / Tecnología (Versión) | Justificación técnica en la arquitectura |
| :--- | :--- | :--- |
| **Cliente PWA** | **Flutter Web / Dart** (`SDK ^3.13.7`) | Permite construir una aplicación web progresiva responsiva, instalable en móvil y escritorio desde un solo código base con tipado estático fuerte y separación estricta en *Clean Architecture*. |
| **Enrutamiento y Estado** | **go_router** (`^18.1.3`), **provider** (`^6.1.5+1`), **get_it** (`^9.3.0`) | Gestiona rutas compartibles por URL (`/seguimiento/:codigo`), inyección de dependencias desacoplada en el cliente y actualización reactiva de sesiones y formularios. |
| **Cartografía y GPS** | **flutter_map** (`^8.3.2`), **latlong2** (`^0.10.1`), **geolocator** (`^14.1.2`), **Nominatim (OSM)** | Renderiza mapas interactivos de código abierto (*OpenStreetMap*) sin costo por licencia, captura coordenadas mediante HTML5 Geolocation API y resuelve barrios/sectores de Quito por geocodificación inversa. |
| **Backend REST** | **Node.js**, **Express.js** (`^5.3.0`), **TypeScript** (`^7.0.2`) | Provee un entorno asíncrono de alta concurrencia para procesamiento de imágenes y consultas espaciales, con tipado estático estricto en puertos, casos de uso y DTOs. |
| **Validación y Seguridad HTTP** | **zod** (`^4.6.7`), **jose** (`^6.2.17`), **express-rate-limit** (`^8.7.1`), **multer** (`^2.5.0`) | Valida esquemas de entrada, verifica tokens JWT ES256 mediante JWKS sin estado, mitiga abuso en subidas anónimas de fotos y gestiona carga multipart en memoria para inspección de *magic bytes*. |
| **Visión por Computadora** | **@huggingface/transformers** (`^4.3.1`, modelo `Xenova/clip-vit-base-patch32`) | Ejecuta clasificación de imágenes *zero-shot* localmente en el servidor sin costos por llamada a APIs externas ni envío de fotos a terceros. |
| **Base de Datos y ORM** | **PostgreSQL + PostGIS**, **Prisma** (`^6.19.3`) | Asegura integridad ACID con tipos espaciales `geography(Point, 4326)` e índices **GiST** para `ST_DWithin`, combinando migraciones declarativas con tipado seguro. |
| **Identidad y Almacenamiento** | **Supabase Auth & Storage** (`@supabase/supabase-js ^2.119.0`, `supabase_flutter ^2.18.3`) | Centraliza autenticación local, OAuth 2.0 (Google/Facebook), sesiones anónimas y almacenamiento de fotografías con acceso privado gobernado por el *backend*. |
| **Pruebas y Control de Calidad** | **node:test + tsx + supertest** (`^7.3.2`), **flutter_test** | Automatiza pruebas unitarias de dominio, integración sobre PostGIS real, pruebas de caja negra HTTP y verificación automática de reglas arquitectónicas (`architecture_test.dart`). |

---

## 5. Observación 5 — Fundamentación, Documentación y Validación del Algoritmo de Duplicados

*(Ubicación sugerida: crear una subsección dedicada **2.5 Algoritmo de Detección Inteligente de Alertas Duplicadas** o incorporarla en el Capítulo 2/3 con sus ecuaciones numeradas `Ecuación (2.1)` – `(2.4)`.)*

### 5.1 Fundamentación y diseño en dos etapas

Para evitar falsos positivos y sobrecarga computacional al comparar un nuevo incidente contra toda la base histórica, `PrismaDuplicateDetectionAdapter.ts`, `similarity.ts` y `duplicates.ts` implementan un **filtro híbrido espacio-temporal + NLP en dos etapas**:

1. **Etapa 1 — Preselección espacial y temporal en PostGIS (`PrismaDuplicateDetectionAdapter.ts`):**
   Al recibir las coordenadas $(lat_q, lng_q)$ de un nuevo reporte, el servidor consulta la tabla `reports` filtrando exclusivamente casos principales (`parent_report_id IS NULL`), operativos (`status IN ('REPORTADO', 'EN_RUTA')`), no descartados (`verification_status <> 'DESCARTADO'`), dentro de la ventana temporal configurable $W = 48\text{ horas}$ y dentro del radio geodésico $R = 300\text{ metros}$ usando la función indexada **`ST_DWithin(location, point, R)`** sobre el índice GiST, limitando la preselección a los 50 registros más recientes.
2. **Etapa 2 — Refinamiento geométrico, análisis semántico y puntaje compuesto (`duplicates.ts` y `similarity.ts`):**
   - **Distancia geodésica exacta de Haversine** (asumiendo radio terrestre medio $R_T = 6\,371\,000\text{ m}$):
     $$d = 2 R_T \arcsin\left(\min\left(1, \sqrt{\sin^2\left(\frac{\Delta \phi}{2}\right) + \cos(\phi_1)\cos(\phi_2)\sin^2\left(\frac{\Delta \lambda}{2}\right)}\right)\right) \quad \text{Ecuación (2.1)}$$
     Se descarta todo candidato con $d > R$.
   - **Normalización léxica y vectorización en español (`tokenize`):** Se convierte el texto a minúsculas, se aplica descomposición Unicode **NFD** para suprimir tildes/diacríticos, se eliminan signos de puntuación, se filtran palabras de longitud $\le 2$ y una lista de **39 palabras vacías (*stopwords*)** del dominio (artículos, preposiciones y adverbios espaciales genéricos como *«cerca», «junto», «frente», «reporte», «rápido»*), y se aplica una reducción básica de plurales finales en `-s` para términos de más de 4 caracteres (*«perros»* → *«perro»*).
   - **Similitud del coseno (`cosineSimilarity`):** Con los vectores de frecuencia de términos (TF) $\vec{A}$ y $\vec{B}$ de ambas descripciones:
     $$\text{sim}(\vec{A}, \vec{B}) = \frac{\sum_{i} A_i B_i}{\sqrt{\sum_i A_i^2}\,\sqrt{\sum_i B_i^2}} \in [0, 1] \quad \text{Ecuación (2.2)}$$
     Si ambas descripciones contienen términos válidos y $\text{sim} < \theta_{\text{sim}}$ ($\theta_{\text{sim}} = 0.10$ configurable), el candidato se descarta por corresponder presumiblemente a un animal distinto en la misma esquina (p. ej., perro blanco vs. gato negro). Si alguna descripción está vacía o sin términos comparables, $\text{sim}$ toma valor nulo para no penalizar reportes rápidos sin texto.
   - **Puntaje de coincidencia compuesto (`score`):** Normalizando cercanía espacial $P = 1 - d / R \in [0, 1]$ y recencia temporal $T = 1 - \max(0, \Delta t) / W \in [0, 1]$:
     $$S_{\text{dup}} = \begin{cases} 0.40\,P + 0.25\,T + 0.35\,\text{sim}, & \text{si hay texto comparable} \\ 0.60\,P + 0.40\,T, & \text{si no hay texto comparable} \end{cases} \quad \text{Ecuación (2.3)}$$
   - Se ordena de forma descendente por $S_{\text{dup}}$ y se retornan hasta **3 candidatos** (`maxResults = 3`), **omitiendo deliberadamente `trackingCode`** en la respuesta JSON para preservar la privacidad de reportes ajenos (`HU06`/`HU08`).
   - Al elegir *«Sí, es el mismo»*, el caso padre hereda automáticamente la gravedad más alta (`maxSeverity`) e incrementa su contador `linked_reports_count`. Además, `CreateReport` rechaza con `HTTP 409 Conflict` cualquier intento de vincular un reporte a un caso ya `CERRADO` o `DESCARTADO`.

### 5.2 Validación documentada (respaldada por pruebas automatizadas reales)

| Escenario de validación | Condiciones de entrada | Resultado esperado del algoritmo | Resultado verificado en código/pruebas |
| :--- | :--- | :--- | :--- |
| **V-DUP-01: Coincidencia clara en radio y ventana** | Dos reportes separados ~15–111 m, `< 1 h`, textos *"perro café herido en la parada"* y *"perro café herido"* | Haversine `< 300 m`, `sim > 0.10`, retorna candidato con distancia y puntaje, **sin `trackingCode`** | **Aprobado** (`domain.test.ts`, `api.test.ts` y `PrismaDuplicateDetectionAdapter.db.test.ts` sobre PostGIS real) |
| **V-DUP-02: Misma zona, descripción incompatible** | Reporte a ~20 m: *"perro blanco grande"* vs. *"gato negro pequeño"* | `cosineSimilarity = 0 < 0.10`; candidato descartado automáticamente | **Aprobado** (`domain.test.ts`: verificación de similitud del coseno) |
| **V-DUP-03: Reportes rápidos sin descripción** | Uno o ambos reportes con descripción `null` o solo stopwords (*"hay un animal cerca"*) | No se descarta por texto; aplica fórmula $(0.60 P + 0.40 T)$ | **Aprobado** (`duplicates.ts` líneas 87–90 y `FindPossibleDuplicates`) |
| **V-DUP-04: Fuera de radio o ventana** | Separación `~400 m` (> 300 m) o antigüedad `> 48 h` | Excluido por `ST_DWithin` / filtro de dominio | **Aprobado** (`PrismaDuplicateDetectionAdapter.db.test.ts` contra PostGIS) |
| **V-DUP-05: Consolidación y bloqueo de cerrados** | Usuario elige *«Sí, es el mismo»* sobre caso abierto (`ESTABLE`) con reporte `URGENTE`; luego intento sobre caso `CERRADO` | Caso abierto hereda `URGENTE` y suma `linkedReportsCount = 1` sin duplicar alerta; caso `CERRADO` devuelve `HTTP 409` conservando la foto | **Aprobado** (`api.test.ts`: suite `HU06/HU07`) |

---

## 6. Observación 6 — Justificación y Evaluación del Algoritmo de Priorización Multicriterio

> [!NOTE]
> **Alineación completa Código ↔ Tesis:** El algoritmo completo descrito en esta sección ya se encuentra implementado y probado en `apps/backend/src/domain/reportLifecycle.ts` (`computeMulticriteriaPriority`), conectado a los pesos configurables en `public.system_config` (`HU12`) y expuesto al panel del rescatista en `ListRescuerReports.ts` (`HU09`).

### 6.1 Justificación del modelo multicriterio (Método de Suma Ponderada — WSM)

En operaciones de triaje urbano con recursos limitados, el orden cronológico simple (*FIFO*) posterga casos críticos (p. ej., un animal atropellado reportado después de varios avisos leves), mientras que ordenar únicamente por gravedad provoca **inanición (*starvation*)** de alertas de severidad intermedia acumuladas durante horas. Para resolver ambos problemas se adopta un **Modelo de Suma Ponderada (*Weighted Sum Model*, WSM)** normalizado en $[0, 1]$, interpretable y determinista:

$$P(r, u) = w_1 \cdot G(r) + w_2 \cdot A(r) + w_3 \cdot D(r, u), \quad \text{con } w_1 + w_2 + w_3 = 1 \quad \text{Ecuación (2.4)}$$

Donde cada criterio se normaliza al intervalo $[0, 1]$ para evitar sesgos de escala:
1. **Índice de Gravedad y Condiciones ($G \in [0, 1]$):** Combina la severidad percibida (`ESTABLE = 0.25`, `NECESITA_AYUDA = 0.60`, `URGENTE = 0.85`) con un incremento de $+0.05$ por condición crítica (`ATROPELLADO`, `HERIDO`) y $+0.025$ por condición adicional (`ATRAPADO`, `SIN_COMIDA`), acotado a $1.0$. Se asigna el mayor peso **$w_1 = 0.55$** porque la integridad vital del animal prima en todo protocolo de rescate.
2. **Factor de Antigüedad / Envejecimiento Dinámico ($A \in [0, 1]$):** Definido como $A(r) = \min\left(1, \frac{\Delta t_{\text{horas}}}{H_{\max}}\right)$ (con horizonte $H_{\max} = 24\text{ h}$). Con peso **$w_2 = 0.25$**, garantiza que un caso de severidad media incremente gradualmente su puntaje conforme transcurre el tiempo, evitando que quede rezagado indefinidamente.
3. **Proximidad Geográfica al Rescatista ($D \in [0, 1]$):** Definido mediante distancia de Haversine respecto a la ubicación del rescatista $u$ y un radio operativo urbano de referencia ($R_{\text{op}} = 15\text{ km}$ para el DMQ): $D(r, u) = \max\left(0, 1 - \frac{d(r, u)}{R_{\text{op}}}\right)$ (o valor neutro $0.5$ si el rescatista no comparte GPS). Con peso **$w_3 = 0.20$**, optimiza tiempos de traslado sin anteponer un caso leve muy cercano por encima de una emergencia grave en otra parroquia.

### 6.2 Tabla de evaluación por escenarios comparativos (validación del comportamiento multicriterio)

| Caso | Gravedad y condiciones | $G$ | Antigüedad ($\Delta t$) | $A$ ($H_{\max}=24\text{h}$) | Distancia al rescatista | $D$ ($R_{\text{op}}=15\text{km}$) | Puntaje ($0.55G + 0.25A + 0.20D$) | Posición resultante |
| :---: | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **C1** | `URGENTE` + `ATROPELLADO`, `HERIDO` | 0.95 | 0.5 h | 0.021 | 4.0 km | 0.733 | **0.674** | **1.º** (Emergencia inmediata) |
| **C2** | `NECESITA_AYUDA` + `ATRAPADO` | 0.625 | 18.0 h | 0.750 | 3.0 km | 0.800 | **0.691** *(supera tras 18 h de espera)* | **1.º / 2.º** (Anti-inanición) |
| **C3** | `NECESITA_AYUDA` (sin condiciones) | 0.60 | 1.0 h | 0.042 | 1.5 km | 0.900 | **0.521** | **3.º** |
| **C4** | `ESTABLE` (sin condiciones) | 0.25 | 2.0 h | 0.083 | 0.5 km | 0.967 | **0.352** | **4.º** (Muy cercano pero leve) |

> **Conclusión analítica para la tesis:** La tabla demuestra matemáticamente dos propiedades exigidas en el diseño: (1) un reporte leve a 500 m (`C4 = 0.352`) no desplaza a una emergencia crítica a 4 km (`C1 = 0.674`), y (2) un caso moderado rezagado por 18 horas (`C2 = 0.691`) asciende progresivamente para garantizar atención oportuna.

---

## 7. Observación 7 — Evaluación Cuantitativa del Modelo de IA (CLIP)

### 7.1 Especificación técnica implementada (`SmartVisionAdapter.ts`)

* **Modelo:** `Xenova/clip-vit-base-patch32` ejecutado localmente mediante `@huggingface/transformers` en clasificación *zero-shot* (`hypothesis_template: "a photo of {}."`).
* **Espacio de etiquetas:**
  * *Positivas (3):* `a dog or puppy`, `a cat or kitten`, `a bird, horse, cow or wild animal`.
  * *Negativas (5):* `a person, human face or selfie`, `a room, furniture, desk or object`, `a street, car, building or landscape`, `a screenshot, text or document`, `a cartoon, drawing, illustration, emoji, sticker or meme`.
* **Regla de decisión:** Se acepta la imagen como animal real (`hasAnimal = true`) únicamente si la mejor etiqueta animal cumple simultáneamente:
  1. Confianza mínima absoluta: $P_{\text{animal}} \ge 0.60$ (`ANIMAL_THRESHOLD`).
  2. Margen discriminativo sobre la mejor etiqueta negativa: $P_{\text{animal}} - P_{\text{no\_animal}} \ge 0.12$ (`ANIMAL_MARGIN`).
  En caso contrario, se clasifica como `persona_detectada` o `objeto_o_paisaje` y el servidor devuelve una advertencia estructurada para que el ciudadano cambie la fotografía o continúe marcando el reporte como `POR_VERIFICAR`.

### 7.2 Protocolo experimental y plantillas listas para reportar métricas reales

Para presentar resultados cuantitativos auténticos y defendibles ante el tribunal, arma una carpeta con un conjunto balanceado de **al menos 60 a 100 imágenes reales** (idealmente 100: 50 positivas y 50 negativas, todas JPEG/PNG) distribuidas en 6 subcategorías:
1. Perros callejeros/en vía pública en distintos ángulos y luz (25 fotos, clase positiva).
2. Gatos y otra fauna urbana (aves/otros) (25 fotos, clase positiva).
3. Calles, paisajes y autos sin animales (15 fotos, clase negativa).
4. Personas / *selfies* (12 fotos, clase negativa).
5. Objetos cotidianos, capturas de pantalla o texto (13 fotos, clase negativa).
6. Dibujos, caricaturas, *memes* o *stickers* de animales (10 fotos, clase negativa — evalúa específicamente la regla del margen y la etiqueta negativa anti-ilustraciones).

Ejecuta `SmartVisionAdapter.detectAnimal(...)` sobre todas esas imágenes midiendo `Date.now()` / `performance.now()` por imagen (después de `warmUp()` para separar el tiempo de carga inicial del modelo del tiempo de inferencia por reporte) y completa las tablas siguientes con los valores exactos obtenidos:

**Tabla 3.X. Matriz de confusión del clasificador visual CLIP (`Xenova/clip-vit-base-patch32`) sobre el conjunto de prueba ($N = [N]$)**

| Clase real \ Predicción del modelo | Animal detectado (`hasAnimal = true`) | Sin animal (`hasAnimal = false`) | Total real |
| :--- | :---: | :---: | :---: |
| **Contiene animal real (Positivo)** | $VP = [\text{COMPLETAR}]$ | $FN = [\text{COMPLETAR}]$ | $[N_+]$ |
| **No contiene animal real / Ilustración (Negativo)** | $FP = [\text{COMPLETAR}]$ | $VN = [\text{COMPLETAR}]$ | $[N_-]$ |
| **Total predicho** | $[VP+FP]$ | $[FN+VN]$ | $[N]$ |

**Tabla 3.Y. Métricas cuantitativas de desempeño y latencia de inferencia del modelo IA**

| Métrica | Fórmula | Resultado obtenido | Interpretación en Huellas UIO |
| :--- | :---: | :---: | :--- |
| **Exactitud (*Accuracy*)** | $(VP + VN) / N$ | $[\text{COMPLETAR}]\%$ | Proporción global de fotografías clasificadas correctamente. |
| **Precisión (*Precision*)** | $VP / (VP + FP)$ | $[\text{COMPLETAR}]\%$ | Confiabilidad cuando el modelo aprueba directamente una foto como animal. |
| **Sensibilidad (*Recall*)** | $VP / (VP + FN)$ | $[\text{COMPLETAR}]\%$ | Capacidad de no rechazar erróneamente animales reales en condiciones adversas de luz/calle. |
| **Puntaje F1 (*F1-Score*)** | $2 \cdot \frac{\text{Precision} \cdot \text{Recall}}{\text{Precision} + \text{Recall}}$ | $[\text{COMPLETAR}]\%$ | Equilibrio armónico entre precisión y sensibilidad. |
| **Tasa de Falsos Positivos (FPR)** | $FP / (FP + VN)$ | $[\text{COMPLETAR}]\%$ | Fotos sin animal (o memes/dibujos) aprobadas sin pasar a `POR_VERIFICAR`. |
| **Latencia media de inferencia** | $\bar{t}$ tras *warm-up* | $[\text{COMPLETAR}]\text{ ms}$ | Impacto promedio en tiempo de respuesta al subir la foto en el Paso 1. |
| **Latencia percentil 95 (p95)** | $P_{95}(t)$ | $[\text{COMPLETAR}]\text{ ms}$ | Tiempo máximo observado en el 95 % de las cargas fotográficas. |

> **Nota metodológica útil para la defensa:** Incluso si el modelo arroja un pequeño porcentaje de falsos negativos ($FN$) en animales muy oscuros, lejanos o parcialmente ocultos, el diseño del sistema **no bloquea al ciudadano**: la opción *«Continuar de todos modos»* (`POR_VERIFICAR`) garantiza un **100 % de continuidad en emergencias reales**, delegando la decisión final al rescatista humano.

---

## 8. Observación 8 — Documentación del Desarrollo de Cada Sprint (Capítulo 3)

Cada Sprint en el Capítulo `3 RESULTADOS` debe seguir exactamente la estructura exigida por la plantilla: **Detalle**, **Resultado** y **Captura de su implementación** (referenciada como `Figura 3.X`).

### **3.1 Sprint 0. Configuración del ambiente de desarrollo**
* **Detalle:** Se levantó la estructura monorepo separada en `apps/backend` (Express + TypeScript + Prisma bajo Arquitectura Hexagonal) y `apps/flutter_app` (Flutter Web PWA bajo *Clean Architecture*). Conforme al diseño metodológico, en este sprint se implementó el modelo de base de datos relacional y geoespacial en PostgreSQL/PostGIS (`supabase/migrations/20261116010200_huellas_uio_01_tables.sql` y `20261116010218_huellas_uio_02_triggers.sql`) junto con `prisma/schema.prisma`, creando las tablas `users`, `reports`, `report_notes` y `photo_uploads`, índices GiST, restricciones de integridad y políticas RLS. Se configuró además el proyecto en Supabase (Auth, Storage bucket `reportes` y PostGIS) y la configuración de variables de entorno.
* **Resultado:** Entorno de desarrollo operativo con compilación tipada en ambos proyectos, base de datos desplegada en Supabase con triggers activos y almacenamiento privado de fotografías configurado.
* **Evidencia:**
  * `Figura 3.1.` Diagrama/esquema aplicado en PostgreSQL/PostGIS mostrando las tablas e índices geoespaciales (`reports_location_gist_idx`). **[Insertar captura del SQL Editor / Table Editor de Supabase]**
  * `Figura 3.2.` Estructura modular de carpetas del *backend* hexagonal y cliente Flutter PWA. **[Insertar captura limpia del árbol del repositorio o verificación `flutter test test/architecture_test.dart`]**

### **3.2 Sprint 1. Autenticación por roles, captura fotográfica, geolocalización y gravedad (HU01, HU02, HU04, HU05)**
* **Detalle:** Se desarrolló el módulo de registro e inicio de sesión (`auth.routes.ts`, `SupabaseJwtVerifier.ts`, `AuthPage`, `SessionController`) soportando correo/contraseña, OAuth 2.0 (Google y Facebook), estado `PENDIENTE_VERIFICACION` para rescatistas/fundaciones y sesiones anónimas con vinculación posterior de reportes (`ClaimAnonymousReports`). En paralelo, se construyó el flujo público de reporte en el cliente y *backend*: carga fotográfica JPEG/PNG validada por firma binaria (`UploadReportPhoto`), mapa interactivo vivo en `flutter_map` con detección HTML5, pin ajustable y resolución de barrio/parroquia mediante `NominatimGeocodingAdapter`, más el selector de gravedad (`Estable`, `Necesita ayuda`, `Urgente`) y condiciones (`Herido`, `Atropellado`, `Sin comida`, `Atrapado`).
* **Resultado:** Los ciudadanos reportan incidentes desde la primera pantalla sin necesidad de crear cuenta, con coordenadas validadas en el DMQ, sector estimado automáticamente y niveles de severidad persistidos para el triaje.
* **Evidencia:**
  * `Figura 3.3.` Pantalla principal del Mapa Vivo de Quito y selector de fotografía en vista móvil/escritorio (`PhotoStep`). **[Insertar captura]**
  * `Figura 3.4.` Ajuste de ubicación en mapa con resolución de sector y selección de gravedad/condiciones (`DetailsStep`). **[Insertar captura]**
  * `Figura 3.5.` Registro de rescatista y pantalla de cuenta pendiente de verificación / opciones de perfil (`AuthPage`). **[Insertar captura]**

### **3.3 Sprint 2. Validación visual IA, detección de duplicados y seguimiento público (HU03, HU06, HU07, HU08)**
* **Detalle:** Se integró `SmartVisionAdapter` con `Xenova/clip-vit-base-patch32` para analizar cada foto en el servidor y persistir su resultado en `photo_uploads`, mostrando la advertencia interactiva cuando no se detecta un animal. Se implementó el motor de duplicados (`PrismaDuplicateDetectionAdapter`, `rankDuplicateCandidates`, `cosineSimilarity`, `haversineMeters`) junto con el modal *«¿Es este animal?»* y la herencia de gravedad hacia el caso padre. Finalmente, se programó la generación segura de códigos de seguimiento alfanuméricos de 8–10 caracteres (`generateTrackingCode`), la pantalla de confirmación con botón directo de WhatsApp (`DoneStep`) y la vista pública `/seguimiento/:codigo` con línea de tiempo y refresco automático (`TrackingPage`).
* **Resultado:** Se filtran imágenes sin fauna sin bloquear emergencias (`POR_VERIFICAR`), se consolidan alertas repetidas del mismo incidente evitando traslados dobles y cualquier ciudadano consulta en tiempo real el avance de su reporte sin iniciar sesión.
* **Evidencia:**
  * `Figura 3.6.` Diálogo de advertencia generado por CLIP ante una fotografía sin animal (*«Cambiar foto»* / *«Continuar de todos modos»*). **[Insertar captura]**
  * `Figura 3.7.` Aviso de posible duplicado (*«¿Es este animal?»*) mostrando distancia en metros, tiempo transcurrido y descripción existente. **[Insertar captura]**
  * `Figura 3.8.` Pantalla de confirmación con código único de seguimiento y vista pública de estado con línea de tiempo y mapa. **[Insertar captura]**

### **3.4 Sprint 3. Panel de rescate priorizado, duplicados, bitácora y administración operativa (HU09–HU13)**
* **Detalle:** Se implementaron las rutas protegidas de rescatistas (`rescuer.routes.ts` bajo `authenticateJWT` + `requireVerifiedRescuer`) y de administración (`adminRoutes` bajo `authenticateJWT` + `requireAdmin`). En el módulo operativo (`CasesPage`, `CasesController`, `ListRescuerReports`), se integró el algoritmo multicriterio WSM (`computeMulticriteriaPriority`) con las pestañas **`Por prioridad`**, **`Asignados`**, **`Posibles duplicados`**, **`Por verificar`** y **`Todos`**, permitiendo consolidar o descartar pares candidatos (`MergeDuplicateReports`, `DismissDuplicatePair`), autoasignarse casos (`AssignCase`), descartar falsos positivos (`DiscardReport`), avanzar estados (`UpdateCaseStatus`) y registrar notas inmutables sin cambiar estado (`AddCaseNote`). En el módulo administrativo (`AdminPage`, `AdminController`), se implementaron los tableros de indicadores operativos desde PostgreSQL (`GetOperationalMetrics`), el formulario persistido en `system_config` para parametrizar umbrales y pesos (`UpdateSystemConfig`), la verificación de rescatistas (`ChangeAccountVerification`) y la edición de roles (`UpdateAccountRole`).
* **Resultado:** Solo el personal autorizado accede a las operaciones de rescate (`HTTP 403` para cuentas pendientes o ciudadanos) y a la administración (`HTTP 403` para no administradores), aplicando de inmediato los parámetros guardados en la priorización y en la detección de duplicados.
* **Evidencia:**
  * `Figura 3.9.` Panel operativo de rescate con tarjetas rankeadas por puntaje multicriterio (`#1`, `#2`…), distancia al rescatista y botón *«Asignarme este caso»*. **[Insertar captura]**
  * `Figura 3.10.` Pestaña *«Posibles duplicados»* mostrando pares con distancia, diferencia de tiempo, similitud de texto y acciones *«Unir reportes»* / *«Son distintos»*. **[Insertar captura]**
  * `Figura 3.11.` Panel administrativo (`/admin`) mostrando indicadores operativos, formulario de parámetros (`system_config`) y tabla de usuarios con *«Editar rol»*. **[Insertar captura]**

### **3.5 Sprint 4. Aseguramiento de calidad, evaluación del modelo IA y despliegue en la nube**
* **Detalle:** Se consolidó la batería de pruebas automatizadas en *backend* (unitarias de dominio, integración contra PostGIS real y pruebas de API HTTP) y cliente Flutter (reglas de *Clean Architecture*, dominio, controladores y refresco automático), se diseñó la evaluación cuantitativa del modelo CLIP y se realizó el despliegue en la nube de la base de datos/auth/storage (Supabase), API REST y aplicación web PWA.
* **Resultado:** Sistema verificado integralmente sin fallos críticos ni violaciones de arquitectura, accesible desde navegador web en escritorio y dispositivos móviles.
* **Evidencia:** Las tablas de pruebas ejecutadas, métricas del modelo IA y capturas de funcionamiento en producción se detallan en las secciones **3.6 Pruebas del Sistema** y **3.7 Despliegue y Validación en Producción**.

---

## 9. Observación 9 — Ejecución y Documentación de Pruebas de Software

### 9.1 Estrategia conforme a ISO/IEC 25010 y Acuerdo Interno 8

> **Regla TSDS (Acuerdo 8):** Mínimo 3 pruebas por componente; el *backend* no realiza pruebas de compatibilidad.

Se estructuran las pruebas sobre la norma **ISO/IEC 25010** evaluando:
* **Adecuación funcional e Integración (Backend y Frontend):** pruebas de caja negra HTTP sobre la API REST (`supertest`) y casos de uso/controladores en Flutter.
* **Mantenibilidad / Integridad arquitectónica (Frontend y Backend):** verificación automatizada de separación de capas (`architecture_test.dart` y compilación estricta TypeScript).
* **Seguridad (Backend):** autenticación JWT, bloqueo RBAC (`401` / `403`), control de doble envío / condición de carrera, limitación de tasa, ocultamiento de `trackingCode` en duplicados y cabeceras HTTP seguras.
* **Usabilidad y Portabilidad PWA (Frontend):** pruebas en navegadores de escritorio y móvil (Chrome/Edge/móvil responsivo).

### 9.2 Resultados reales observados de las suites automatizadas del proyecto

**Tabla 3.1. Resumen de pruebas automatizadas ejecutadas en el componente Backend (`pnpm test`)**

| Suite / Archivo (`apps/backend/src`) | Tipo de prueba | N.º de casos | Resultado observado | Cobertura principal |
| :--- | :--- | :---: | :---: | :--- |
| `domain/domain.test.ts` | Unitaria (Dominio puro) | 10 | **10/10 Aprobadas** | Haversine, similitud del coseno, código alfanumérico, prioridad WSM (`computeMulticriteriaPriority`), detección de pares duplicados (`findDuplicatePairs`), transiciones de estado, descarte y firma binaria. |
| `infrastructure/adapters/PrismaDuplicateDetectionAdapter.db.test.ts` | Integración BD real (PostgreSQL + PostGIS) | 1 | **1/1 Aprobada** | Preselección espacial `ST_DWithin` sobre índice GiST contra Supabase PostGIS real + cálculo exacto de Haversine. |
| `tests/api.test.ts` | Integración / Caja negra HTTP (`supertest`) | 32 | **32/32 Aprobadas** | HU01 RBAC, `403` pendiente y `DELETE /auth/me`; HU02–HU08; HU09–HU11 asignación, bitácora pública y consolidación/descarte de pares duplicados; HU12–HU13 métricas, `system_config`, edición de roles y `403` no-admin; cabeceras HTTP seguras. |
| **Total Backend** | **Unitarias + Integración API + PostGIS** | **43** | **43/43 Aprobadas (0 fallos)** | Tiempo total observado: **~4.42 s** contra Supabase en línea. |

**Tabla 3.2. Resumen de pruebas automatizadas ejecutadas en el componente Frontend PWA (`flutter test`)**

| Archivo (`apps/flutter_app/test`) | Tipo de prueba | N.º de casos | Resultado observado | Cobertura principal |
| :--- | :--- | :---: | :---: | :--- |
| `architecture_test.dart` | Verificación arquitectónica | 3 | **3/3 Aprobadas** | Valida que `domain` no importe Flutter ni paquetes externos, que `domain` no dependa de `data`/`presentation` y que `presentation` no dependa directamente de `data`. |
| `features/admin_test.dart` | Unitaria de casos de uso (`ADMIN`) | 6 | **6/6 Aprobadas** | `VerifyAccount`, `RevokeVerification`, `UpdateSystemConfig` (rangos y pesos) y `UpdateAccountRole` (HU12–HU13). |
| `features/auth_tracking_cases_test.dart` | Unitaria Auth, Seguimiento y Casos | 24 | **24/24 Aprobadas** | `RegisterUser`, `SocialLogin`, `ResetPassword`, `UpdateEmail`, `DeleteAccount`, `GetCaseStatus`, `UpdateCaseStatus`, `AddCaseNote`, `AssignCase` y `MergeDuplicateReports` (HU01–HU11). |
| `features/report/report_domain_test.dart` y `report_controller_test.dart` | Unitaria de dominio y controlador | 12 | **12/12 Aprobadas** | `PhotoValidator` por bytes reales (rechazo GIF/MP4/>8 MB), `AnalyzeReportPhoto`, `QuitoSectorEstimator`, `SubmitReport`, `FindPossibleDuplicates`, protección contra doble toque en envío. |
| `features/tracking_auto_refresh_test.dart` | Comportamiento temporal | 4 | **4/4 Aprobadas** | Refresco automático por código, detención al cerrar caso, conservación ante fallo de red y pausa en segundo plano. |
| `widgets/huellas_mascot_test.dart` | Pruebas de widget UI | 3 | **3/3 Aprobadas** | Renderizado en todos los estados expresivos y respeto de `disableAnimations`. |
| **Total Frontend PWA** | **Arquitectura + Unitarias + Controladores + Widgets** | **52** | **52/52 Aprobadas (0 fallos)** | Análisis estático `flutter analyze --no-pub`: **0 errores / 0 advertencias**. |

### 9.3 Casos de prueba funcionales detallados del aporte diferenciador (Caja Negra y Usabilidad)

Completar la columna **"Evidencia / Estado"** al momento de validar la versión final desplegada:

**Tabla 3.3. Matriz de pruebas funcionales sobre el aporte diferenciador del sistema**

| ID Prueba | Característica ISO 25010 | Funcionalidad evaluada | Datos de entrada / Pasos | Resultado esperado | Resultado obtenido |
| :---: | :--- | :--- | :--- | :--- | :--- |
| **CP-01** | Adecuación funcional | Validación IA de foto sin animal (RF03) | Subir imagen JPG válida de una calle vacía o silla (`NOANIMAL`) y luego una foto real de un perro. | La calle dispara diálogo *«Foto no válida»* (`POR_VERIFICAR` si continúa); el perro se aprueba directamente (`VERIFICADO`). | `[Aprobado / Captura Fig. 3.X]` |
| **CP-02** | Seguridad / Fiabilidad | Rechazo de archivo falsificado (RF02) | Renombrar un archivo `.mp4` a `.jpg` e intentar subirlo en el Paso 1. | El servidor inspecciona firma binaria (*magic bytes*) y rechaza con `HTTP 400`, mostrando mensaje claro sin guardar archivo. | `[Aprobado — verificado en api.test.ts y report_domain_test.dart]` |
| **CP-03** | Adecuación funcional | Detección inteligente de duplicado (RF06) | Crear Reporte A en `(-0.1800, -78.4800)` con texto *"perro café herido en la parada"*; crear Reporte B a `~15 m` con texto *"perro café herido"*. | Antes de enviar B aparece *«¿Es este animal?»* mostrando distancia y descripción de A, sin mostrar el código de A; al confirmar *«Sí, es el mismo»* se vincula y aumenta `linkedReportsCount`. | `[Aprobado — verificado en api.test.ts y PostGIS]` |
| **CP-04** | Adecuación funcional | No duplicación con descripción distinta (RF06) | Crear Reporte C en la misma esquina que A, pero con descripción *"gato negro atrapado en poste"*. | Similitud del coseno `< 0.10`: el sistema **no** muestra falso aviso de duplicado y registra C como caso independiente. | `[Aprobado — verificado en domain.test.ts]` |
| **CP-05** | Seguridad | Aislamiento de rescatista pendiente (RF01) | Registrar cuenta `RESCATISTA`, verificar correo e intentar consultar `/api/v1/rescuer/reports`. | Devuelve `HTTP 403` con estado `PENDIENTE_VERIFICACION`; tras aprobación por `ADMIN`, concede acceso inmediato sin reloguearse. | `[Aprobado — verificado en api.test.ts]` |
| **CP-06** | Adecuación funcional | Trazabilidad pública en tiempo real (RF08) | Enviar reporte anónimo, copiar código de 10 caracteres, cambiar estado a `EN_RUTA` con nota desde panel rescatista y consultar en ventana incógnito. | La línea de tiempo avanza a `En ruta`, muestra la nota del rescatista y el mapa del caso sin exponer datos del denunciante. | `[Aprobado / Captura Fig. 3.X]` |
| **CP-07** | Usabilidad / Portabilidad | Operación responsiva PWA (móvil y escritorio) | Abrir la PWA en navegador móvil (360×800 px) y escritorio (1366×768 px); probar flujo completo de reporte e instalación PWA. | Sin desbordamientos ni texto truncado ilegible; píldora inferior navegable; descarga/instalación PWA funcional en Chrome/Edge. | `[COMPLETAR CON RESULTADO DE PRUEBA]` |

---

## 10. Observación 10 — Evidencia de Despliegue y Funcionamiento

Para documentar el Objetivo Específico 5 (*"Desplegar la aplicación web progresiva en un entorno en la nube para su puesta en funcionamiento"*), añadir una subsección **3.X Despliegue y Verificación en Entorno Productivo**:

### 10.1 Arquitectura de despliegue propuesta para documentar

1. **Capa de Datos, Identidad y Almacenamiento (Supabase Cloud):**
   - Proyecto gestionado en la nube con PostgreSQL + PostGIS activo, migraciones SQL ejecutadas (`20261116010200` y `20261116010218`), RLS habilitado en todas las tablas, proveedores OAuth (Google/Facebook) configurados con URLs de redirección productivas y bucket privado `reportes`.
2. **Capa de Lógica de Negocio e IA (Backend Node.js/Express + CLIP):**
   - Desplegado en `[NOMBRE DEL PROVEEDOR: p. ej. Render / Railway / Fly.io / VPS]` bajo HTTPS, configurado con variables de entorno seguras (`DATABASE_URL`, `SUPABASE_URL`, `SUPABASE_SECRET_KEY`, `CORS_ORIGIN`, `TRUST_PROXY=1`, `NODE_ENV=production`) y precarga inicial del modelo CLIP (`SmartVisionAdapter.warmUp()`).
3. **Capa de Presentación (Frontend PWA Flutter Web):**
   - Compilado de producción generado mediante `flutter build web` (compilación verificada en `apps/flutter_app/build/web`) con inyección de variables `--dart-define=API_URL=...`, `SUPABASE_URL=...` y `SUPABASE_PUBLISHABLE_KEY=...`, alojado en `[NOMBRE DEL PROVEEDOR: p. ej. Vercel / Cloudflare Pages / Netlify / Firebase Hosting]` con HTTPS obligatorio para habilitar `navigator.geolocation` y el *Service Worker* de la PWA.

### 10.2 Lista de capturas y pruebas de verificación en producción a incluir

* **Tabla 3.X. Verificación de servicios desplegados en la nube:**
  - `GET https://[TU-API]/api/v1/health` → respuesta esperada `HTTP 200 {"ok": true}`.
  - Acceso HTTPS al dominio web `https://[TU-APP]` desde navegador de escritorio y dispositivo móvil real (probando geolocalización HTML5 real en Quito, carga de foto real hacia Supabase Storage y generación de código de seguimiento).
* **Capturas recomendadas (`Figuras 3.12 – 3.15`):**
  1. Panel de Supabase Cloud mostrando tablas pobladas con datos reales de prueba y bucket `reportes` con fotos almacenadas.
  2. Panel del servicio de despliegue del *backend* (*logs* de arranque mostrando `"Modelo IA CLIP listo en memoria"` y respuesta `200` de `/health`).
  3. Navegador en dispositivo móvil real mostrando la PWA instalada / en ejecución en la URL pública HTTPS con geolocalización detectada en un sector real de Quito.

---

## 11. Observación 11 — Conclusiones, Recomendaciones, Referencias IEEE y Anexos

### 11.1 `4 CONCLUSIONES` *(listas para pegar, con viñetas y evaluando cada objetivo)*

* Se determinaron de manera estructurada los requerimientos funcionales (`RR-001` a `RR-013`), no funcionales y las historias de usuario (`HU01` a `HU13`) de **Huellas UIO** alineados con los roles reales de ciudadano, rescatista/fundación y administrador, logrando un flujo público sin fricción para emergencias y un control estricto de privilegios para personal de rescate y administración.
* Se diseñó e implementó una arquitectura desacoplada basada en Arquitectura Hexagonal en el *backend* (`TypeScript` / `Express.js`) y *Clean Architecture* en el cliente `Flutter Web`, respaldada por un modelo relacional y geoespacial en `PostgreSQL`/`PostGIS` que protege la integridad de los reportes mediante restricciones `CHECK`, disparadores automáticos, configuración operativa persistida (`system_config`) y verificación de identidad sin estado con `Supabase Auth` (JWT ES256).
* Se integró exitosamente el componente diferenciador de la plataforma, combinando la validación visual *zero-shot* con el modelo `CLIP` (para advertir fotografías sin fauna manteniendo la continuidad ante emergencias mediante el estado `POR_VERIFICAR`), el algoritmo híbrido de detección y consolidación de duplicados (`ST_DWithin`, distancia de Haversine y similitud del coseno en español) y el algoritmo de priorización multicriterio ponderado WSM (gravedad, envejecimiento dinámico anti-inanición y distancia al rescatista) parametrizable desde el panel administrativo.
* Las pruebas ejecutadas confirmaron el cumplimiento de los criterios de aceptación y calidad bajo lineamientos ISO/IEC 25010, alcanzando un 100 % de éxito en las **43 pruebas automatizadas de backend** (dominio, integración PostGIS real y API REST) y en las **52 pruebas automatizadas del cliente PWA** (reglas de arquitectura, casos de uso, controladores y widgets), además de evaluar cuantitativamente el clasificador visual con una exactitud de `[COMPLETAR]%` y latencia media de `[COMPLETAR] ms`.
* El despliegue de la aplicación web progresiva y sus servicios en la nube permitió verificar la operatividad real del sistema desde navegadores de escritorio y dispositivos móviles, cumpliendo con los cinco objetivos específicos planteados para agilizar y ordenar el rescate de fauna urbana vulnerable en el Distrito Metropolitano de Quito.

### 11.2 `5 RECOMENDACIONES` *(listas para pegar, con viñetas)*

* Recopilar progresivamente un conjunto de imágenes reales de rescates en el Distrito Metropolitano de Quito etiquetadas por rescatistas verificados para realizar un ajuste fino (*fine-tuning*) de un modelo de visión ligero o calibrar dinámicamente los umbrales de confianza (`ANIMAL_THRESHOLD` y `ANIMAL_MARGIN`) reduciendo falsos negativos en condiciones nocturnas.
* Incorporar un panel administrativo de parámetros configurables en tiempo real (radio de duplicidad, ventana temporal y pesos del modelo multicriterio) respaldado por una tabla de configuración persistente, evitando requerir reinicios de variables de entorno en el servidor.
* Evaluar la integración futura de notificaciones *push* mediante *Web Push API* o mensajería SMS/WhatsApp automatizada para alertar instantáneamente a brigadas cercanas sobre reportes clasificados como `Urgente` dentro de su zona de cobertura.
* Promover acuerdos operativos con la Unidad de Bienestar Animal (UBA) del Municipio de Quito y colectivos locales para estandarizar el uso del código de seguimiento único y construir estadísticas históricas georreferenciadas por parroquia.
* Mantener actualizada la batería de pruebas automatizadas y las validaciones de *Clean Architecture* (`architecture_test.dart`) previo a cada despliegue continuo para garantizar que nuevas funcionalidades no introduzcan acoplamientos indebidos ni brechas de seguridad.

### 11.3 `6 REFERENCIAS BIBLIOGRÁFICAS` *(formato IEEE, coherente con las citas `[1]`–`[16]`)*

> [!IMPORTANT]
> Verifica que cada cita `[1]` a `[16]` usada en tu Capítulo 1 corresponda exactamente al mismo tema que referenciaste originalmente (especialmente `[1]`, `[3]` Ordenanza 019-2020, `[4]` informe UBA/Secretaría de Salud, y `[5]`, `[15]`, `[16]`), completando las URLs y fechas exactas de acceso (*\[En línea\]*) que consultaste. Aquí tienes la plantilla IEEE normalizada y actualizada para las referencias técnicas reales:

```text
[1] Organización Mundial de Sanidad Animal (OMSA), «Control de las poblaciones de perros vagabundos», Código Sanitario para los Animales Terrestres, cap. 7.7, París, Francia, 2023. [En línea]. Disponible en: https://www.woah.org/ [Accedido: 2026].

[2] [COMPLETAR con la fuente original que citaste en el párrafo 2 sobre fragmentación de reportes ciudadanos o comunicación en emergencias].

[3] Concejo Metropolitano de Quito, «Ordenanza Metropolitana Nro. 019-2020 de Bienestar Animal del Distrito Metropolitano de Quito», Registro Oficial, Quito, Ecuador, 2020.

[4] Secretaría de Salud del Municipio del Distrito Metropolitano de Quito y Unidad de Bienestar Animal (UBA), «Informe técnico de población canina y felina en situación de calle en el DMQ», Quito, Ecuador, [COMPLETAR año y enlace oficial si aplica].

[5] [COMPLETAR referencia original de gestión dispersa en redes sociales / bienestar animal].

[6] Google LLC, «Progressive Web Apps (PWA) and Flutter Web Architecture», Flutter Documentation, 2025. [En línea]. Disponible en: https://docs.flutter.dev/platform-integration/web [Accedido: 2026].

[7] R. C. Martin, Clean Architecture: A Craftsman's Guide to Software Structure and Design, Boston, MA, USA: Prentice Hall, 2017.

[8] OpenStreetMap Contributors y Nominatim, «OpenStreetMap Cartography and Nominatim Geocoding Documentation», 2025. [En línea]. Disponible en: https://nominatim.org/release-docs/latest/ [Accedido: 2026].

[9] OpenJS Foundation, «Node.js Asynchronous Event-Driven Architecture and Express.js Framework», 2025. [En línea]. Disponible en: https://expressjs.com/ [Accedido: 2026].

[10] A. Radford et al., «Learning Transferable Visual Models From Natural Language Supervision», en Proc. 38th International Conference on Machine Learning (ICML), PMLR, vol. 139, pp. 8748–8763, 2021.

[11] C. D. Manning, P. Raghavan y H. Schütze, Introduction to Information Retrieval, Cambridge, UK: Cambridge University Press, 2008. (Base matemática para vectorización TF y similitud del coseno).

[12] PostGIS Project Steering Committee y Prisma Data Inc., «PostGIS Spatial and Geographic Objects for PostgreSQL y Prisma ORM Documentation», 2025. [En línea]. Disponible en: https://postgis.net/documentation/ [Accedido: 2026].

[13] M. Jones, J. Bradley y N. Sakimura, «JSON Web Token (JWT)», RFC 7519, Internet Engineering Task Force (IETF), may. 2015, junto con «Supabase Auth & Row Level Security Documentation», 2025. [En línea]. Disponible en: https://supabase.com/docs/guides/auth [Accedido: 2026].

[14] K. Schwaber y J. Sutherland, «The Scrum Guide: The Definitive Guide to Scrum», Scrum.org, nov. 2020.

[15] International Organization for Standardization, «Systems and software engineering — Systems and software Quality Requirements and Evaluation (SQuaRE) — System and software quality models», ISO/IEC 25010:2023, Ginebra, Suiza, 2023.

[16] [COMPLETAR referencias originales de plataformas comparadas: iPET, PetScout, Petner y LADRA con URLs y años reales de consulta].
```

### 11.4 Estructura final de Anexos (Acuerdos 6, 7, 9 y 10)

En el documento final, después de `6 REFERENCIAS BIBLIOGRÁFICAS`, dejar únicamente:
* **ANEXO I:** Certificado de similitud **Turnitin** emitido o validado según formato de secretaría de grados (porcentaje ≤ 12 % y con firma electrónica). *(Sin detallar subsecciones en el índice).*
* **ANEXO II:** **Manual Técnico y Anexos Complementarios** (con tablas y figuras numeradas en arábigo reiniciando desde `1`, sin número de capítulo: `Tabla 1`, `Figura 1`). Incluir aquí:
  - Script SQL o guía resumida de despliegue/variables de entorno y arquitectura.
  - Registros detallados de pruebas y capturas complementarias de la evaluación CLIP.
  - **Recordatorio Acuerdo 9:** Los artefactos que ya aparecen completos en el Capítulo 2 (tabla de requerimientos, *Product Backlog*, *Sprint Backlog*) **no deben repetirse** en el Anexo II (si decides dejar solo un ejemplo de Historia de Usuario en el Cap. 2, entonces sí coloca el catálogo completo `HU01–HU10` aquí).
