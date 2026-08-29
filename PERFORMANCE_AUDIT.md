# Auditoría de rendimiento

Fecha: 2026-08-16

## Estado inicial

- Splash con espera artificial fija de 2400 ms antes del login.
- Resguardos: una consulta de `Item_Ticket` por cada Ticket candidato (N+1) mediante `Future.wait` sin límite.
- Tickets solicitados en un único rango grande y usuarios/historial con límites fijos.
- Catálogos en memoria sin TTL: podían quedar obsoletos toda la sesión; al cargar desde DB se refrescaban sin política explícita.
- Caché de resguardos: borrado total y un `await` SQLite por registro.
- Historial: polling cada 12 s (5 solicitudes/minuto) aunque no hubiera cambios.
- Entidades: tres búsquedas secuenciales por nombres hardcodeados, además de varios endpoints fallback.
- PDF: descargaba las dos fuentes en cada generación. Ante fallo de red repetía el intento y caía a Helvetica sin Unicode.
- Nuevo resguardo: la búsqueda se disparaba por listener con debounce de 200 ms y también por `onChanged`, duplicando consultas SQLite.
- Selección de activos: se reconstruía solo desde la página de resultados visible; cambiando la búsqueda se perdían activos del envío aunque el contador permaneciera.
- SQLite sin índices específicos para cola por estado/fecha, lookup por tipo/nombre y recibos por código/ticket.
- Inventario activo: ya tenía una base positiva — sincronización por páginas, concurrencia máxima de 3 tipos, FTS5 y paginación local.

En 2026-08-14 se habilitó GLPI local 11.0.8 y se midieron autenticación, lectura y una UAT completa de escritura en loopback. La muestra write incluye CRUD, PDF, Ticket, relaciones, Document, historiales, anulación y reanudación offline con fallos controlados.

## Cambios realizados

| Problema | Archivo | Solución | Riesgo | Beneficio |
|---|---|---|---|---|
| Espera artificial de arranque | `splash_screen.dart` | 2400 → 900 ms | Bajo, reduce duración de animación | 1500 ms menos antes del login. |
| N+1 sin control | `glpi_tickets_repository.dart` | Workers con máximo 4 requests | Bajo; puede aumentar tiempo frente a concurrencia ilimitada | Evita ráfagas de cientos de conexiones/429. |
| Ticket range grande | `glpi_tickets_repository.dart` | Páginas de 200 hasta límite | Bajo | Rango correcto y memoria acotada por página. |
| Escrituras SQLite secuenciales | `app_database.dart` | Reemplazo en una transacción y batch | Bajo | Reduce commits y riesgo de caché parcialmente reemplazada. |
| Índices faltantes | `app_database.dart`, schema v6 | Índices operacionales más `requester_id, created_at` | Bajo; costo de migración inicial | Mejora filtros de cola, lookup e historial por usuario. |
| Catálogo sin expiración | `glpi_lookup_repository.dart` | TTL 24 h + stale-while-revalidate + force refresh | Bajo | Evita llamadas repetidas y datos eternamente obsoletos. |
| Polling agresivo | `glpi_history_screen.dart` | 12 → 60 s | Medio: historial menos inmediato | 80% menos polling en reposo. |
| Búsquedas de entidades hardcodeadas | `glpi_api_service.dart` | Eliminadas tres búsquedas por nombres | Bajo | Menos latencia y comportamiento independiente del cliente. |
| Fuentes PDF remotas | `receipt_pdf_service.dart`, `assets/fonts/` | Roboto Regular/Bold locales, licenciadas y reutilizadas | Bajo; +342 KB de assets | Cero red, Unicode determinista y sin fallback. |
| Retry de sincronización repetía trabajo | `receipt_sync_engine.dart` | Checkpoint después de cada efecto, recuperación por UUID/hash y backoff | Bajo; más escritura local | Reanuda solo lo pendiente y evita tráfico/duplicados por retry. |
| Búsqueda duplicada | `glpi_new_receipt_screen.dart` | Único listener, debounce 300 ms | Bajo | Una consulta por pausa de escritura. |
| QR limitado a página visible | `glpi_new_receipt_screen.dart` | Consulta FTS local por código | Bajo | Encuentra activos cacheados fuera de la vista actual. |
| Historial por usuario/activo inexistente | `receipt_history_repository.dart`, schema v6 | Caché relacional paginada; `Ticket_User`/`Item_Ticket` y batch `getMultipleItems` como fallback | Medio; campos GLPI pendientes de UAT | Evita descargar todos los Tickets y filtrar en memoria. |
| Búsqueda global podía inducir cargas completas | `glpi_global_search_screen.dart`, `glpi_users_repository.dart` | Activos por FTS paginado, usuarios por `/search/User` con rango/forcedisplay, resultados acotados y debounce 300 ms | Medio; IDs de Search dependen de GLPI | Memoria/red acotadas por consulta. |
| Recuperación de red requería acción manual | `connectivity_sync_coordinator.dart` | Evento offline→online, health check GLPI y lock único; sin polling | Bajo | Cero polling adicional y no confunde Wi-Fi con GLPI disponible. |
| Actualización de catálogos sin coordinación | `catalog_sync_service.dart` | Lotes con concurrencia máxima 3, progreso, errores y deduplicación in-flight | Bajo | Evita ráfagas y llamadas duplicadas por doble tap. |
| Escaneo múltiple podía repetir lecturas | `qr_scanner_dialog.dart` | Set, cooldown 1200 ms y resolución posterior en lotes de 4 | Bajo | Evita duplicados y limita concurrencia al resolver códigos. |
| IDs expandidos impedían validar owner | `glpi_api_service.dart`, `glpi_receipt_sync_gateway.dart` | Lecturas relacionales crudas sin `expand_dropdowns` | Bajo | Evita PUT redundante y detección falsa de activo libre. |
| User/Document_Item no era fiable en GLPI 11 | `glpi_receipt_sync_gateway.dart` | Consulta canónica desde Document y filtro por target | Bajo | Evita una asociación duplicada en cada retry y reduce ambigüedad. |

