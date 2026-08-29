# Auditoría técnica y trazabilidad de requisitos

Fecha de corte: 2026-08-16  
Proyecto: `inventoryfront`  
Fuente normativa: `Requisitos_App_Gestion_Activos_GLPI_v1.md`

## Resultado ejecutivo

Se revisaron los 47 requisitos funcionales y los 22 no funcionales (69 en total), todos los archivos Markdown, el código Flutter/Dart, Drift/SQLite, configuraciones de plataforma, scripts SQL y PowerShell, migración, pruebas y CI.

| Resultado | RF | RNF | Total |
|---|---:|---:|---:|
| ✅ CUMPLE | 15 | 4 | 19 |
| ⚠️ CUMPLE PARCIALMENTE | 31 | 17 | 48 |
| ❌ NO CUMPLE | 0 | 1 | 1 |
| NO SE PUDO VALIDAR | 1 | 0 | 1 |
| **Total** | **47** | **22** | **69** |

“Implementado” significa que existe código. “Validado” significa que se obtuvo evidencia ejecutable o inequívoca. La presencia de una pantalla o de una llamada HTTP no se consideró prueba de funcionamiento.

## Fase 6 — clasificación de los 51 parciales de entrada

Categorías: **A** cerrable desde Flutter/Legacy; **B** implementado pero requiere validación externa/física; **C** requiere BFF/plugin; **D** requiere decisión funcional, legal o de infraestructura. La tabla conserva los 51 parciales existentes al iniciar la fase; “Estado actual” refleja el resultado posterior solo cuando ya existe evidencia.

