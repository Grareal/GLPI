# Problemas encontrados

Fecha de corte: 2026-08-16. Los secretos detectados se describen como `***REDACTED***`; sus valores no se reproducen.

## CRÍTICO

### C-01 — Credenciales y tokens reales incrustados — CORREGIDO EN CÓDIGO

- Requisitos: RNF-01, RNF-02, RNF-16.
- Archivos: `glpi_models.dart`, `glpi_config.dart`, `office_smtp_config.dart`, `legacy_api_service.dart`.
- Causa: defaults con App-Token, user_token, contraseña SMTP y API key.
- Solución: defaults vacíos/`--dart-define`, configuración GLPI previa al login, rotación recomendada de valores históricos y migración automática de App-Token, user_token, contraseña SMTP y API key Legacy a Keystore/Keychain mediante `flutter_secure_storage`.

### C-02 — Puerta administrativa bootstrap y privilegios fabricados — CORREGIDO

- Requisitos: RF-02, RF-05, RNF-04, RNF-14b.
- Archivos: `glpi_auth_service.dart`, `glpi_api_service.dart`, login/settings.
- Causa: credencial fija creaba un User mediante token de servicio y construía localmente una sesión Super-Admin aunque GLPI no asignara ese perfil.
- Solución: eliminado el flujo, las credenciales y los parámetros que forzaban actor/perfil. Los permisos ahora derivan de la sesión GLPI.

### C-03 — Sincronización offline no idempotente — CORREGIDO EN CLIENTE; GARANTÍA GLOBAL REQUIERE BFF

- Requisitos: RF-29 a RF-33b, RNF-13, RNF-19.
- Archivos: `receipt_sync_engine.dart`, `receipt_sync_models.dart`, `drift_receipt_sync_store.dart`, `glpi_receipt_sync_gateway.dart`.
- Causa histórica: la clave idempotente solo existía en SQLite y un retry repetía el POST de Ticket.
- Solución aplicada: UUID v4 estable, snapshot completo en Drift, máquina persistente de estados, checkpoint tras cada efecto confirmado, recuperación de Ticket/Document por UUID/hash, registro inmediato de IDs remotos, links/asignaciones idempotentes, unión de doble tap y backoff exponencial de 2 s a 5 min.
- Pruebas: además de unit tests, UAT real `uat-20260814225630651-offline` perdió respuesta tras Ticket, falló antes de Document y perdió respuesta tras el primer `Document_Item`; reinicios, retry, job repetido y doble tap terminaron en Ticket 164 y Document 7. MariaDB confirmó exactamente uno de cada uno.
- Riesgo residual: la Legacy REST API no ofrece una restricción UNIQUE/`Idempotency-Key`; dos clientes o una búsqueda GLPI no consistente todavía requieren BFF/plugin para garantía autoritativa.

### C-04 — Creación online no transaccional — PARCIALMENTE CORREGIDO; REQUIERE BFF

- Requisitos: RF-18, RF-28, RF-28b, RNF-14.
- Archivos: `glpi_tickets_repository.dart`, `receipt_sync_engine.dart`, `glpi_receipt_sync_gateway.dart`.
- Solución aplicada: el flujo online usa el mismo job durable antes de la primera mutación, valida propietarios, checkpointa Ticket/links/asignaciones/Document y, ante fallo permanente, revierte únicamente asignaciones cuyo owner aún coincide con el solicitante y marca el Ticket `[SYNC_FAILED]` sin borrarlo.
- Riesgo residual: Ticket, Item_Ticket, PUT de activos y Document no pueden formar una transacción ACID desde Flutter con Legacy REST. Falta compare-and-set/versionado server-side para excluir carreras entre la validación y el PUT.

### C-05 — Reenvío sustituye documento firmado por PDF sin firmas — CORREGIDO; SMTP REAL PENDIENTE