## Métricas

| Operación | Antes | Después | Mejora observada |
|---|---:|---:|---:|
| Espera fija splash | 2400 ms | 900 ms | 62.5% menos (valor de código) |
| Polling historial | 5/min | 1/min | 80% menos requests (valor de código) |
| Búsquedas especiales de entidades | 3 + fallbacks | 0 + fallbacks estándar | 3 requests menos por carga |
| Concurrencia N+1 resguardos | Sin límite | Máximo 4 | Pico acotado; latencia GLPI no medida |
| Intentos de fuente por dos PDFs | 4 descargas posibles | 0 | 100% menos requests de fuente |
| PDF 1 activo | 277 ms (baseline original) | 271 ms (posterior a UAT) | 2.2% menos en esta muestra; cumple RNF-07 |
| PDF 100 activos | 200 ms (baseline original) | 223 ms (posterior a UAT) | 11.5% más en esta muestra; varianza, cumple RNF-07 |
| Build web release | 106.0 s inicial | 113.2 s posterior a UAT | 6.8% más lento; toolchain/caché, no métrica de UX |

### GLPI 11.0.8 live read-only

Muestra única en `localhost:8081`, perfil Super-Admin, primera página y sin carga concurrente externa. Los tiempos Flutter incluyen HTTP y parseo del servicio actual, no render de pantalla.

| Operación | Directo PowerShell | Flutter actual | Resultado |
|---|---:|---:|---|
| `initSession` | 881 ms | 685 ms con `get_full_session=true` | OK |
| `getFullSession` | 322 ms | Incluido en login | OK |
| `getActiveProfile` | 341 ms | Incluido en login | Super-Admin |
| Listar usuarios (0–9) | 669 ms | 820 ms | 10 registros |
| Computer (0–9) | 813 ms | 649 ms | 10 registros |
| Monitor (0–9) | 709 ms | 403 ms | 10 registros |
| Printer (0–9) | 646 ms | 357 ms | 10 registros |
| Phone (0–9) | 377 ms | 470 ms | 10 registros |
| Peripheral (0–9) | 327 ms | 441 ms | 10 registros |
| Detalle de activo | 351 ms | 594 ms | OK |
| Buscar activo | 593 ms | 566 ms | 1 resultado en Flutter |
| Location | 483 ms | 342 ms | OK, catálogo vacío |
| Entity | 566 ms | 385 ms | 1 entidad |
| State | 403 ms | 369 ms | OK, catálogo vacío |
| Buscar usuario | 647 ms | 605 ms | 1 resultado en Flutter |
| `killSession` | 416 ms | 561 ms | OK |