| ID | Estado actual | Categoría | Qué falta | Acción necesaria |
|---|---|:---:|---|---|
| RF-03 | ⚠️ PARCIAL | D | LDAP/AD/SSO no probados y OAuth2 no diseñado | Elegir infraestructura de identidad y ejecutar UAT específica. |
| RF-04 | ⚠️ PARCIAL | D | Legacy no ofrece refresh de sesión humana sin retener credenciales | Definir reautenticación/SSO BFF; mantener cierre seguro actual. |
| RF-05 | ⚠️ PARCIAL | B | Falta evidencia con perfil no Super-Admin y entidad limitada | Ejecutar bloque UAT limitado preparado sin modificar `inventory_admin`. |
| RF-06 | ⚠️ PARCIAL | B | El defecto de timestamp quedó corregido; falta ejecutar la aserción live nueva | Correr live read con credenciales UAT. |
| RF-07 | ⚠️ PARCIAL | B | Detalle remoto/progresivo y campos completos implementados; falta ciclo live actualizado | Ejecutar búsquedas/detalle UAT preparado. |
| RF-08 | ⚠️ PARCIAL | B | Falta ejecutar búsqueda real por login, correo, entidad y ubicación | Correr UAT write preparada con User UAT. |
| RF-09 | ⚠️ PARCIAL | B | Selector GLPI directo elimina dependencia obligatoria Legacy; falta interacción E2E | Ejecutar creación desde selector directo y confirmar requester. |
| RF-12 | ⚠️ PARCIAL | B | Itemtypes opcionales/páginas posteriores sin datos representativos | Poblar y recorrer varios itemtypes UAT. |
| RF-13 | ⚠️ PARCIAL | B | Detalle completo probado como widget/modelo; falta remoto en varios itemtypes | Ejecutar UAT preparada y ampliar fixtures. |
| RF-14 | ⚠️ PARCIAL | B | FTS con guiones y campos corregido; faltan búsquedas live completas | Ejecutar nombre/serie/inventario/ubicación/categoría UAT. |
| RF-15 | ✅ CUMPLE | A | — | Cerrado con filtro tipo+estado+ubicación antes de `LIMIT` y prueba SQLite. |
| RF-16 | ⚠️ PARCIAL | B | UI genérica para seis itemtypes implementada; falta UAT de UI/perfil limitado | Actualizar Computer/Monitor y denegación con cuenta limitada. |
| RF-18 | ⚠️ PARCIAL | C | Atomicidad ACID y carrera owner | Implementar posteriormente commit transaccional del diseño BFF/plugin. |
| RF-19 | ⚠️ PARCIAL | C | UNIQUE autoritativo de folio multi-dispositivo | Restricción server-side de `BFF_DESIGN.md`. |
| RF-20 | ⚠️ PARCIAL | D | Falta logo/plantilla institucional aprobada | Recibir activo y aprobación funcional; no inventar identidad visual. |
| RF-21 | ✅ CUMPLE | A | — | Cerrado con tres PNG reales, cuatro proporciones y casos 1/2/7/100 activos. |
| RF-22 | ⚠️ PARCIAL | B | Consulta automática de técnico/datos implementada; falta live actualizado | Ejecutar creación UAT y verificar PDF/actor. |
| RF-24 | ⚠️ PARCIAL | C | Outbox, retry y evento auditable; además SMTP real | Implementar endpoint/outbox después de aprobar diseño. |
| RF-26 | ⚠️ PARCIAL | B | Descarga/hash reales aprobados; reenvío SMTP real pendiente | Validar entrega y adjunto con infraestructura SMTP. |
| RF-28b | ⚠️ PARCIAL | C | Evento único para firma/offline/correo/reenvío | Plugin/BFF con auditoría append-only y Log GLPI. |
| RF-29 | ⚠️ PARCIAL | B | UX offline en dispositivo físico | UAT Android/iOS sin red y reinicio. |
| RF-30 | ⚠️ PARCIAL | B | Cambio físico de red/servidor | UAT de conectividad en dispositivo. |
| RF-31 | ✅ CUMPLE | A | — | Cerrado: todos los estados/checkpoints tienen etiqueta/retry seguro probado. |
| RF-32 | ⚠️ PARCIAL | B | Captura manual en dispositivo real | UAT offline física y reconciliación posterior. |
| RF-33 | ⚠️ PARCIAL | C | Compare-and-set/atomicidad autoritativa | Commit BFF/plugin; mantener reconciliación cliente. |
| RF-33b | ⚠️ PARCIAL | C | Evento nativo con hora real de campo | Evento plugin inmutable con `capturedAt`/`syncedAt`. |
| RF-34 | ⚠️ PARCIAL | B | UAT ampliada está preparada pero no ejecutada | Crear/leer Location, State, Manufacturer, modelos y Entity reales. |
| RF-35 | ⚠️ PARCIAL | B | Ciclo unitario aprobado; falta ciclo GLPI real actualizado | Ejecutar GLPI→Drift→fetcher offline preparado. |
| RF-36 | ⚠️ PARCIAL | B | TTL/force refresh unitarios aprobados; falta refresh live | Ejecutar UAT de catálogos y conservar reporte. |
| RF-38 | ⚠️ PARCIAL | B | Cámara física | Escanear QR desconocido en Android/iOS. |
| RF-39 | ⚠️ PARCIAL | B | Escaneo continuo físico | UAT consecutiva y duplicados en dispositivo. |
| RF-40 | ⚠️ PARCIAL | B | Impresión/compartir y lectura física | UAT plataforma/impresora/cámara. |
| RF-41 | ⚠️ PARCIAL | A | Activos combinados ya son correctos; usuarios combinados y UI live siguen pendientes | Completar criterios server-side agrupados/versionados o mantener parcial. |
| RF-42 | ⚠️ PARCIAL | B | Cámara/GLPI físico | UAT de búsqueda QR real. |
| RNF-01 | ⚠️ PARCIAL | D | TLS productivo, certificados y política de transporte | Definir dominio/certificados y bloquear HTTP no loopback en despliegue. |
| RNF-02 | ⚠️ PARCIAL | B | Keystore/Keychain físico | Prueba instrumental Android/iOS. |
| RNF-03 | ⚠️ PARCIAL | D | Hash técnico no equivale a firma avanzada/sello | Decisión legal y proveedor de firma si aplica. |
| RNF-04 | ⚠️ PARCIAL | B | Perfil limitado/entidad | Ejecutar UAT preparada. |
| RNF-05 | ⚠️ PARCIAL | B | Operación degradada física con catálogos representativos | UAT dispositivo + ciclo de catálogos real. |
| RNF-06 | ⚠️ PARCIAL | B | Red/render representativos | Medir dispositivo/red objetivo. |
| RNF-08 | ⚠️ PARCIAL | B | Prueba de usabilidad de campo | Sesión con usuarios representativos. |
| RNF-09 | ⚠️ PARCIAL | D | Android/iOS y matriz GLPI soportada | Decidir plataformas/versiones y disponer dispositivos/macOS. |
| RNF-10 | ⚠️ PARCIAL | B | Volumen organizacional | Prueba paginada con dataset representativo. |
| RNF-12 | ⚠️ PARCIAL | A | Falta versión/exportador formal del payload | Añadir contrato de exportación en fase cliente posterior. |
| RNF-13 | ⚠️ PARCIAL | C | Garantía global multi-cliente | UNIQUE/idempotencia server-side. |
| RNF-14 | ⚠️ PARCIAL | C | Auditoría de eventos de negocio no técnicos | Plugin/BFF. |
| RNF-14b | ⚠️ PARCIAL | C | Evento completo único e inmutable | Plugin/BFF. |
| RNF-16 | ⚠️ PARCIAL | C | SMTP real y outbox observable | BFF outbox + decisión de proveedor. |
| RNF-17 | ⚠️ PARCIAL | A | No existe infraestructura i18n | Adoptar ARB/localizations sin reescribir pantallas. |
| RNF-18 | ⚠️ PARCIAL | B | Energía/datos no perfilados | Medición Android/iOS objetivo. |
| RNF-19 | ⚠️ PARCIAL | C | Cancelación HTTP y garantía autoritativa | BFF idempotente; cancelación cliente puede abordarse aparte. |

## Entorno y pruebas

