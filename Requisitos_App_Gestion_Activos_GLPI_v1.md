# Requisitos de la App de Gestión de Activos, Usuarios y Resguardos (Integración con GLPI)

## 1. Alcance

Aplicación móvil/web que utiliza **GLPI como backend principal** mediante su **API REST**, para gestionar activos, usuarios y resguardos (actas de entrega/responsabilidad de equipos), incluyendo generación de PDF, firma digital, envío por correo, trabajo sin conexión y captura de códigos de barras/QR.

---

## 2. Requisitos Funcionales (RF)

### 2.1 Conexión y Autenticación con GLPI

| ID | Requisito |
|----|-----------|
| RF-01 | La app debe conectarse al backend mediante la API REST de GLPI (`/apirest.php`), usando `App-Token` y `Session-Token`. |
| RF-02 | El inicio de sesión debe usar las credenciales del usuario registradas en GLPI (usuario/contraseña), obteniendo un `session_token` mediante `initSession`. |
| RF-03 | Debe soportar autenticación alternativa si GLPI está configurado con LDAP/AD, SSO o token de usuario (`user_token`), según la infraestructura del cliente. |
| RF-04 | La app debe manejar expiración de sesión (`killSession`) y renovación automática de token cuando sea necesario. |
| RF-05 | Debe respetar los perfiles y permisos definidos en GLPI (entidad, perfil, restricciones de acceso) — un usuario solo ve lo que su rol en GLPI le permite. |
| RF-06 | Registrar en la app el último inicio de sesión y permitir cierre de sesión manual. |

### 2.2 Gestión de Usuarios

| ID | Requisito |
|----|-----------|
| RF-07 | Consultar, listar y visualizar el detalle de usuarios registrados en GLPI (nombre, entidad, ubicación, correo, teléfono, perfil). |
| RF-08 | Buscar usuarios por nombre, correo, entidad o ubicación. |
| RF-09 | Asociar un usuario como "responsable" al momento de generar un resguardo. |
| RF-10 | (Opcional, según permisos) Crear o editar usuarios básicos directamente desde la app, replicando la operación vía API a GLPI. |
| RF-11 | Mostrar el historial de resguardos asociados a un usuario. |
| RF-11b | Toda alta, edición o baja de un usuario realizada desde la app debe quedar **registrada en la bitácora (historial) de GLPI** del propio registro de usuario, identificando qué usuario de la app/técnico realizó el cambio y cuándo. |

### 2.3 Gestión de Activos

| ID | Requisito |
|----|-----------|
| RF-12 | Consultar el inventario de activos de GLPI (computadoras, monitores, impresoras, teléfonos, periféricos, etc.) vía API. |
| RF-13 | Ver el detalle de cada activo: número de inventario, número de serie, modelo, marca, estado, ubicación, usuario asignado, entidad. |
| RF-14 | Buscar activos por nombre, número de serie, código de inventario, categoría o ubicación. |
| RF-15 | Filtrar activos por tipo, estado (disponible, asignado, en reparación, dado de baja) y ubicación. |
| RF-16 | Actualizar el estado o ubicación de un activo desde la app, reflejando el cambio en GLPI. |
| RF-17 | Visualizar el historial de asignaciones/resguardos de un activo específico. |
| RF-17b | Todo cambio de estado, ubicación o asignación de un activo realizado desde la app debe **registrarse en la bitácora (historial) del activo en GLPI**, de forma equivalente a como si se hubiera hecho desde la interfaz web de GLPI. |

### 2.4 Gestión de Resguardos

| ID | Requisito |
|----|-----------|
| RF-18 | Crear un resguardo digital seleccionando: usuario responsable, uno o varios activos, ubicación, fecha, y observaciones. |
| RF-19 | Generar automáticamente un **folio o número de resguardo** único. |
| RF-20 | Generar el documento del resguardo en **formato PDF**, con plantilla institucional (logo, datos del usuario, listado de activos, condiciones de uso/responsabilidad). |
| RF-21 | Incluir en el PDF las **firmas digitales** del responsable del activo y del técnico de TI. |
| RF-22 | Consultar en GLPI (vía API) el usuario y datos del técnico de TI que valida/entrega el equipo, para insertarlo automáticamente en el resguardo. |
| RF-23 | Permitir **firma en pantalla** (trazo táctil) o firma digital certificada (según disponibilidad de infraestructura de firma electrónica). |
| RF-24 | Enviar el resguardo generado **por correo electrónico** al usuario responsable (y copia opcional a TI), usando la infraestructura de correo de GLPI o un servicio SMTP configurado. |
| RF-25 | **Subir el PDF del resguardo como documento adjunto en GLPI**, vinculado a la ficha del activo y/o del usuario correspondiente (uso del módulo *Documentos* de GLPI vía API). |
| RF-26 | Permitir consultar, descargar y reenviar resguardos previamente generados. |
| RF-27 | Permitir la edición o anulación de un resguardo (con bitácora de motivo y usuario que anula), sujeto a permisos. |
| RF-28 | Soportar resguardos con **múltiples activos** en un mismo documento. |
| RF-28b | **Toda creación, modificación, anulación o reenvío de un resguardo debe quedar registrada en la bitácora nativa de GLPI** (historial/log del item, no solo en una bitácora propia de la app), de manera que sea trazable desde la ficha del activo y del usuario en GLPI. |