Todas las operaciones medidas quedaron por debajo de 1.1 s en loopback. Esto aporta evidencia favorable para RNF-06, pero no sustituye una prueba con red UAT representativa, volumen completo, concurrencia ni render UI.

### GLPI 11.0.8 live write UAT

Corrida final `UAT_20260814225630651`, una muestra por operación en loopback. Los `ensure*` incluyen la lectura idempotente y, cuando corresponde, el POST/PUT.

| Operación | Tiempo real | Resultado |
|---|---:|---|
| `initSession` + full session | 774 ms | Super-Admin/raíz |
| Crear User | 611 ms | User 19 |
| Editar User | 378 ms | Nombre/comentario y Log nativo |
| Crear Computer 1 / 2 | 672 / 681 ms | Computer 300/301 |
| Crear Monitor | 407 ms | Monitor 134 |
| Cambiar ubicación | 536 ms | Computer 300 |
| Cambiar estado | 986 ms | Computer 300 |
| Asignar usuario | 587 ms | Computer 300 → User 19 |
| Generar PDF firmado (2 activos) | 208 ms | 17 790 bytes |
| Crear Ticket | 893 ms | Ticket 163 |
| Asegurar `Item_Ticket` | 1320 / 1414 ms | Dos links únicos |
| Asegurar asignaciones | 453 / 896 ms | Segunda asignación mutó; primera ya coincidía |
| Crear Document | 701 ms | Document 6 |
| Asegurar `Document_Item` | 1405 / 1430 / 831 / 777 ms | Ticket/User/Computer/Computer únicos |
| Sincronización principal completa | 12 158 ms | 13 round-trips efectivos más validaciones/checkpoints |
| Descargar PDF | 289 ms | SHA-256 local/remoto idéntico |
| Historial User | 726 ms | Ticket 163 recuperado |
| Historial Computer 1 / 2 | 678 / 881 ms | Ticket 163 recuperado |
| Anulación | 848 ms | PUT Ticket; sin DELETE |
| Consultar Log por objeto | 342–524 ms | User/activos/Ticket/Document |

La sincronización completa es el cuello de botella medido: 12.2 s aun en loopback. No proviene del PDF (208 ms), sino de la secuencia Legacy REST necesaria para validar, crear, asociar y confirmar cada efecto. Un BFF transaccional/agregado reduciría round-trips; paralelizar indiscriminadamente desde Flutter aumentaría carreras y carga de GLPI.

La UAT offline ejecutó una creación de Ticket, dos intentos de Document (uno falló antes del efecto), cuatro llamadas de asociación y tres reanudaciones. Terminó con un Ticket/Document exactos; no se registró un cronómetro total aislado para ese escenario, por lo que no se inventa una duración agregada.

Ambos PDFs cumplen RNF-07 en tiempo en este equipo. No se afirma mejora estadística por una sola muestra. La prueba usa Roboto local, caracteres `á é í ó ú ñ Ñ ¿ ¡` y 100 activos sin acceso de red ni warnings Unicode.

## Cuellos de botella pendientes

1. El listado de resguardos conserva N+1; limitar concurrencia protege GLPI, pero la solución correcta es un endpoint/BFF que devuelva Ticket y activos juntos o una búsqueda GLPI validada.
2. La pantalla dedicada de Usuarios ya usa `/search/User`, páginas de 20, búsqueda OR server-side por login/nombre/apellido/correo/ubicación/entidad, debounce y descarte de respuestas obsoletas. Falta validar volumen y permisos limitados en una red UAT representativa.
3. La sincronización de resguardo hace varias operaciones REST inevitables; ya reanuda por checkpoint, pero un BFF transaccional reduciría round-trips y carreras.
4. Generación PDF y procesamiento de firmas ocurren en el isolate principal; debe perfilarse en un dispositivo de gama objetivo antes de mover trabajo a isolate.
5. La caché de inventario admite hasta 6000 elementos por cada uno de 16 tipos; los límites deben ajustarse con datos reales y métricas de GLPI.
6. La telemetría estructurada ligera quedó implementada en Fase 5; falta decidir exportador/retención productiva. El buffer actual es local y acotado a 500 eventos.

## Métricas no disponibles