- Flutter 3.44.2; Dart 3.12.2.
- `flutter test --coverage`: 55 pruebas regulares aprobadas y 2 sondas live omitidas por defecto; cobertura de líneas 19.00% (2044/10757). Las sondas live read-only/write habían aprobado en Fase 5; la versión ampliada Fase 6 compiló, pero no se ejecutó sin secretos locales.
- `dart analyze`: 0 errores, 0 warnings y 15 avisos informativos.
- `flutter build web --release`: aprobado en 120.9 s en Fase 6; dry-run Wasm aprobado.
- `flutter build apk --debug`: no validado. Se corrigió el wrapper que apuntaba a un ZIP local inexistente; la descarga oficial quedó bloqueada por `PKIX path building failed` en el almacén de certificados Java del entorno.
- GLPI local 11.0.8 en `localhost:8081`: Legacy API autenticada y operativa en `/api.php/v1` y `/apirest.php`. Se validaron App-Token, Basic Auth, Session-Token, sesión completa, perfil, entidad, consultas read-only y `killSession` sin imprimir secretos.
- Cuenta temporal `inventory_admin`: perfil activo Super-Admin (ID 4), entidad raíz (ID 0). Sirve para integración técnica, pero no valida restricciones, mínimo privilegio, RF-05 ni RNF-04.
- SMTP real y cámara física: no ejecutados por falta de dispositivo/credenciales. iOS no puede compilarse en esta estación Windows; requiere macOS/Xcode.
- PDF unitario: 1 activo 271 ms; 100 activos 223 ms. PDF live firmado de dos activos: 208 ms y 17 790 bytes; descarga GLPI 289 ms y SHA-256 idéntico. Todos usan Roboto local y caracteres `á é í ó ú ñ Ñ ¿ ¡` sin fuentes de red.

### Validación live read-only contra GLPI 11.0.8

- Endpoint preferido: `http://localhost:8081/api.php/v1`; `/apirest.php` expone el mismo contrato Legacy y también aprobó autenticación/cierre.
- Directo: `initSession`, `getFullSession`, `getActiveProfile`, `getActiveEntities`, `getMyProfiles` y `killSession` aprobados en ambos aliases.
- Flutter actual: autenticación real, perfil/entidad, 10 usuarios, 50 activos en cinco tipos, detalle, búsquedas y catálogos aprobados; sesión destruida al finalizar.
- La primera sonda Flutter devolvía 400 porque `flutter_test` reemplaza el cliente HTTP. Se corrigió únicamente el harness creando el cliente real antes de inicializar `TestWidgetsFlutterBinding`; no era un fallo productivo.
- Esa sonda fue estrictamente read-only. La UAT de escritura posterior creó Location/State UAT y no ejecutó DELETE.

### Validación live de escritura contra GLPI 11.0.8

- Corrida final: prefijo `UAT_20260814225630651`; User 19, Computer 300/301, Monitor 134, Location 5 y State 5.
- CRUD User y activos aprobado. `glpi_logs` registró actor `inventory_admin (14)`, fecha/hora y cambios de nombre/comentario, ubicación, estado y asignación.
- Resguardo principal: Ticket 163, Document 6, dos `Item_Ticket`, un requester `Ticket_User` y cuatro `Document_Item` únicos: Ticket, User y ambos Computer.
- PDF firmado: bytes descargados idénticos al original; SHA-256 local/remoto `765949aedf6ba68ca54c51dfd026f5edf6b8f4701af182ab90f31c2be7587798`.
- Historial real: User 19 y Computer 300/301 recuperaron Ticket 163 mediante `Ticket_User`/`Item_Ticket` y permitieron descargar Document 6.
- Anulación: motivo obligatorio, Ticket/Document/asociaciones preservados, estado cerrado, actor/UTC en contenido y Log nativo; no se liberaron owners ni se usó DELETE.
- Offline/fallos controlados: Ticket 164 y Document 7. Respuesta perdida tras Ticket, fallo previo a Document y respuesta perdida tras primer `Document_Item` reanudaron desde checkpoints. MariaDB confirmó exactamente un Ticket y un Document para el UUID, tres links Document únicos y un requester.
- La UAT descubrió y corrigió dos incompatibilidades GLPI 11: `expand_dropdowns=true` sustituye IDs por etiquetas, y `User/:id/Document_Item` no es fuente fiable. Las verificaciones de integridad usan IDs crudos y `Document/:id/Document_Item` como colección canónica.

## Matriz funcional