- Requisitos: RF-21, RF-26, RF-28b, RNF-03.
- Archivos: `glpi_receipt_detail_screen.dart`, `receipt_document_integrity_service.dart`, `glpi_api_service.dart`.
- Solución: localiza el `Document_Item`, descarga `Document/:id?alt=media` con App/Session Token, calcula SHA-256, bloquea si difiere y entrega al SMTP exactamente los bytes descargados. Ya no llama al generador PDF para reenvío/compartir.
- Prueba: Document 6 se descargó desde GLPI 11.0.8; 17 790 bytes y SHA-256 local/remoto idéntico. La alteración se bloquea en test. Falta entrega SMTP real.

## ALTO

### A-01 — Auditoría GLPI incompleta — PARCIALMENTE VALIDADA; REQUIERE BFF/PLUGIN

- Requisitos: RF-11b, RF-17b, RF-28b, RF-33b, RNF-14/14b/14c.
- Evidencia UAT: `glpi_logs` registró alta/edición User, alta/cambios/asignación de activos, Ticket, requester, `Item_Ticket`, Document, cuatro `Document_Item` y anulación con actor `inventory_admin (14)` y fecha/hora.
- Pendiente: firma, correo, reenvío y acción offline no crean un evento nativo diferenciado. Se requiere evento server-side auditable por activo/usuario/resguardo con actor y hora real.

### A-02 — PDF no se vincula a activos/usuario — CORREGIDO Y VALIDADO EN UAT

- Requisito: RF-25.
- Solución: un solo `Document` se asocia idempotentemente a Ticket, User y cada activo; cada target tiene checkpoint y consulta previa de `Document_Item`.
- Prueba: Document 6 tiene exactamente cuatro targets únicos (Ticket 163, User 19, Computer 300/301); el retry de Document 7 conservó tres targets únicos sin duplicados.

### A-03 — Offline no conserva firma/PDF — CORREGIDO EN CÓDIGO

- Requisitos: RF-29, RNF-05, RNF-13.
- Solución: antes de crear Ticket se persisten usuario, activos, observaciones, fecha real, tres firmas, PDF, SHA-256, tamaños, UUID y estado. Móvil/desktop usa `ApplicationSupport/receipt_jobs/<uuid>`; web conserva bytes dentro del job durable. Los archivos no se eliminan automáticamente.
- Prueba: reconstrucción de modelo/store después de reinicio, lectura exacta de PDF y firmas y detección de manipulación.
- Riesgo residual: los artefactos de negocio no están cifrados como archivos; deben protegerse adicionalmente si la política MDM no cifra el dispositivo.

### A-04 — Anulación implementada como borrado — CORREGIDO Y VALIDADO EN UAT

- Requisitos: RF-27, RF-28b.
- Solución: se retiró DELETE del flujo; ACTIVO → CANCELADO exige motivo y registra actor, UTC, folio y owner observado por activo. El Ticket se conserva/cierra y las asignaciones no se liberan automáticamente.
- Prueba: Ticket 163 fue cerrado con motivo/actor/UTC; logs 2575–2578 registraron título, contenido y estado. Ticket, Document 6 y cuatro asociaciones permanecieron; no hubo DELETE ni liberación automática.

### A-05 — Tokens siguen en SharedPreferences — CORREGIDO EN CÓDIGO; DISPOSITIVO REAL PENDIENTE

- Requisito: RNF-02.
- Solución: `flutter_secure_storage` para GLPI App/User Token, SMTP password y API key Legacy; migración automática y borrado de JSON/claves antiguas. Session-Token permanece solo en memoria. Android deshabilita backup y eleva `minSdk` a 23, mínimo de la dependencia.
- Pruebas: migración y ausencia de secretos en SharedPreferences. Falta prueba instrumental en Android Keystore/iOS Keychain físicos.

### A-06 — Correo sin outbox ni auditoría — PENDIENTE PARCIAL

- Requisitos: RF-24, RF-28b, RNF-16, RNF-19.
- Causa: SMTP desde el dispositivo sin reintento idempotente/registro GLPI.
- Solución aplicada: timeout 30 s y el fallo ya no hace fallar el resguardo ni invita a repetirlo. Falta outbox server-side y CC configurable.

### A-07 — Dependencia Legacy en flujo GLPI — PENDIENTE