- Carga/render inicial de pantallas y páginas grandes: **No medido**; las corridas live cubrieron servicios, no frames/render UI.
- SMTP real: **No medido: requiere servidor/credenciales de pruebas**. Descarga real de Document sí fue medida (289 ms).
- Android: build bloqueado por `PKIX path building failed`; no es una regresión de código medida.
- iOS: requiere macOS/Xcode.
- Cámara y escaneo continuo: lógica/cooldown probados; **Pendiente validación física**.

## Fase 5 — performance, latencia percibida y UX

Fecha de medición: 2026-08-16. GLPI 11.0.8 local en `localhost:8081`. La instancia mostró varianza real entre corridas; por eso la sincronización principal se ejecutó tres veces y se reportan min/mediana/max. Los fixtures UAT se conservaron y no se ejecutó `DELETE`.

### Instrumentación segura

`performance_metrics.dart` registra exclusivamente operación, duración, resultado (`success`/`error` o ruta fast/recovery), endpoint sin query y correlation/local UUID cuando existe. La API del registrador no acepta headers, cuerpos ni metadata arbitraria. Se instrumentaron bootstrap, login, usuarios, inventario/búsquedas locales, catálogos, historial, sync/offline, Ticket, Item_Ticket, asignaciones, PDF, Document, Document_Item, checkpoints, descarga y anulación.

El endpoint se normaliza eliminando query y fragment. Tests verifican que `user_token`, password y contenido de excepciones no aparezcan en la métrica. Se conserva un buffer circular de 500 eventos y se emite JSON mediante `dart:developer`; aún no existe exportador remoto.

### DAG y rutas de sincronización

```text
persistencia local + PDF/hash/firmas
             |
      validar owners (<=3, solo GET; activos distintos)
             |
          Ticket POST
             |
   Item_Ticket por activo (<=3, targets distintos)
             |
   owner GET + PUT por activo (<=3, activos distintos)
             |
        Document POST
             |
 Document_Item Ticket/User/activos (<=3, targets distintos)
             |
        correo / completed
```

- Estrictamente secuencial: persistir job antes de mutar; validación completa antes del Ticket; Ticket antes de Item_Ticket; relaciones antes de asignaciones; asignaciones antes de Document; Document antes de Document_Item; correo después del documento.
- Paralelizable: validaciones de activos distintos, dos `Item_Ticket`, asignaciones de activos distintos y `Document_Item` con targets distintos. Límite por defecto: 3.
- Checkpoints: cada efecto confirmado sigue escribiendo checkpoint. Las respuestas remotas corren en paralelo, pero la acumulación/escritura local se serializa para impedir lost updates.
- No paralelizado: dos operaciones sobre el mismo asset/target; Ticket y Document; compensación. La lista de targets se deduplica por clave.

FAST PATH se usa solo cuando el job inicia en `PENDING` con cero intentos. Omite `findTicketByLocalUuid`, `findDocument` y los GET previos de existencia de `Item_Ticket`/`Document_Item`, porque un POST exitoso devuelve un ID/confirmación inequívoca. RECOVERY PATH se activa ante intento previo, checkpoint intermedio, retry, timeout/respuesta desconocida o reinicio; conserva búsquedas por UUID/hash y verificaciones idempotentes. Las lecturas de owner antes de asignar se conservaron: eliminarlas reduciría detección de conflicto y no existe compare-and-set en Legacy API.

### Sincronización completa — medición real

Baseline anterior: una muestra de **12 158 ms**. Fase 5: **5 067 / 5 601 / 8 498 ms** (min/mediana/max). Contra la mediana, diferencia observada: **6 557 ms, 53.9%**. No se afirma significancia estadística con tres muestras ni se oculta el outlier del servidor.

| Etapa en la ruta crítica | Min | Mediana | Max | Nota |
|---|---:|---:|---:|---|
| Validar dos owners | 399 ms | 457 ms | 500 ms | Dos GET paralelos |
| Ticket | 658 ms | 866 ms | 3 027 ms | El máximo explica gran parte del outlier total |
| Dos Item_Ticket | 830 ms | 903 ms | 1 232 ms | Dos POST paralelos; valor = operación más lenta |
| Asignar dos activos | 1 279 ms | 1 371 ms | 1 684 ms | GET+PUT conservados; valor = activo más lento |
| Document | 421 ms | 862 ms | 918 ms | Un upload |
| Cuatro Document_Item | 649 ms | 656 ms | 734 ms | POST limitados; valor = target más lento |
| Checkpoints/transiciones/residual | 474 ms | 608 ms | 638 ms | Diferencia observada respecto de la suma de la ruta crítica |
| **Total sync** | **5 067 ms** | **5 601 ms** | **8 498 ms** | Tres UAT completas |