### 2.5 Modo Offline (Resguardos Manuales)

| ID | Requisito |
|----|-----------|
| RF-29 | Permitir la creación de resguardos sin conexión a internet, almacenando localmente los datos capturados (usuario, activos escaneados/manuales, firmas). |
| RF-30 | Sincronizar automáticamente los resguardos pendientes con GLPI cuando se recupere la conexión. |
| RF-31 | Mostrar indicador visual de resguardos "pendientes de sincronizar" y su estado (sincronizado/error/pendiente). |
| RF-32 | Permitir captura manual de datos de activo/usuario cuando no se pueda consultar el catálogo de GLPI por falta de conexión (con validación posterior contra GLPI al sincronizar). |
| RF-33 | Resolver conflictos de sincronización (p. ej. activo ya resguardado por otro usuario) notificando al usuario para su corrección. |
| RF-33b | Las acciones realizadas offline y sincronizadas posteriormente también deben **quedar registradas en la bitácora de GLPI**, indicando la fecha/hora real en que se realizó la acción en campo (no solo la fecha de sincronización) y el usuario/técnico responsable. |

### 2.6 Uso de Catálogos GLPI

| ID | Requisito |
|----|-----------|
| RF-34 | Consumir catálogos maestros de GLPI: tipos de activos, marcas, modelos, ubicaciones, entidades, estados, fabricantes. |
| RF-35 | Mantener una copia local (caché) de catálogos para su uso en modo offline. |
| RF-36 | Actualizar la caché de catálogos de forma periódica o manual (botón "sincronizar catálogos"). |

### 2.7 Escaneo de Código de Barras / QR

| ID | Requisito |
|----|-----------|
| RF-37 | Usar la cámara del dispositivo para escanear código de barras o QR de un activo y localizarlo automáticamente en GLPI. |
| RF-38 | Si el activo escaneado no existe en GLPI, permitir registrar el dato manualmente y marcarlo para validación posterior. |
| RF-39 | Soportar escaneo múltiple y consecutivo para agregar varios activos a un mismo resguardo. |
| RF-40 | Permitir generar/imprimir código QR para activos que no cuenten con etiqueta (opcional). |

### 2.8 Búsquedas

| ID | Requisito |
|----|-----------|
| RF-41 | Motor de búsqueda unificado de activos y usuarios con filtros combinados. |
| RF-42 | Búsqueda por escaneo (código de barras/QR) como método alterno de búsqueda. |
| RF-43 | Historial de búsquedas recientes. |

---

## 3. Requisitos No Funcionales (RNF)