| ID | Estado | Evidencia | Prueba | Observaciones |
|---|---|---|---|---|
| RF-01 | ✅ CUMPLE | `glpi_api_service.dart`: API Legacy, App-Token y Session-Token | Directo y Flutter live contra `/api.php/v1`; `/apirest.php` también aprobado | GLPI 11.0.8 publica `/api.php/v1` como URL oficial y conserva `/apirest.php` como alias compatible. |
| RF-02 | ✅ CUMPLE | `connectWithCredentials()` usa Basic + `initSession` | Login Flutter real, Session-Token obtenido y `killSession` aprobado | Contrato y parseo validados con `inventory_admin`; no se persistió contraseña ni Session-Token. |
| RF-03 | ⚠️ CUMPLE PARCIALMENTE | Credenciales y `user_token` | Inspección | LDAP puede funcionar si GLPI lo resuelve; no hay OAuth2/SSO ni prueba LDAP/AD. |
| RF-04 | ⚠️ CUMPLE PARCIALMENTE | `killSession`; renovación solo para sesión de servicio | Tests estáticos/análisis | Una sesión humana expirada exige nuevo login para conservar identidad; no hay refresh equivalente con credenciales. |
| RF-05 | ⚠️ CUMPLE PARCIALMENTE | Perfil, entidad activa y derechos de GLPI | Live: Super-Admin/raíz y derechos recibidos desde GLPI | Confirma propagación de un perfil, pero Super-Admin no demuestra restricciones ni mínimo privilegio; requiere usuario limitado. |
| RF-06 | ⚠️ CUMPLE PARCIALMENTE | `LastLoginService`, Configuración y `killSession` | Se corrigió el registro: credenciales exitosas escriben timestamp y `getMultipleItems` ya no lo altera; test local aprobado | La aserción exacta se agregó a live read, pero no se ejecutó en Fase 6 por ausencia de secretos UAT en el entorno. Categoría B. |
| RF-07 | ⚠️ CUMPLE PARCIALMENTE | Listado `/search/User` y detalle remoto progresivo con fallback cacheado | Widget prueba nombre/login/correo/entidad/ubicación/perfil/estado | Falta ejecutar la UAT ampliada contra GLPI real. Categoría B. |
| RF-08 | ⚠️ CUMPLE PARCIALMENTE | `/search/User` paginado OR por nombre/login/correo/entidad/ubicación | UAT write ampliada preparada | Sigue sin evidencia live de Fase 6 para todos los campos; no se descargan todos los usuarios. Categoría B. |
| RF-09 | ⚠️ CUMPLE PARCIALMENTE | Nuevo selector server-side directo de responsable GLPI, además del match Legacy | UAT previa confirmó requester único en Ticket 163 | El camino UI directo requiere ejecución E2E; ya no es obligatorio disponer del servicio Legacy para seleccionar un User GLPI. |
| RF-10 | ✅ CUMPLE | Alta/consulta/edición de `User` mediante API estándar | UAT User 19: POST, GET, PUT y GET aprobados | Persistencia y campos editados confirmados en GLPI 11.0.8; no se probó baja porque no era necesaria para el flujo. |
| RF-11 | ✅ CUMPLE | Detalle de usuario → Resguardos; `Ticket_User`, requesterId y caché relacional paginada | UAT User 19 recuperó Ticket 163 y Document 6; tests vacío/múltiples/cancelado/paginación | Relación por ID validada, sin coincidencia textual ni descarga global. |
| RF-11b | ✅ CUMPLE | Mutaciones estándar `User` conservan actor de sesión | `glpi_logs` 2540/2544/2545: alta y edición por `inventory_admin (14)` con fecha/hora | Historial nativo real validado para alta y edición. |
| RF-12 | ⚠️ CUMPLE PARCIALMENTE | Repositorio de inventario para 16 tipos | Flutter live listó 10 Computer, Monitor, Printer, Phone y Peripheral | Cinco tipos reales validados; faltan los demás tipos soportados y páginas posteriores. |
| RF-13 | ⚠️ CUMPLE PARCIALMENTE | Detalle refresca remoto sin bloquear y muestra nombre/serie/inventario/tipo/modelo/marca/estado/ubicación/owner/entidad | Widget completo aprobado; live previo aprobó Computer básico | Falta ejecutar detalle ampliado live y varios itemtypes. Categoría B. |
| RF-14 | ⚠️ CUMPLE PARCIALMENTE | FTS5 incluye estado, ubicación, entidad, fabricante y modelos; tokens con guion quedan citados | Test real SQLite aprobó `SER-DOS`, `INV-TRES`, marca/modelo y filtros | Falta ejecutar las búsquedas GLPI ampliadas ya preparadas. Categoría B. |
| RF-15 | ✅ CUMPLE | Tipo+estado+ubicación se filtran en SQLite antes de ordenar/paginar; UI dedicada y global los envían al repositorio | Test combinado con `limit: 1` devuelve únicamente el activo correcto | No filtra una muestra recortada en Dart; preserva paginación correcta. |
| RF-16 | ⚠️ CUMPLE PARCIALMENTE | Edición completa Computer y edición estado/ubicación para Computer, Monitor, Printer, NetworkEquipment, Peripheral y Phone | UAT previa aprobó PUT Computer/Monitor; UI nueva compila/análisis | Falta ejecutar UI/perfil limitado de Fase 6; no se envían campos comunes a itemtypes inciertos. |
| RF-17 | ✅ CUMPLE | Detalle de activo → Historial por `Item_Ticket`, batch `getMultipleItems` y navegación a PDF | UAT Computer 300/301 recuperaron Ticket 163 y Document 6 | Relación funcional por itemtype/ID confirmada en GLPI real. |
| RF-17b | ✅ CUMPLE | PUT estándar con IDs crudos conserva actor de sesión | `glpi_logs` 2549–2555 y 2564: ubicación, estado y asignación por `inventory_admin (14)` | Actor, fecha/hora, valor anterior/nuevo y activo quedaron en Log nativo. |
| RF-18 | ⚠️ CUMPLE PARCIALMENTE | Job durable usuario-activos-datos-firmas con compensación | UAT Ticket 163 con dos activos + 9 unit tests | Flujo multiactivo real aprobado, pero atomicidad ACID y compare-and-set requieren BFF/plugin. |
| RF-19 | ⚠️ CUMPLE PARCIALMENTE | Folio con fecha, microsegundos, secuencia y entropía | Test de 10 000 folios sin duplicados | No existe restricción única autoritativa de folio en servidor para varios dispositivos. |
| RF-20 | ⚠️ CUMPLE PARCIALMENTE | Roboto local/Unicode/offline; firma ampliada; `NOTA` es el último contenido textual | Pruebas 1/2/7/100 activos sin overflow estructural | Falta logo/plantilla institucional aprobada. Categoría D; no se inventó un logo. |
| RF-21 | ✅ CUMPLE | Tres áreas diferenciadas de 118 pt, padding, separación, línea, título, nombre y fecha | PNG 80×40, 900×450, 700×180 y 220×760; tres imágenes embebidas; 1/2/7/100 activos | Mantiene proporción mediante `BoxFit.contain`, Unicode, generación offline y hash del flujo. |
| RF-22 | ⚠️ CUMPLE PARCIALMENTE | Consulta automática del User del actor y agrega login/perfil/entidad al PDF, con fallback a sesión | Test PDF estructural y compilación | Falta UAT live actualizada y autorización formal del aprobador. Categoría B. |
| RF-23 | ✅ CUMPLE | `signature` + diálogo táctil, rechazo de firma vacía | Inspección verificable | Captura trazo PNG para responsable, elaborador y aprobador. |
| RF-24 | ⚠️ CUMPLE PARCIALMENTE | SMTP con PDF, destinatario del usuario y timeout | Tests de destinatarios; no se envió correo real | No hay outbox, reintento ni registro GLPI; CC TI no tiene configuración persistente específica. |
| RF-25 | ✅ CUMPLE | Un `Document` con links idempotentes a Ticket, User y activos | UAT Document 6: cuatro filas únicas; Document 7: tres filas únicas después de retry | GLPI 11 validado usando `Document/:id/Document_Item` como fuente canónica. |
| RF-26 | ⚠️ CUMPLE PARCIALMENTE | Descarga autenticada del Document original y SHA-256 | Document 6 descargado: igualdad byte/hash real; alteración bloqueada en unit test | Recuperación GLPI validada; el reenvío SMTP real sigue pendiente. |
| RF-27 | ✅ CUMPLE | ACTIVO → CANCELADO, motivo/actor/UTC/folio | UAT Ticket 163 conservado, Document 6/links intactos y logs 2575–2578 | Motivo obligatorio, sin DELETE y sin liberar owners automáticamente. |
| RF-28 | ✅ CUMPLE | Selección persistente multi-búsqueda y PDF multiactivo | PDF con 100 activos; inspección | Se corrigió la pérdida de seleccionados al cambiar la búsqueda. |
| RF-28b | ⚠️ CUMPLE PARCIALMENTE | GLPI registra Ticket, links, Document y anulación; UUID/hash/fecha quedan en contenido/comentario | UAT `glpi_logs` 2556–2591 | Anulación y mutaciones sí tienen Log nativo; firma, offline, reenvío y correo no son eventos de negocio diferenciados. `REQUIERE BFF/PLUGIN`. |
| RF-29 | ⚠️ CUMPLE PARCIALMENTE | Job conserva usuario, activos, fecha, firmas, PDF y hashes | UAT offline persistió/reabrió artefactos y sincronizó Ticket 164/Document 7; unit test Drift | Durabilidad y sincronización real aprobadas; captura manual UX en dispositivo sigue pendiente. |
| RF-30 | ⚠️ CUMPLE PARCIALMENTE | `connectivity_plus` detecta offline→online; health check `getActiveProfile`; runner único respeta locks/backoff | Tests recuperación, GLPI caído y evento duplicado | No hay polling; falta validación física con cambios reales de red/GLPI UAT. |
| RF-31 | ✅ CUMPLE | Configuración traduce todos los checkpoints a Pendiente/Sincronizando/Sincronizado/Error temporal/Requiere atención/Cancelado, fecha, retry y error saneado | Test exhaustivo de los 14 stages + ocultamiento de secretos | Indicador y acciones ya estaban conectados a la UI; la prueba exhaustiva cierra el hueco lógico. |
| RF-32 | ⚠️ CUMPLE PARCIALMENTE | Captura manual de usuario/activo con `pendingValidation`, persistida dentro del job durable | Test JSON/reinicio de usuario, activo y campos | No crea ítems GLPI; falta validar UX offline en dispositivo. |
| RF-33 | ⚠️ CUMPLE PARCIALMENTE | Pantalla de reconciliación exacta/posible/ambigua/conflicto; no preselecciona correo/serie ni múltiples; conserva captura/fecha | Tests exacto, posible, múltiple y conflicto cruzado | La selección manual es segura; compare-and-set y atomicidad siguen requiriendo BFF/plugin. |
| RF-33b | ⚠️ CUMPLE PARCIALMENTE | `fieldTimestamp` se conserva y escribe con UUID/hash | Inspección y serialización | Falta evento nativo inmutable con fecha real; requiere BFF/plugin. |
| RF-34 | ⚠️ CUMPLE PARCIALMENTE | Location, Entity, State, Manufacturer y seis familias de modelos | Test unitario cubre los tipos; live write ahora crea fixtures suficientes | La UAT ampliada no pudo ejecutarse sin credenciales locales. Categoría B. |
| RF-35 | ⚠️ CUMPLE PARCIALMENTE | Drift `lookup_cache_rows`; repositorio inyectable para probar ausencia total de HTTP | Ciclo remoto simulado→Drift→offline aprobado para cinco catálogos | Falta ejecutar el mismo ciclo contra GLPI real preparado. Categoría B. |
| RF-36 | ⚠️ CUMPLE PARCIALMENTE | TTL 24 h, SWR, deduplicación y force refresh | Test controlado aprobó stale inmediato, refresh v2 y force v3 | Falta UAT live de sincronización completa. Categoría B. |
| RF-37 | NO SE PUDO VALIDAR | `mobile_scanner`; búsqueda exacta en DB local | Inspección; sin dispositivo | El controlador se detiene y libera; falta prueba de permisos/cámara física. |
| RF-38 | ⚠️ CUMPLE PARCIALMENTE | QR desconocido ofrece “Registrar manualmente” y reutiliza `ManualAssetCapture` prellenando código | Tests del modelo y flujo inspeccionado | Falta validación con cámara física. |
| RF-39 | ⚠️ CUMPLE PARCIALMENTE | Diálogo de escaneo múltiple mantiene cámara, contador, set y cooldown 1200 ms; resolución en lotes de 4 | Test consecutivo/repetido | Lógica validada; cámara continua pendiente de dispositivo físico. |
| RF-40 | ⚠️ CUMPLE PARCIALMENTE | `glpi://asset/<itemtype>/<id>`, QR visual y etiqueta PDF Unicode para compartir/imprimir | Test encode→decode→mismo activo; build web | Exportación implementada; impresión/cámara pendientes de plataforma física. |
| RF-41 | ⚠️ CUMPLE PARCIALMENTE | Pantalla global ignora respuestas obsoletas y empuja tipo/estado/ubicación al query antes de `LIMIT`; usuarios siguen server-side paginados | Test combinado de activos aprobado | Los filtros separados de usuario aún se aplican tras la página remota; requiere criterios agrupados/versionados o mantener parcial. Categoría A restante. |
| RF-42 | ⚠️ CUMPLE PARCIALMENTE | Botón QR en búsqueda global abre activo por itemtype/ID y deriva desconocidos a RF-38 | Test codec y análisis de navegación | Pendiente cámara física y GLPI real. |
| RF-43 | ✅ CUMPLE | Últimas 20 búsquedas locales con texto/filtros/timestamp, reutilizar, eliminar y borrar todas | Test límite, orden, eliminación y clear | No se sincroniza y no guarda resultados ni secretos. |