- Requisitos: RF-07 a RF-09, RF-18, RF-29, RNF-11.
- Causa: nuevo resguardo consulta empleado/empresa en `localhost:5192`; el servicio no estaba disponible.
- Recomendación: decidir fuente maestra y encapsularla en BFF; ofrecer fallback controlado o eliminar dependencia.

### A-08 — PDF no es autosuficiente para Unicode — CORREGIDO

- Requisitos: RF-20, RNF-07, RNF-17.
- Solución: Roboto Regular/Bold se incluyen como assets junto con licencia Apache 2.0; se retiró `PdfGoogleFonts` y la carga se reutiliza por proceso.
- Prueba: PDF offline con `á é í ó ú ñ Ñ ¿ ¡`, una y cien filas, sin solicitudes ni warnings Unicode.

### A-09 — Sesión expirada cambiaba de actor — CORREGIDO

- Requisitos: RF-04, RF-11b, RF-17b, RNF-14b.
- Causa: un 401 de credenciales reconectaba con user_token de servicio.
- Solución: solo sesiones de servicio se renuevan y reintentan una vez; una sesión humana se invalida y solicita login.

### A-10 — Selección multiactivo se perdía entre búsquedas — CORREGIDO

- Requisitos: RF-18, RF-28, RF-39.
- Causa: seleccionados derivados de la página `_assets` visible.
- Solución: mapa estable por `assetKey`; QR busca en toda la DB local y se eliminó la doble consulta de búsqueda.

### A-11 — GLPI 11 expandía IDs y ocultaba una relación Document_Item — CORREGIDO Y VALIDADO EN UAT

- Requisitos: RF-17b, RF-25, RF-33, RNF-13, RNF-19.
- Causa: `expand_dropdowns=true` sustituye `users_id` por una etiqueta, por lo que el motor no podía detectar owners/conflictos; además, `User/:id/Document_Item` devolvió vacío aunque la fila existía y un retry podía duplicarla.
- Solución: `getItem`/`getChildItems` permiten respuesta cruda; sincronización, conflictos e historiales relacionales usan IDs sin expandir. La idempotencia de documentos consulta la colección canónica `Document/:id/Document_Item` y filtra `itemtype + items_id`.
- Prueba: Computer 300 devolvió owner numérico 19 en modo crudo; Document 6/7 conservaron cuatro/tres targets únicos, incluida la asociación User, después de retry.

## MEDIO

### M-09 — Sincronización no arrancaba al recuperar conectividad — CORREGIDO EN CLIENTE; DISPOSITIVO/GLPI PENDIENTE

- Requisitos: RF-30, RF-31, RNF-19.
- Solución: `connectivity_plus` solo dispara la evaluación; `getActiveProfile` confirma reachability GLPI, un lock global evita doble ejecución y el motor conserva backoff/checkpoints.
- Pruebas: offline→online, Wi-Fi/Internet con GLPI caído y eventos repetidos.
- Pendiente: validar cambio real de red en Android/iOS y recuperación contra GLPI UAT.

### M-10 — Captura offline dependía de usuarios/activos existentes — CORREGIDO EN CLIENTE; UAT PENDIENTE

- Requisitos: RF-32, RF-33, RF-38.
- Solución: usuario/activo manual se persisten en el job con `pendingValidation`; `PENDING_VALIDATION` impide crear Ticket. La reconciliación distingue exacto, posible, ambiguo y conflicto, y solo auto-vincula identificadores exactos.
- Pruebas: serialización/reinicio, colaborador exacto, correo posible, múltiples coincidencias y conflicto inventario/serie.
- Riesgo: la búsqueda/matriz de campos debe validarse contra la versión GLPI UAT; compare-and-set sigue siendo BFF/plugin.

### M-01 — Folio por segundo podía colisionar — MEJORADO, NO CERRADO

- Requisito: RF-19.
- Solución: microsegundos + secuencia + entropía; test de 10 000 generaciones.
- Riesgo restante: sin UNIQUE server-side no existe garantía absoluta entre dispositivos.

### M-02 — Catálogos incompletos y sin política — CORREGIDO EN CLIENTE; PARCIALMENTE VALIDADO EN UAT

