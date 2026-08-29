# Diseño técnico del BFF/plugin de resguardos

Fecha de diseño: 2026-08-16  
Estado: diseño aprobado para revisión; **no implementado**

## 1. Decisión arquitectónica

Un BFF que únicamente encadene llamadas a la Legacy REST API no puede hacer atómicos `Ticket`, `Ticket_User`, `Item_Ticket`, cambios de owner, `Document` y `Document_Item`. Por ello, la solución objetivo tiene dos piezas:

1. **BFF de confianza**: autenticación, autorización, contrato HTTP, `Idempotency-Key`, folio único, almacenamiento de respuestas, outbox y consultas agregadas.
2. **Plugin/servicio transaccional dentro de GLPI**: bloquea y valida activos, ejecuta las mutaciones con las APIs de dominio de GLPI y genera el historial nativo dentro de una transacción de base de datos.

Si se implementa solo el BFF sin plugin, se obtiene idempotencia global del comando y una saga recuperable, pero no atomicidad ACID de los efectos GLPI. Esa variante no cierra RF-18/RNF-13 en su alcance fuerte.

### Frontera de confianza

- Flutter usa únicamente `Authorization: Bearer <token BFF>` de vida corta. El token no contiene App-Token, User-Token ni credenciales SMTP.
- App-Token, credencial técnica GLPI, clave SMTP y claves de firma se almacenan en un secret manager del servidor.
- La identidad humana se autentica contra el IdP corporativo o contra GLPI desde el servidor. El BFF conserva el actor GLPI efectivo; nunca sustituye silenciosamente al usuario por una cuenta técnica en la auditoría.
- El plugin solo acepta llamadas autenticadas del BFF por mTLS y audiencia interna; no se publica a dispositivos.
- PDF y metadatos se cifran en tránsito y en reposo. Logs y trazas solo contienen UUID, folio, IDs, resultado, duración y rutas saneadas.

## 2. Modelo autoritativo mínimo

| Tabla | Claves y restricciones | Propósito |
|---|---|---|
| `receipt_commits` | PK `id`; UNIQUE `(tenant_id, local_uuid)`; UNIQUE `(tenant_id, idempotency_key)`; UNIQUE `(tenant_id, folio)` | Reserva idempotencia/folio y conserva request hash, estado y respuesta estable. |
| `receipt_assets` | UNIQUE `(receipt_id, itemtype, glpi_item_id)` | Owner/version esperados y resultado por activo. |
| `receipt_documents` | UNIQUE `receipt_id`; UNIQUE `(tenant_id, sha256)` opcional según política | PDF, tamaño, hash, GLPI Document ID y estado de staging. |
| `outbox_events` | UNIQUE `(receipt_id, event_type, logical_key)` | Entrega asíncrona durable. |
| `email_deliveries` | UNIQUE `(receipt_id, recipient_set_hash, template_version)` | Estado observable de correo y `Message-ID` determinista. |
| `audit_events` | PK monotónica; sin UPDATE/DELETE para rol de aplicación | Evento de negocio inmutable con actor, captura y sincronización. |

`request_hash` es SHA-256 de una representación JSON canónica más SHA-256 del PDF. Reusar una clave con un hash distinto devuelve `409 IDEMPOTENCY_KEY_REUSED`.

## 3. POST `/v1/receipts/commit`

### Request

`Content-Type: multipart/form-data`

Headers obligatorios:

```http
Authorization: Bearer <access-token>
Idempotency-Key: 4fd83c5e-7e80-4f80-814b-88dc01429931
X-Correlation-ID: <uuid opcional>
```

Partes:

- `receipt`: JSON UTF-8.
- `pdf`: `application/pdf`, máximo configurable, recomendado 20 MiB.

```json
{
  "schemaVersion": 1,
  "localUuid": "4fd83c5e-7e80-4f80-814b-88dc01429931",
  "folio": "RES-20260816-000123",
  "capturedAt": "2026-08-16T18:42:10.123-06:00",
  "requester": {
    "glpiUserId": 19
  },
  "entityId": 4,
  "movementType": "ASSIGNMENT",
  "loanType": "INTERNAL",
  "locationId": 5,
  "returnDate": null,
  "observations": "Entrega UAT",
  "assets": [
    {
      "itemtype": "Computer",
      "glpiItemId": 300,
      "expectedOwnerId": 0,
      "expectedVersion": "2026-08-16T17:10:02Z"
    }
  ],
  "pdf": {
    "filename": "RES-20260816-000123.pdf",
    "sha256": "<64 hex>",
    "size": 17790
  },
  "signatures": [
    {"role": "RESPONSIBLE", "sha256": "<64 hex>"},
    {"role": "PREPARED_BY", "sha256": "<64 hex>"},
    {"role": "APPROVED_BY", "sha256": "<64 hex>"}
  ]
}
```