## Matriz no funcional

| ID | Estado | Evidencia | Prueba | Observaciones |
|---|---|---|---|---|
| RNF-01 | ⚠️ CUMPLE PARCIALMENTE | Configuración nueva usa HTTPS por defecto salvo loopback | Tests de normalización | Configuraciones existentes y Legacy pueden seguir en HTTP; falta política de transporte de plataforma. |
| RNF-02 | ⚠️ CUMPLE PARCIALMENTE | `flutter_secure_storage` + migración/borrado legacy | Tests de migración | Código usa Keystore/Keychain y no persiste Session-Token; falta prueba instrumental física. |
| RNF-03 | ⚠️ CUMPLE PARCIALMENTE | SHA-256 de PDF/firmas al crear, subir y reenviar | UAT Document 6: hash local/remoto idéntico; tests de manipulación | Integridad técnica real validada; no es firma electrónica avanzada/certificada ni sello de tiempo. |
| RNF-04 | ⚠️ CUMPLE PARCIALMENTE | GLPI entrega perfil/entidad/derechos; UI deriva capacidades | Live con Super-Admin | Integración de derechos confirmada, pero no demuestra denegaciones ni aislamiento; requiere perfiles limitados y entidades separadas. |
| RNF-05 | ⚠️ CUMPLE PARCIALMENTE | Drift + artefactos persistentes/full payload | Test de cierre/reinicio | Conserva resguardo completo; aún depende de datos cacheados para seleccionar usuario/activo. |
| RNF-06 | ⚠️ CUMPLE PARCIALMENTE | Paginación, FTS y búsqueda remota | Flutter live: listados/búsquedas entre 342 y 820 ms en loopback | Cumple <2–3 s en la muestra local; falta red representativa, páginas grandes y medición de render UI. |
| RNF-07 | ✅ CUMPLE | Generador PDF | 271 ms (1 activo), 223 ms (100), 208 ms live firmado con 2 activos | Cumple holgadamente <5 s en este equipo; descarga GLPI se midió aparte en 289 ms. |
| RNF-08 | ⚠️ CUMPLE PARCIALMENTE | UI orientada a resguardo/QR/firma | Inspección | Dependencia Legacy y tres firmas secuenciales aumentan fricción; no hubo prueba de usabilidad. |
| RNF-09 | ⚠️ CUMPLE PARCIALMENTE | Proyecto Flutter web/Android/iOS | Web aprobado; Android/iOS no | No documenta matriz real de versiones GLPI; el cliente legacy no es API v2. |
| RNF-10 | ⚠️ CUMPLE PARCIALMENTE | Inventario/búsqueda paginados y FTS; tickets paginados | Live confirmó rangos 0–9/0–19 y respuestas acotadas | Falta prueba de volumen; usuarios dedicados/historial conservan límites y resguardos mantienen N+1 limitado. |
| RNF-11 | ✅ CUMPLE | Capas UI, repositorios, API y Drift separadas | Inspección de estructura | Persiste código legado duplicado, pero la arquitectura activa está modularizada. |
| RNF-12 | ⚠️ CUMPLE PARCIALMENTE | Payload JSON con itemtype/ID GLPI | Inspección | No hay exportación formal, versión de payload ni reconciliación completa. |
| RNF-13 | ⚠️ CUMPLE PARCIALMENTE | Job antes de mutación, checkpoints, PDF/firmas/hash | UAT offline: tres fallos, reinicios y doble tap terminaron en Ticket 164/Document 7 únicos | Resiste cierres/retries en un cliente; garantía multi-cliente requiere UNIQUE server-side. |
| RNF-14 | ⚠️ CUMPLE PARCIALMENTE | Mutaciones estándar y Log nativo real | UAT `glpi_logs`: CRUD, Ticket, relaciones, Document y anulación con actor/fecha | Auditoría técnica nativa validada, pero faltan eventos explícitos de firma/reenvío/correo/offline. |
| RNF-14b | ⚠️ CUMPLE PARCIALMENTE | Actor/fecha/ítem/cambio nativos más UUID/hash/fecha de captura en metadatos | UAT logs 2540–2591 | No existe evento de negocio inmutable separado para firma, reenvío, correo u offline. `REQUIERE BFF/PLUGIN`. |
| RNF-14c | ✅ CUMPLE | Historial de la app es de solo lectura y GLPI creó los eventos nativos | API `User/Computer/Ticket/Document/:id/Log` y MariaDB read-only | La app no expone edición/borrado de Log; eventos UAT permanecieron consultables. |
| RNF-15 | ❌ NO CUMPLE | Firma electrónica simple sin evidencia de integridad | Inspección | No hay análisis normativo ni firma avanzada/certificada. |
| RNF-16 | ⚠️ CUMPLE PARCIALMENTE | SMTP externo y password en secure storage | Tests locales de migración/configuración | No se validó servidor real ni entrega/adjunto. |
| RNF-17 | ⚠️ CUMPLE PARCIALMENTE | UI mayormente en español | Inspección | Textos hardcodeados y sin infraestructura i18n. |
| RNF-18 | ⚠️ CUMPLE PARCIALMENTE | Cámara se detiene/dispone; polling pasó 12 a 60 s | Inspección | Falta perfilado energético en dispositivo; sincronización puede consumir datos elevados. |
| RNF-19 | ⚠️ CUMPLE PARCIALMENTE | Timeout, clasificación 401/403/408/429/5xx y backoff 2 s–5 min | UAT con tres fallos recuperables + tests de política/backoff | Retry/checkpoints reales aprobados; falta cancelación HTTP y garantía idempotente autoritativa del BFF. |
| RNF-20 | ✅ CUMPLE | Este informe documenta endpoints, autenticación y mapeos | Revisión documental | Debe mantenerse junto con cambios de versión GLPI. |