| ID | Categoría | Requisito |
|----|-----------|-----------|
| RNF-01 | **Seguridad** | Toda comunicación con la API de GLPI debe usar HTTPS/TLS. |
| RNF-02 | **Seguridad** | Los tokens de sesión y credenciales no deben almacenarse en texto plano; usar almacenamiento seguro del sistema (Keychain/Keystore). |
| RNF-03 | **Seguridad** | Las firmas digitales deben quedar asociadas de forma íntegra al PDF (evitar manipulación posterior, p. ej. mediante hash o firma electrónica certificada). |
| RNF-04 | **Seguridad** | Control de acceso basado en los perfiles/permisos ya definidos en GLPI (no duplicar lógica de permisos). |
| RNF-05 | **Disponibilidad** | La app debe funcionar en modo degradado (offline) cuando no haya conexión con el servidor GLPI. |
| RNF-06 | **Rendimiento** | Las búsquedas y listados deben responder en menos de 2-3 segundos en condiciones normales de red. |
| RNF-07 | **Rendimiento** | La generación del PDF de resguardo no debe tardar más de 5 segundos. |
| RNF-08 | **Usabilidad** | Interfaz simple, orientada a operación en campo (pocos clics para escanear, firmar y generar resguardo). |
| RNF-09 | **Compatibilidad** | Debe funcionar en Android e iOS (o como app web responsiva, según decisión de plataforma) y con distintas versiones soportadas de GLPI (indicar versión mínima, p. ej. GLPI ≥ 10.x). |
| RNF-10 | **Escalabilidad** | Debe soportar el volumen de activos/usuarios de la organización sin degradar el rendimiento (paginación en consultas a la API). |
| RNF-11 | **Mantenibilidad** | El código debe estar modularizado (capa de API GLPI, capa de datos local/offline, capa de UI) para facilitar actualizaciones ante cambios en la API de GLPI. |
| RNF-12 | **Portabilidad de datos** | El almacenamiento local (offline) debe usar una estructura de datos exportable/reconciliable con el modelo de datos de GLPI. |
| RNF-13 | **Confiabilidad** | Los resguardos generados offline no deben perderse ante cierre inesperado de la app (persistencia local garantizada antes de sincronizar). |
| RNF-14 | **Auditoría** | Todas las modificaciones realizadas desde la app (usuarios, activos, resguardos) deben ser **auditables y quedar registradas en la bitácora nativa de GLPI** (Log/Historial de GLPI), no únicamente en un log propio de la app. Esto garantiza que la app **no introduzca una fuente de auditoría paralela o inconsistente** respecto a lo que ya usa la organización en GLPI. |
| RNF-14b | **Auditoría** | Cada registro de bitácora generado por la app en GLPI debe identificar claramente: usuario/técnico que ejecutó la acción, fecha/hora real de la acción, tipo de acción (alta/edición/baja/anulación) y el ítem afectado (activo, usuario o resguardo), para permitir trazabilidad completa ante una revisión o auditoría interna. |
| RNF-14c | **Integridad de auditoría** | El registro en bitácora no debe ser editable ni eliminable desde la app una vez creado; solo debe ser consultable, preservando el principio de que la bitácora es evidencia de auditoría. |
| RNF-15 | **Cumplimiento legal** | La firma digital debe cumplir, en la medida de lo posible, con validez legal/normativa aplicable en la organización (firma electrónica simple vs. avanzada, según el país). |
| RNF-16 | **Interoperabilidad** | El envío de correo debe integrarse con el servicio de correo configurado en GLPI o un proveedor SMTP externo. |
| RNF-17 | **Localización** | Interfaz en español (y preparada para otros idiomas si se requiere). |
| RNF-18 | **Consumo de recursos** | Uso eficiente de batería y datos móviles, especialmente en escaneo de cámara y sincronización. |
| RNF-19 | **Recuperación ante fallos** | Reintentos automáticos y control de errores en llamadas a la API de GLPI (timeouts, caídas de red, tokens vencidos). |
| RNF-20 | **Documentación** | Debe existir documentación técnica de la integración con la API de GLPI (endpoints usados, autenticación, mapeo de campos). |

---

## 4. Consideraciones Técnicas Clave

- **API GLPI**: usar `apirest.php`, con `initSession`, `killSession`, `getItems`, `getItem`, `search`, `addItem`, `updateItem`, `Document` (para subir y vincular archivos), `Document_Item` (para vincular el PDF al activo/usuario).
- **Sincronización offline**: definir estrategia de cola de sincronización (queue) con reintentos y resolución de conflictos.
- **Firma digital**: definir si será firma manuscrita capturada en pantalla (imagen embebida en PDF) o firma electrónica con certificado — esto cambia significativamente el alcance legal y técnico.
- **Generación de PDF**: definir si se genera en el dispositivo (librería local) o en un servicio intermedio/backend propio antes de subir a GLPI.
- **Vinculación en GLPI**: confirmar si el PDF se sube como documento genérico o vinculado también a un ticket/proceso de GLPI (según flujo institucional).
- **Bitácora/Auditoría en GLPI**: GLPI registra automáticamente en su historial (`Log`) los cambios realizados sobre un ítem **cuando estos se hacen a través de su propia API/aplicación con `updateItem`, `addItem`, `deleteItem`**, siempre que el "Historial" esté habilitado para esa entidad/tipo de ítem en la configuración de GLPI. Por lo tanto:
  - Se debe verificar que las operaciones de la app **usen los mismos endpoints estándar de la API de GLPI** (no accesos directos a base de datos) para que el log se genere de forma nativa.
  - Se debe confirmar en la configuración de GLPI (Configuración > General > Historial) que el registro de historial esté activado para los tipos de ítem usados (Computer, User, Document, etc.).
  - Si se requiere un nivel de detalle no cubierto por el log nativo (p. ej. "resguardo enviado por correo" o "resguardo firmado"), se puede usar el itemtype `Log` de GLPI, o registrar una nota/comentario (`ITILFollowup` o campo de notas) asociado al ítem para dejar constancia explícita, ya que no todas las acciones de negocio de la app tienen un equivalente directo en el historial estándar de GLPI.

---

## 5. Recomendación de siguiente paso

Antes de iniciar desarrollo, se sugiere validar con el equipo de TI:
1. Versión de GLPI instalada y plugins disponibles (p. ej. si existe un plugin de firma digital o de resguardos ya en GLPI).
2. Política de seguridad para tokens de API y usuarios de servicio.
3. Definición formal de si la firma será manuscrita o con validez legal certificada.