Reglas:

- `Idempotency-Key` debe ser UUID y coincidir con `localUuid` en v1.
- El actor se toma del token, no del body.
- `folio`, `localUuid`, requester, entidad, activos y hashes son inmutables después del commit.
- El PDF recibido debe iniciar con firma PDF válida, coincidir en tamaño/hash y conservarse primero en staging fuera del nombre final.
- Máximo inicial: 100 activos por comando. Un límite distinto requiere prueba de volumen.

### Secuencia transaccional

1. El BFF inicia transacción local, inserta/reserva `idempotency_key`, `local_uuid` y `folio`. Si ya existe el mismo hash, devuelve la respuesta almacenada o el estado en curso.
2. Autoriza actor, perfil y entidad contra GLPI. Un perfil fuera de entidad termina en `403` antes de staging.
3. Guarda PDF en staging, verifica SHA-256/tamaño y registra limpieza compensatoria.
4. Llama al executor interno del plugin con mTLS, correlation ID y request hash.
5. El plugin inicia una transacción GLPI y bloquea en orden estable `(itemtype, id)` todos los activos (`SELECT ... FOR UPDATE` mediante mecanismo soportado).
6. Revalida entidad, derechos, owner y `date_mod`/versión. Owner o versión distintos producen conflicto y **cero mutaciones**.
7. Reserva/valida folio y UUID en tabla plugin con UNIQUE.
8. Crea `Ticket`, `Ticket_User`, todos los `Item_Ticket`, actualiza owners mediante compare-and-set, crea `Document` y todos los `Document_Item`.
9. Cada mutación usa APIs de dominio GLPI que disparen su Log nativo. El plugin agrega un evento de negocio único con actor, `capturedAt`, `syncedAt`, UUID, folio, acción e IDs.
10. Confirma transacción GLPI. Ante cualquier error previo, rollback completo.
11. El BFF promueve el PDF de staging a almacenamiento final de forma atómica, guarda IDs/response y confirma su transacción. Un reconciliador resuelve el caso excepcional “GLPI confirmado/respuesta BFF perdida” leyendo la reserva UUID del plugin.

No se permite paralelizar updates sobre el mismo activo/documento. Los locks se toman siempre en orden estable para reducir deadlocks.

### Response creada/replay

`201 Created` en la primera confirmación; `200 OK` en replay confirmado. Ambos devuelven el mismo cuerpo funcional:

```json
{
  "receiptId": "01J5...ULID",
  "localUuid": "4fd83c5e-7e80-4f80-814b-88dc01429931",
  "folio": "RES-20260816-000123",
  "status": "COMMITTED",
  "version": 1,
  "glpi": {
    "ticketId": 163,
    "documentId": 6,
    "requesterLinkId": 91,
    "assetLinks": [
      {"itemtype": "Computer", "itemId": 300, "itemTicketId": 201}
    ],
    "documentTargets": [
      {"itemtype": "Ticket", "itemId": 163},
      {"itemtype": "User", "itemId": 19},
      {"itemtype": "Computer", "itemId": 300}
    ]
  },
  "pdf": {"sha256": "<64 hex>", "size": 17790},
  "committedAt": "2026-08-17T00:42:16.100Z",
  "replayed": false
}
```

Si el trabajo continúa tras un timeout interno, responde `202 Accepted`, `status: PROCESSING` y `Location: /v1/receipts/{receiptId}`. Un retry con la misma clave no crea otro trabajo.

### Errores