- Requisitos: RF-34 a RF-36.
- Solución: TTL 24 h, stale-while-revalidate, índices, Entity y modelos por seis familias; Configuración expone sincronización única con concurrencia 3, progreso, fecha y errores.
- UAT: Location 5 y State 5 fueron creados/consultados correctamente; Entity raíz ya estaba validada. Faltan marcas/modelos/fabricantes y la experiencia de sincronización completa.

### M-03 — Listado de resguardos N+1 — MITIGADO

- Requisitos: RNF-06, RNF-10, RNF-18.
- Solución: máximo 4 requests concurrentes, páginas de Ticket, batch SQLite y deduplicación in-flight del refresh. Historial global dejó de cargar todos los usuarios y usa `getMultipleItems` solo para IDs presentes.
- Evidencia: historiales live 785–1417 ms en tres UAT de Fase 5.
- Pendiente: Legacy API no ofrece batch de `Item_Ticket` child collections para múltiples Tickets. Endpoint agregado **REQUIERE BFF**.

### M-04 — Historial global incompleto y polling agresivo — CORREGIDO Y VALIDADO EN UAT

- Requisitos: RF-11, RF-17, RNF-18.
- Solución: además de reducir polling 12 → 60 s, se añadieron historiales paginados por `requesterId` y `itemtype/items_id`, navegación a resguardo/PDF y batch `getMultipleItems` para Tickets. No se filtran todos los Tickets en memoria.
- UAT: User 19 y Computer 300/301 recuperaron Ticket 163 mediante `Ticket_User`/`Item_Ticket`; el mismo flujo abrió y verificó Document 6.

### M-05 — Build Android dependía de ZIP local — CORREGIDO; ENTORNO BLOQUEADO

- Archivo: `android/gradle/wrapper/gradle-wrapper.properties`.
- Solución: URL oficial Gradle 8.14.
- Bloqueo: Java no confía en la CA de la conexión (`PKIX path building failed`).

### M-06 — API v2 candidata con autenticación legacy — PENDIENTE

- Requisitos: RF-01, RF-03, RNF-09.
- Causa: discovery incluye `/api.php/v2.2`, pero llama `initSession`/user_token de API legacy.
- Recomendación: separar clientes; v2 debe usar OAuth2 según contrato oficial.

### M-07 — Permisos y entidades mapeados parcialmente — MEJORADO

- Requisitos: RF-05, RNF-04.
- Solución: se quitaron privilegios forzados y búsquedas de entidades por nombres del cliente. Falta matriz de derechos probada.

### M-08 — Observaciones multilínea se truncaban — CORREGIDO

- Requisito: RF-18.
- Solución: parser conserva líneas de continuación.

### M-11 — Usuarios descargaban hasta 401 registros — CORREGIDO Y VALIDADO EN UAT

- Requisitos: RF-07, RF-08, RNF-06, RNF-10, RNF-18.
- Solución: `/search/User`, páginas de 20, máximo 50, carga incremental, debounce 300 ms, server-side OR por Search Options reales y generación que ignora respuestas obsoletas. Dashboard obtiene `totalcount` con una sola fila; nuevo resguardo usa búsquedas acotadas.
- Evidencia: 20 usuarios en 1 056–2 093 ms (dos observaciones) y búsqueda OR final en 1 959 ms contra GLPI 11.0.8.
- Riesgo: falta volumen/perfil limitado/red real; los field IDs deben versionarse si se soporta otra familia GLPI.

### M-12 — Recovery penalizaba toda sincronización — CORREGIDO EN CLIENTE

- Requisitos: RF-18, RF-25, RF-29 a RF-33, RNF-06, RNF-13, RNF-19.
- Causa: primera ejecución hacía búsquedas por UUID/hash y GET de existencia antes de cada asociación, aunque POST/PUT acabara de confirmar el efecto.
- Solución: fast path solo para job nuevo con cero intentos; recovery path para checkpoint/retry/timeout/reinicio. Targets independientes usan concurrencia máxima 3 y checkpoints serializados.
- Evidencia: 12 158 ms antes; 5 067 / 5 601 / 8 498 ms después. Tres UAT conservaron exactamente un Ticket/Document tanto en happy path como con respuesta perdida y retry.
- Riesgo: no resuelve atomicidad ni carreras multi-cliente; eso sigue **REQUIERE BFF**.