## Auditoría GLPI y comportamiento de historial

La app usa operaciones estándar para `User`, activos, `Ticket`, `Item_Ticket`, `Document` y `Document_Item`. Eso permite que GLPI aplique su ciclo normal de ítems; no prueba que cada acción de negocio requerida produzca el Log correcto. La documentación oficial describe que la pestaña histórica muestra actor, fecha/hora, campo y cambio: [Historial GLPI](https://help.glpi-project.org/documentation/modules/tabs/historical). La API legacy documenta App-Token, `initSession`, Session-Token, rangos e hijos: [API REST legacy](https://help.glpi-project.org/documentation/modules/configuration/general/api/api). La API v2 usa OAuth2 y un contrato diferente: [REST API v2](https://help.glpi-project.org/documentation/modules/configuration/general/api/restful-api-v2).

| Acción | Operación actual | Historial nativo esperado/validado |
|---|---|---|
| Alta/edición de User | POST/PUT `User` | UAT validada: actor, fecha/hora y campos cambiados en `glpi_logs`. No se ejecutó baja. |
| Cambio de activo | PUT al itemtype | UAT validada para ubicación, estado y asignación en Computer; alta también en Monitor. |
| Crear resguardo | Job durable → POST `Ticket`, links, PUT, Document | GLPI registra cada efecto técnico con actor/fecha; sigue fragmentado sin evento de negocio único. |
| Firmar | PNG/PDF persistentes con SHA-256 | Hash/bytes reales validados; no existe Log nativo explícito de “firma realizada”. |
| Subir PDF | POST `Document` + `Document_Item` a Ticket/User/activos | UAT validada: cuatro asociaciones únicas y logs en ambos lados. |
| Enviar/re_enviar correo | SMTP con bytes del Document original | No genera Log nativo ni exactly-once; requiere outbox BFF. |
| Anular | PUT Ticket a Cancelado con motivo/actor/hora | UAT validada: logs de título/contenido/estado, Ticket/Document preservados y owners sin cambios. |
| Sincronizar offline | Máquina reanudable con UUID, IDs y fecha real | UAT validó un Ticket/Document exactos tras tres fallos; offline no queda como evento nativo diferenciado y UNIQUE global requiere BFF/plugin. |

## Limitaciones que impiden aprobar requisitos

La instancia GLPI aislada, credenciales, acceso a Log y escritura Legacy ya se validaron. Siguen pendientes perfiles limitados y entidades padre/hija, `user_token`, SMTP de pruebas, Android/iOS físicos con cámara, macOS/Xcode y un almacén Java con la CA corporativa. Los datos UAT se conservaron para inspección; todos llevan prefijo `UAT_`/`UAT-`.

La atomicidad real y el envío exactamente una vez están marcados `REQUIERE BFF/PLUGIN`. El contrato recomendado, incluida `Idempotency-Key`, transacción, compare-and-set de owners y outbox, se documenta en `ISSUES_FOUND.md`.

## Evidencia Fase 5 — 2026-08-16

- Instrumentación segura: métricas de operación/duración/resultado/endpoint sin query/correlation UUID; tests impiden que token, password o excepción sensible entren al registro.
- Sincronización: fast path sin búsquedas de recuperación; recovery conserva UUID/hash/checkpoints. Concurrencia máxima 3 solo para assets/targets distintos y checkpoints serializados.
- Tres UAT write completas: 5 067 / 5 601 / 8 498 ms. En todas, el flujo principal y el de fallos controlados terminaron con exactamente un Ticket y un Document, asociaciones únicas, PDF con hash idéntico, historial y anulación preservada.
- Casos específicos revalidados: respuesta perdida tras Ticket, fallo antes de Document, respuesta perdida tras primer Document_Item, retry, reinicio y doble tap.
- Usuarios: pantalla dedicada validada contra `/search/User`: 20 registros en primera página (1 056–2 093 ms en dos observaciones), búsqueda OR server-side final (1 959 ms), debounce, carga incremental y descarte de resultados obsoletos.
- Live read Flutter mostró varianza de servidor: detalle activo 675–1 495 ms y búsqueda activo 641–1 833 ms; historiales write en tres muestras se mantuvieron entre 785–1 417 ms según sujeto.
- SQLite: EXPLAIN automatizado confirmó índices de cola e historial por requester. El filtro por activo sobre JSON queda pendiente de normalización solo si volumen/medición lo exige.
- UX: el resguardo se persiste con PDF/firmas/hash antes de iniciar mutaciones; el formulario devuelve control tras guardado local y la sincronización/email continúan unidos al job durable. El splash perdió los 900 ms artificiales.
- PDF: 245 / 253 / 301 ms en UAT; no se movió a isolate por falta de evidencia de bloqueo de frames.
- Regresión: analyze sin errores/warnings (15 infos preexistentes), suite regular aprobada, live read aprobada, live write aprobada tres veces y web release aprobada.

Impacto en requisitos: RNF-06 y RNF-10 reciben evidencia adicional favorable para usuarios/búsquedas/historial, pero permanecen parciales hasta probar red y volumen representativos. RNF-13 y RNF-19 conservan el mismo alcance: garantía fuerte en un cliente, garantía global multi-cliente todavía requiere BFF/plugin. RNF-18 mejora al reducir round-trips y eliminar espera artificial, sin afirmar consumo de batería medido en dispositivo.

## Evidencia Fase 6 — 2026-08-16

- Cierres con evidencia: RF-15 (filtros combinados correctos antes de paginar), RF-21 (tres firmas reales/proporcionales) y RF-31 (todos los estados/checkpoints visibles y seguros).
- PDF final: firmas PNG 80×40, 900×450, 700×180 y 220×760; 1/2/7/100 activos produjeron 1/1/2/6 páginas, seis objetos imagen y 359/104/102/173 ms en corrida focalizada. Suite completa: PDF sin firma 1/100 en 284/183 ms y firmado 1/2/7/100 en 495/68/85/167 ms. Todos <5 s.
- Usuarios/activos: widgets completos aprobados; detalle cacheado inmediato + refresh remoto; selector directo de responsable GLPI; filtros activos correctos; FTS con guiones corregido.
- Catálogos: remoto simulado→Drift→offline→TTL/SWR→force refresh aprobado. La UAT real ampliada crea catálogos y repite el ciclo, pero quedó omitida sin credenciales.
- Perfil limitado: la UAT crea User separado + Self-Service, autentica, prueba lectura permitida y administración denegada; no toca `inventory_admin`. No se ejecutó y RF-05/RNF-04 permanecen parciales.
- Regresión: 55 pruebas aprobadas, 2 live omitidas; cobertura 19.00% (2044/10757); analyze 0 errores/0 warnings/15 infos preexistentes; web release 120.9 s y Wasm dry-run aprobado.
- Sync/recovery: los 11 tests del motor aprobaron respuesta perdida tras Ticket, links/asignación/Document, reinicio, retry, job repetido, doble tap, fast path, concurrencia, backoff y compensación. No cambió el motor ni se añadieron round-trips.
- Live Fase 6: **no ejecutado**. Faltaban `tool/.glpi-e2e.local.json` y variables `GLPI_E2E_*`; las sondas compilaron y quedaron omitidas. La referencia válida permanece en Fase 5 (GLPI 11.0.8).

Resultado final: 19 cumple, 48 parciales, 1 no cumple y 1 no validable. El diseño exacto del BFF/plugin está en `BFF_DESIGN.md`; no existe código BFF en el repositorio.