| HTTP | Código | Semántica/retry |
|---:|---|---|
| 400 | `INVALID_REQUEST` | Contrato inválido; no retry sin corregir. |
| 401 | `UNAUTHENTICATED` | Renovar sesión BFF. |
| 403 | `FORBIDDEN` / `ENTITY_FORBIDDEN` | Perfil/entidad sin derecho; no mutación. |
| 409 | `IDEMPOTENCY_KEY_REUSED` | Misma clave, payload distinto. |
| 409 | `FOLIO_CONFLICT` | Folio ya reservado por otro UUID. |
| 409 | `ASSET_CONFLICT` | Owner/version cambió; incluye conflictos actuales sin datos sensibles. |
| 412 | `PRECONDITION_FAILED` | Falta owner/version esperados requeridos. |
| 413 | `PDF_TOO_LARGE` | Supera límite. |
| 415 | `UNSUPPORTED_MEDIA_TYPE` | No es multipart/PDF. |
| 422 | `HASH_MISMATCH` / `INVALID_PDF` | Integridad inválida. |
| 429 | `RATE_LIMITED` | Retry después de `Retry-After`. |
| 500 | `COMMIT_FAILED` | Rollback confirmado; retry con misma key. |
| 503/504 | `DEPENDENCY_UNAVAILABLE` / `OUTCOME_UNKNOWN` | Retry obligatorio con misma key; nunca generar otra. |

Los errores incluyen `code`, `message` seguro, `correlationId`, `retryable` y `conflicts[]` cuando corresponda. Nunca incluyen headers, tokens, SQL, rutas físicas o payload completo.

## 4. POST `/v1/receipts/{id}/send-email`

No envía SMTP en la petición. Crea de forma transaccional una orden outbox idempotente.

```http
Authorization: Bearer <access-token>
Idempotency-Key: <uuid de la orden de correo>
Content-Type: application/json
```

```json
{
  "templateVersion": "receipt-v1",
  "to": ["responsable@example.test"],
  "cc": ["ti@example.test"],
  "locale": "es-MX"
}
```

El servidor obtiene el PDF confirmado y verifica nuevamente SHA-256; Flutter no reenvía bytes. Destinatarios se normalizan, ordenan y hashean. La clave lógica UNIQUE es `(receipt_id, recipient_set_hash, template_version)`.

Response `202 Accepted` (o `200` en replay):

```json
{
  "deliveryId": "01J5...MAIL",
  "receiptId": "01J5...ULID",
  "status": "QUEUED",
  "attempts": 0,
  "nextAttemptAt": "2026-08-17T00:43:00Z",
  "statusUrl": "/v1/receipts/01J5...ULID/email-deliveries/01J5...MAIL"
}
```

El worker reclama filas con lease/`SKIP LOCKED`, usa backoff con jitter y estados `QUEUED`, `SENDING`, `RETRY_WAIT`, `SENT`, `DEAD_LETTER`. `Message-ID` es determinista por `deliveryId`. “Exactly-once lógico” significa una orden/evento auditable; SMTP no garantiza ausencia física absoluta de duplicados si el servidor acepta el mensaje y se pierde el ACK. Si el proveedor ofrece idempotency key, se usa la misma clave.

`GET /v1/receipts/{id}/email-deliveries/{deliveryId}` devuelve estado, intentos, timestamps y error saneado. Reencolar un `DEAD_LETTER` exige permiso y nueva acción auditable; no modifica el evento anterior.

Errores específicos: `404 RECEIPT_NOT_FOUND`, `409 RECEIPT_NOT_COMMITTED`, `409 DELIVERY_ALREADY_SENT`, `422 RECIPIENT_INVALID`, `422 PDF_INTEGRITY_FAILED`.

## 5. GET `/v1/receipts`

Endpoint agregado que elimina `Ticket → Item_Ticket` N+1.

Query permitida:

```text
requesterUserId=19
assetItemtype=Computer
assetItemId=300
status=ACTIVE|CANCELLED
createdFrom=<RFC3339>
createdTo=<RFC3339>
cursor=<opaque>
limit=20  (máximo 100)
```

Debe existir al menos una perspectiva (`requesterUserId` o par asset) salvo permiso administrativo explícito. Response:

```json
{
  "items": [
    {
      "receiptId": "01J5...ULID",
      "folio": "RES-20260816-000123",
      "status": "ACTIVE",
      "capturedAt": "2026-08-16T18:42:10-06:00",
      "requester": {"id": 19, "displayName": "Usuario UAT"},
      "technician": {"id": 14, "displayName": "Tecnico UAT"},
      "assets": [
        {"itemtype": "Computer", "id": 300, "name": "PC UAT", "serial": "SER", "inventoryNumber": "INV"}
      ],
      "document": {"id": 6, "sha256": "<64 hex>", "downloadUrl": "/v1/receipts/01J5...ULID/pdf"},
      "glpiTicketId": 163,
      "version": 1
    }
  ],
  "nextCursor": null
}
```