### M-13 — Sin telemetría segura y splash artificial — CORREGIDO EN CLIENTE

- Requisitos: RNF-06, RNF-18, RNF-19.
- Solución: buffer acotado de métricas por operación y UUID, endpoint sin query y sin payload/headers; tests contra fuga de secretos. Splash elimina 900 ms fijos y espera solo inicialización previa a `runApp`.
- Pendiente: exportador/retención productiva y frame timing en dispositivo objetivo.

### M-14 — Detalles mostraban snapshots parciales — CORREGIDO EN CLIENTE; LIVE AMPLIADO PENDIENTE

- Requisitos: RF-07, RF-13, RF-22.
- Causa: las rutas de detalle recibían el objeto parcial de `/search/User` o de la caché de inventario y nunca consultaban el registro actual.
- Solución: muestran el snapshot inmediatamente y refrescan `User/:id` o `<itemtype>/:id` sin bloquear; conservan etiquetas relacionales que GLPI puede omitir según perfil. User muestra nombre/login/correo/teléfono/entidad/ubicación/perfil/estado; activo muestra nombre/tipo/inventario/serie/modelo/marca/estado/ubicación/owner/entidad.
- Prueba: dos widget tests completos. La UAT write se amplió, pero no se ejecutó en esta fase por ausencia de secretos locales.

### M-15 — FTS con guiones y filtros combinados incompletos — CORREGIDO

- Requisitos: RF-14, RF-15, RF-41.
- Causa: `SER-DOS*` era interpretado por FTS5 como operador/columna; estado y ubicación se filtraban después de traer hasta 80 filas, por lo que podían ocultarse matches válidos.
- Solución: tokens FTS entrecomillados; índice textual incluye estados, ubicaciones, entidades, fabricante y modelos; filtros tipo/estado/ubicación ocurren antes de `LIMIT/OFFSET`.
- Prueba: SQLite real en memoria con serie/inventario con guion y combinación marca+modelo+tipo+estado+ubicación con `limit: 1`.

### M-16 — Área de firmas insuficiente — CORREGIDO Y PROBADO ESTRUCTURALMENTE

- Requisitos: RF-20, RF-21.
- Solución: área 90→118 pt, padding interior, separación firma/línea/título/nombre/fecha, `BoxFit.contain`, NOTA como último texto y tabla de datos compactada para conservar 1/2 activos en una página.
- Prueba: PNG reales 80×40, 900×450, 700×180 y 220×760; documentos de 1, 2, 7 y 100 activos, tres firmas embebidas, 1/1/2/6 páginas y 102–359 ms.
- Pendiente RF-20: logo/plantilla institucional aprobada. No se inventó un activo visual.

### M-17 — Último login se actualizaba al leer múltiples ítems — CORREGIDO; LIVE PENDIENTE

- Requisito: RF-06.
- Causa: `LastLoginService.record()` estaba en `getMultipleItems` y faltaba en el retorno exitoso de `connectWithCredentials`.
- Solución: se movió al punto exacto posterior a autenticación/configuración persistida. La sonda live ahora exige timestamp dentro de un minuto del login.
- Pendiente: ejecutar la sonda con credenciales UAT; por ello RF-06 no se elevó artificialmente.

### M-18 — Dependencia Legacy obligatoria para elegir responsable — MEJORADO; E2E PENDIENTE

- Requisitos: RF-07 a RF-09, RF-18.
- Solución: nuevo selector directo `/search/User`, máximo 20, debounce 300 ms y descarte de respuestas obsoletas. El match con nómina Legacy queda como alternativa, no como única ruta.
- Pendiente: creación UAT desde el selector directo y decisión definitiva de fuente maestra.

### M-19 — Catálogos sin prueba de ciclo completo — MEJORADO; LIVE PENDIENTE

- Requisitos: RF-34 a RF-36.
- Solución: repositorio inyectable sin cambiar singleton productivo; prueba remoto→Drift→offline→TTL/SWR→force refresh. Live write crea Location, State, Entity, Manufacturer y seis modelos y repite GLPI→Drift→offline.
- Evidencia ejecutada: ciclo unitario completo aprobado. El bloque live compiló pero quedó omitido sin credenciales; estados permanecen parciales.