El PDF firmado midió **245 / 253 / 301 ms**; no hay evidencia para moverlo a isolate. Se preservaron Roboto local, Unicode, tres firmas y hash remoto idéntico.

### Otras mediciones

| Operación | Min | Mediana | Max | Evidencia |
|---|---:|---:|---:|---|
| Login/initSession write UAT | 975 ms | 985 ms | 1 354 ms | 3 muestras |
| Usuarios primera página (20) | 1 056 ms | — | 2 093 ms | 2 observaciones `/search/User`; total reportado 20 |
| Búsqueda paginada de usuario | 1 959 ms | — | — | OR final, 1 resultado |
| Detalle activo | 675 ms | — | 1 495 ms | 2 observaciones live read Flutter |
| Búsqueda activo | 641 ms | — | 1 833 ms | 2 observaciones live read Flutter |
| Historial usuario | 785 ms | 923 ms | 1 326 ms | 3 UAT write |
| Historial activo (peor de dos) | 995 ms | 1 358 ms | 1 417 ms | 3 UAT write |
| Anulación | 811 ms | 1 042 ms | 1 193 ms | 3 UAT write |
| PDF firmado | 245 ms | 253 ms | 301 ms | 3 UAT write |
| PDF unitario 1 / 100 activos | 247 / 177 ms | — | — | suite final |

Inicio→login visible no se midió con dispositivo/frame timing. Sí se eliminó la espera fija de 900 ms: splash navega tras el primer frame y `startup.bootstrap` mide únicamente Theme/Drift/offline/connectividad reales antes de `runApp`. No se inventa una duración de UI.

### Usuarios, historial y caché

- Usuarios: página de 20 (máximo configurable 50), carga incremental, server-side OR con Search Options reales GLPI 11 (`1,9,34,5,3,80`), debounce 300 ms, generación para ignorar respuestas viejas, loader incremental y refresh que conserva contenido. La coincidencia de empleado para nuevo resguardo también dejó de descargar 401 usuarios y hace búsquedas acotadas.
- Dashboard: el contador usa una página de un elemento + `totalcount`; no materializa cientos de usuarios.
- Historial global: sustituyó la carga completa de usuarios por `getMultipleItems` únicamente para IDs distintos presentes en los 100 logs.
- Resguardos: refresh completo deduplicado in-flight; el N+1 Ticket→Item_Ticket conserva cuatro workers. Legacy API no ofrece un batch correcto de child collections para múltiples Tickets: endpoint agregado **REQUIERE BFF**.
- Inventario: sync in-flight se une al mismo Future en vez de retornar prematuramente; búsquedas siguen en FTS5 local. Catálogos ya tenían TTL 24 h/SWR y deduplicación in-flight.
- No se cachean owners remotos para validación de conflictos.

### SQLite/Drift

`EXPLAIN QUERY PLAN` automatizado confirmó `idx_offline_status_created` en cola y `idx_receipt_requester_created` en historial por usuario. Historial por activo usa `json_each(asset_links_json)` y puede escanear la caché de resguardos; normalizar relaciones locales sería optimización cliente si el volumen medido lo justifica. No se añadió un índice que SQLite no pudiera utilizar.

### Problema → cambio → antes → después → riesgo

| Problema | Cambio | Antes | Después | Riesgo |
|---|---|---:|---:|---|
| Recovery penalizaba flujo feliz | Fast/Recovery explícitos | 12 158 ms, 13 round-trips efectivos + checks | mediana 5 601 ms | Respuesta ambigua debe entrar siempre a recovery; cubierto por UAT |
| Operaciones independientes seriales | Pool máximo 3 + checkpoint serial | sumaba latencia de targets | ruta crítica usa el target más lento | Más carga simultánea acotada; no comparte asset/target |
| Usuarios descargaban hasta 401 | `/search/User`, 20 por página | hasta 401 + filtro Dart | 20 en 1 056 ms | Search IDs dependen de versión; validados en GLPI 11.0.8 |
| UI esperaba sync completo | job/PDF local visible y sync en background | 12 s bloqueando submit | control vuelve tras persistencia local/PDF; sync continúa | SMTP cliente espera a `COMPLETED`; sin outbox sigue siendo parcial |
| Splash fijo | navegación en primer frame | 900 ms artificial | 0 ms artificial | Animación casi no se ve; no había requisito visual |
| Refresh duplicado | deduplicación in-flight | doble tráfico posible | un Future por interacción | Caché no se aplica a owner/conflicto |