El agregado se resuelve server-side con joins/proyección acotada o una proyección actualizada por eventos. No ejecuta una colección child por Ticket. Cursor incluye orden estable `(captured_at DESC, receipt_id DESC)` y va firmado para impedir manipulación.

## 6. Concurrencia, recuperación y auditoría

- Dos commits con el mismo UUID/key convergen a una respuesta. Mismo folio con UUID distinto: `409`.
- Dos commits sobre el mismo activo: locks + compare-and-set permiten uno; el otro recibe conflicto sin sobrescritura.
- Deadlock: rollback y retry interno acotado; si persiste, `503` con la misma idempotency key.
- Timeout de cliente no implica fallo. Flutter consulta/reintenta la misma key.
- Auditoría append-only registra `RECEIPT_COMMITTED`, `RECEIPT_CANCELLED`, `EMAIL_QUEUED`, `EMAIL_SENT`, `EMAIL_FAILED`, actor, `capturedAt`, `occurredAt`, correlation, UUID/folio e IDs GLPI.
- El rol del BFF no tiene `UPDATE/DELETE` sobre `audit_events`; retención y acceso se definen con Legal/Seguridad.
- El Log nativo GLPI y el evento de negocio se enlazan por UUID/folio. No se intenta escribir directamente en `glpi_logs` saltando APIs soportadas.

## 7. Autorización

Cada request revalida perfil, entidad y derechos actuales; el token corto solo identifica la sesión. Matriz mínima:

| Acción | Derecho requerido |
|---|---|
| Commit | leer requester; leer/actualizar activos; crear Ticket/Document en entidad; acción plugin `receipt.commit`. |
| Enviar correo | leer resguardo/documento; acción `receipt.email`. |
| Historial usuario | leer User y resguardos de la entidad. |
| Historial activo | leer itemtype/activo y resguardos de la entidad. |
| Anular/reencolar | derechos separados `receipt.cancel` / `receipt.email.retry`. |

El BFF devuelve `403` y registra intento denegado sin revelar la existencia de objetos fuera de entidad (`404` puede usarse para evitar enumeración).

## 8. Relación con el cliente Flutter

- Drift conserva el job, PDF, firmas, UUID y checkpoints hasta recibir `COMMITTED`.
- El fast path se reduce a un `POST commit`; recovery repite el mismo request/key o consulta el recurso.
- El cliente conserva validación local y UX offline, pero BFF/plugin es autoridad de folio, owner y resultado.
- Tras migración completa, App-Token/User-Token/SMTP desaparecen de configuración y almacenamiento Flutter. Una migración elimina secretos existentes después de confirmar sesión BFF.
- La integración Legacy actual se mantiene detrás de una feature flag durante UAT; no se elimina hasta aprobar equivalencia y recuperación.

## 9. Pruebas de aceptación antes de implementar/migrar

1. Dos requests concurrentes idénticos: un Ticket/Document y misma respuesta.
2. Misma key con PDF/payload distinto: `409`, cero efecto adicional.
3. Dos UUID con mismo folio: uno confirma y otro `409`.
4. Carrera por owner/version: solo un commit; el perdedor no pisa owner.
5. Fallo en cada paso GLPI: rollback completo y staging limpio/reconciliable.
6. Respuesta perdida después de commit: retry devuelve IDs originales.
7. Outbox: reinicio del worker, timeout SMTP y ACK perdido conservan una orden lógica y auditoría.
8. Historial de usuario/activo con volumen: una consulta agregada paginada, sin N+1.
9. Perfil limitado/entidad hija: permitido y denegado según matriz.
10. PDF descargado: bytes y SHA-256 idénticos al commit.

## 10. Decisiones pendientes antes de implementación

- IdP/autenticación BFF y vida de tokens.
- Política legal de firma simple vs. avanzada, sello de tiempo y retención.
- Storage de PDF, antivirus/CDR y tamaño máximo.
- Plugin GLPI 11.0.x y política soportada para eventos nativos.
- Proveedor SMTP, soporte de idempotencia y destinatarios/CC institucionales.
- RPO/RTO, HA, backups, observabilidad y residencia de datos.