### M-20 — Perfil limitado no validado — UAT PREPARADA, NO EJECUTADA

- Requisitos: RF-05, RNF-04.
- La sonda crea un User UAT separado, le asocia el perfil Self-Service, autentica con esa identidad, confirma lectura permitida de activos y denegación de administración de perfiles. No modifica perfil, contraseña ni derechos de `inventory_admin`.
- Bloqueo actual: no existe configuración local con App-Token/password en este checkout. No se afirma permitido/denegado hasta ejecutar la UAT.

## BAJO

### B-01 — Cobertura automática insuficiente — MEJORADA, AÚN PENDIENTE

- Cobertura inicial: 5.53% (433/7836). Fase 5 alcanzó 14.14% (1470/10394). Fase 6 alcanza 19.00% (2044/10757) con 55 pruebas regulares aprobadas y 2 sondas live omitidas sin secretos; la cobertura integral sigue siendo baja para declarar producción.
- Añadido en Fase 3: historial vacío/múltiple/cancelado/paginado, captura manual durable, reconciliación exacta/posible/ambigua/conflicto, conectividad offline→online/GLPI caído, QR/cooldown/roundtrip, historial de búsqueda, debounce, estados seguros y último login.
- Falta: SMTP real, permisos/entidades limitados, QR físico, repositorios restantes y widgets E2E. La integración GLPI read/write crítica ya cuenta con sonda opt-in.

### B-02 — 15 avisos informativos del analizador — PENDIENTE

- Incluyen uso de `BuildContext` tras awaits, APIs deprecadas, estilo Legacy e imports menores.
- No impiden build/análisis; deben corregirse antes de elevar lints a error en CI.

### B-03 — Documentación histórica contradictoria — CORREGIDO

- Se retiraron nueve Markdown históricos que describían mocks, credenciales, estados de implementación o planes ya reemplazados.
- `README.md`, `AUDITORIA_REQUISITOS.md`, `ISSUES_FOUND.md` y `PERFORMANCE_AUDIT.md` son ahora la referencia del estado actual. Se conservaron requisitos, migración y documentación técnica específica de plataforma.

## REQUIERE BFF/PLUGIN — contrato propuesto

La garantía global de C-03/C-04, el folio único entre dispositivos y el correo exactamente una vez no pueden implementarse de forma autoritativa con una secuencia de llamadas Legacy REST desde Flutter.

El contrato final, códigos, modelo de concurrencia, transacción GLPI, staging de PDF, autorización, auditoría, outbox y endpoint agregado se especifican en `BFF_DESIGN.md`. Decisión clave: un BFF que solo orquesta Legacy REST sigue sin ACID; el executor transaccional debe vivir en un plugin/servicio dentro de la frontera GLPI.

- Operación: `POST /v1/receipts/commit`.
- Header obligatorio: `Idempotency-Key: <localUuid>`; índice UNIQUE server-side.
- Entrada: UUID, folio, `capturedAt`, actor GLPI, entidad, usuario, activos con owner/versión esperados, datos del resguardo, PDF + SHA-256, hashes de firmas y orden de envío de correo.
- Transacción: validar permisos/owners, reservar UUID+folio, crear Ticket, Item_Ticket, asignaciones, Document y todos los Document_Item; rollback completo si una operación previa al commit falla.
- Salida estable en todo retry: estado, Ticket ID, Document ID, targets asociados, conflictos y versión. El mismo key con payload distinto responde `409`.
- Correo: outbox transaccional creado en el mismo commit, clave UNIQUE por `receiptUuid:eventType`; worker con retry/backoff y estado consultable. SMTP nunca forma parte de la transacción GLPI.
- Auditoría: evento inmutable con actor, fecha real, fecha de sincronización, acción, UUID, folio e IDs GLPI; plugin/BFF debe escribir el mecanismo soportado por la versión GLPI objetivo.
- Precondición: actualizar propietario solo si owner/versión coincide con la entrada; un conflicto no debe sobrescribir cambios externos.