### Cliente optimizable restante / requiere BFF

CLIENTE OPTIMIZABLE: medir frames en Android objetivo; normalizar `assetLinks` local si EXPLAIN+volumen lo justifican; paginar/refinar historial global; agregar exportador de métricas con política de retención; ajustar límites de inventario con volumen real.

REQUIERE BFF/PLUGIN: atomicidad Ticket/relaciones/owners/Document; `Idempotency-Key` y UUID/folio UNIQUE global; compare-and-set owner; outbox SMTP exactly-once; evento de negocio auditable único; endpoint agregado de resguardo y listado Ticket+activos que elimine el N+1 remoto.

## Fase 6 — impacto y no regresión

Fecha: 2026-08-16.

| Problema | Cambio | Evidencia | Riesgo |
|---|---|---|---|
| Filtro combinado después de recortar resultados | Tipo/estado/ubicación se ejecutan en SQLite antes de `ORDER/LIMIT/OFFSET` | Test con tres activos y `limit: 1` devuelve el único match correcto | Los filtros de estado/ubicación usan `json_extract`; medir/normalizar columnas solo si volumen real lo exige. |
| Serie/inventario con guion rompía FTS5 (`SER-DOS`) | Cada token FTS se cita antes del sufijo prefix `*` | Búsquedas `SER-DOS` e `INV-TRES` aprobadas | Sin riesgo de red; conserva FTS y paginación. |
| Detalles abrían snapshots parciales | Contenido cacheado inmediato + GET remoto progresivo y deduplicación existente | Widgets completos de User/Asset aprobados | Un GET adicional solo al abrir detalle; no participa en sync de resguardo. |
| Búsqueda global podía pintar una respuesta obsoleta | Contador de generación descarta resultados anteriores | Análisis/pruebas de repositorios | No cancela socket ya enviado; evita estado visual incorrecto. |
| Datos GLPI del técnico agregaban tres filas al PDF | Se consolidaron en una fila | 1 y 2 activos permanecen en una página | Texto largo puede envolver; queda cubierto por MultiPage. |
| Firmas pequeñas y próximas al nombre | Área 90→118 pt, padding 12, separación 10, línea, título/nombre/fecha separados | Cuatro PNG: 80×40, 900×450, 700×180, 220×760 | PDF aumenta respecto a firmas 1×1; mantiene `BoxFit.contain`. |

Medición PDF final con tres firmas distintas (una muestra por cardinalidad, mismo equipo):

| Activos | Tiempo | Bytes | Páginas | Objetos de imagen |
|---:|---:|---:|---:|---:|
| 1 | 359 ms | 54 040 | 1 | 6 |
| 2 | 104 ms | 42 297 | 1 | 6 |
| 7 | 102 ms | 50 952 | 2 | 6 |
| 100 | 173 ms | 50 776 | 6 | 6 |

Los seis objetos corresponden a imagen+canal alfa de las tres firmas. Todos los casos quedaron debajo de 5 s y no justifican isolate. La primera muestra incluye calentamiento de fuentes/codec.

La sincronización no recibió nuevos checkpoints, GETs ni mutaciones. La referencia live sigue siendo **5 067 / 5 601 / 8 498 ms (min/mediana/max)** de Fase 5. No se publica una nueva mediana Fase 6 porque no había `tool/.glpi-e2e.local.json` ni variables `GLPI_E2E_*`; inventar una cifra violaría la política de medición. La UAT ampliada quedó preparada para repetir sync/recovery y catálogos cuando se suministren secretos locales.

Regresión Fase 6: `dart analyze` 0 errores/0 warnings (15 infos preexistentes), 55 pruebas aprobadas + 2 live omitidas, cobertura 19.00%, y `flutter build web --release` aprobado en 120.9 s con dry-run Wasm. Los 11 tests de sincronización/recovery permanecen verdes; no hay evidencia de regresión respecto a la mediana live 5.601 s, pero tampoco una nueva medición live que permita afirmar mejora adicional.
