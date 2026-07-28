# Reporte técnico y funcional — InventoryFront

**Fecha del análisis:** 11 de julio de 2026  
**Proyecto revisado:** `inventoryfront`  
**Tecnología:** Flutter / Dart, Material 3, GLPI Legacy REST API  
**Versión declarada:** 1.0.0+1

## 1. Resumen ejecutivo

InventoryFront es una aplicación multiplataforma para administrar inventario TI y resguardos de activos sobre GLPI. La ruta vigente de la aplicación permite autenticarse contra GLPI, consultar y modificar inventario, administrar usuarios, crear y dar seguimiento a resguardos, capturar firmas, generar y compartir PDF, enviar correos SMTP, escanear QR, trabajar parcialmente sin conexión, consultar historial y cambiar configuración. Incluye además un videojuego tipo *survivor* como función oculta/recreativa.

La base funcional es amplia y el código muestra una integración real con GLPI, no solo pantallas demostrativas. Sin embargo, el sistema **no debe considerarse listo para producción en su estado actual**. El riesgo principal es crítico: contiene App Token, User Token, una cuenta y contraseña SMTP reales, además de una credencial administrativa bootstrap fija. Estos secretos también se guardan sin cifrado en `SharedPreferences`. Se recomienda rotarlos de inmediato, eliminarlos del historial Git y rediseñar la autenticación antes de cualquier despliegue.

La aplicación contiene aproximadamente **67 archivos Dart**. Conviven dos generaciones: la implementación vigente con prefijo `glpi_` y pantallas/servicios locales antiguos con datos simulados. El enrutador principal solo conecta la versión GLPI. Esta duplicidad aumenta mantenimiento, tamaño y riesgo de confusión.

## 2. Alcance y método

Se revisaron estructura, dependencias, rutas, modelos, pantallas, servicios, repositorios, configuración de plataformas, permisos, persistencia local, generación documental, correo, código QR, modo offline, juego, documentación, migración y pruebas. El análisis fue estático sobre el código disponible; no se contó con un servidor GLPI ni credenciales de prueba aisladas para ejecutar flujos extremo a extremo.

Se intentó ejecutar `flutter analyze`, pero el proceso quedó bloqueado sin emitir resultados y tuvo que finalizarse. Un intento inicial concurrente de análisis/pruebas presentó el mismo comportamiento. Por ello, este reporte no afirma que el proyecto compile limpiamente. La prueba existente fue inspeccionada, pero no pudo completarse mediante el runner en esta sesión.

## 3. Arquitectura observada

- **Presentación:** pantallas Flutter en `lib/screens`, widgets reutilizables y temas claro/oscuro.
- **Navegación:** rutas con nombre y `onGenerateRoute`; inicia en splash.
- **Estado:** singletons y `ValueNotifier`; no usa BLoC, Provider, Riverpod ni Redux.
- **Integración:** cliente HTTP propio para GLPI Legacy REST API.
- **Persistencia:** `SharedPreferences` para configuración, tokens, SMTP, preferencias, cola offline, caché completa de inventario y progreso del juego.
- **Documentos:** paquete `pdf`, fuentes de Google mediante `printing`, firma raster y documentos adjuntos a tickets GLPI.
- **Correo:** SMTP directo desde el dispositivo mediante `mailer`.
- **Plataformas preparadas:** Android, iOS, web, Windows, Linux y macOS; “preparada” no equivale a validada.

Flujo principal:

`Splash → carga de configuración → Login GLPI → sesión y permisos → Inicio → módulos GLPI`

## 4. Funciones disponibles

### 4.1 Inicio y sesión

- Splash animado y carga inicial de configuración.
- Login con URL del servidor, usuario y contraseña GLPI mediante Basic Auth para abrir sesión.
- Login alternativo por token de servicio.
- Descubrimiento de distintas variantes de URL de API GLPI.
- Persistencia de servidor, tokens, última cuenta y entidad activa.
- Cierre de sesión mediante `killSession` y regreso al login.
- Identificación de perfil, entidad, nombre de usuario y capacidades aproximadas.
- Cambio de entidad GLPI desde Configuración.

### 4.2 Tablero de inicio

- Accesos a Resguardos, Inventario, Usuarios, Historial y Configuración.
- Conteos/resumen obtenidos desde repositorios.
- Presentación adaptativa, fecha y datos de sesión.
- Acceso al juego Survivor desde el tablero.
- Confirmación antes de cerrar sesión.

### 4.3 Inventario

- Sincroniza hasta 6,000 registros por tipo, en paralelo, para 16 tipos GLPI: computadoras, monitores, impresoras, red, periféricos, teléfonos, software, licencias, racks, PDU, gabinetes, centros de datos, equipos pasivos, cables, consumibles y cartuchos.
- Caché local, orden por tipo/nombre y consulta rápida.
- Búsqueda, filtrado y ficha detallada del activo.
- Visualiza serie, número de inventario, estado, entidad, ubicación, fabricante, modelo, responsable y comentarios.
- Alta, edición y eliminación desde la interfaz; las mutaciones implementadas por el repositorio son específicamente sobre `Computer`.
- Catálogos auxiliares de ubicaciones, fabricantes, modelos y estados.
- Actualización local inmediata del responsable después de asignar/devolver.

**Limitación importante:** aunque se consultan 16 tipos, el editor CRUD crea/edita/elimina `Computer`; no hay CRUD equivalente plenamente tipado para todos los demás activos.

### 4.4 Usuarios

- Lista hasta 401 usuarios GLPI, ordenados por nombre.
- Búsqueda y visualización de login, perfil, puesto, número de empleado, entidad, estado, correo, teléfono y comentarios.
- Alta con login, nombre, apellidos, correo, teléfono, contraseña, número de empleado, puesto y comentarios.
- Edición de datos generales.
- Eliminación con confirmación.
- Catálogo de puestos (`UserTitle`).
- La UI condiciona acciones conforme a permisos de la sesión.

### 4.5 Resguardos

- Lista y búsqueda de resguardos representados como tickets GLPI.
- Reconoce un resguardo por título con `RES-` o contenido con `[RESGUARDO]`.
- Alta seleccionando empleado y uno o más activos no asignados.
- Campos: movimiento, préstamo, ubicación, departamento, puesto, sede, empresa, aprobación, fecha de devolución y observaciones.
- Evita seleccionar activos que ya tienen responsable.
- Selección por búsqueda o QR (serie/número de inventario).
- Genera código `RES-AAAAMMDD-HHMMSS`.
- Crea ticket, vínculos `Item_Ticket` y asigna el usuario como responsable de cada activo.
- Opción de firmar de inmediato o dejar “Firma pendiente”.
- Captura tres firmas: responsable, elaboró y aprobó.
- Estados funcionales: activo, firma pendiente y devuelto.
- Edición posterior de campos y estado.
- Devolución: desasigna activos y cierra/actualiza el resguardo.
- Eliminación de ticket.
- Carga posterior de un documento firmado y asociación al ticket.
- Escaneo QR para localizar un resguardo.
- Vista de detalle con información, activos y documentos adjuntos.

### 4.6 PDF, firma y documentos

- Generación de PDF con datos del empleado, activos, términos y tres cajas de firma.
- Inserción de firmas capturadas como imágenes.
- Inclusión de QR para buscar el resguardo en la aplicación.
- Compartir/imprimir PDF con `printing`.
- Guardado temporal del PDF para adjuntarlo por correo.
- Subida de PDF/documentos a GLPI y vínculo a `Ticket`.
- Consulta y apertura de documentos asociados desde el detalle.

**Dependencia operativa:** `PdfGoogleFonts` puede necesitar red para obtener fuentes la primera vez, según caché/plataforma. Esto debe verificarse en un entorno cerrado.

### 4.7 Correo SMTP

- Configura host, puerto, usuario, contraseña, remitente, STARTTLS y aceptación de certificado inválido.
- Envío de correo de prueba.
- Envío del PDF a destinatarios obligatorios, copias y opcionalmente al empleado.
- Reenvío desde el detalle del resguardo.
- SMTP directo desde cliente, sin backend intermediario.

### 4.8 Modo offline

- Activación manual del modo offline.
- Cola persistente de acciones `createResguardo`.
- Creación local de resguardo con ID temporal.
- Actualización inmediata del responsable en caché.
- Sincronización manual posterior: crea ticket, vínculos y actualiza responsables.
- Mantiene acciones fallidas en cola y muestra resumen de éxitos.
- Caché local de inventario para consulta.

**Alcance real:** no es un modo offline integral. La cola enumera actualización de responsable y sincronización de inventario, pero el sincronizador solo implementa explícitamente `createResguardo`. No hay resolución de conflictos, idempotencia, reintentos con backoff, transacciones ni documentos/firma offline sincronizados. Una falla parcial puede crear ticket o vínculos duplicados al reintentar.

### 4.9 Historial

- Consulta los primeros 100 registros `Log` de GLPI.
- Cruza IDs con usuarios para mostrar nombres.
- Filtra actividades relacionadas con User, Computer, Ticket, Item_Ticket, resguardos y computadoras.
- Orden descendente y pantalla de búsqueda/consulta.

### 4.10 Configuración y experiencia

- Tema claro, oscuro o del sistema.
- Configuración de servidor, App Token, User Token y entidad.
- Parámetros SMTP y prueba de correo.
- Activación de modo offline y sincronización manual.
- Opción para mostrar FPS y preferencia de alta frecuencia.
- UI Material 3, fondos animados, widgets propios y diseño adaptable.

### 4.11 Juego incluido

- Juego completo tipo arena survivor, no una pantalla de demostración.
- Movimiento táctil, autoataque, proyectiles, enemigos, élites, jefes, daño, experiencia, monedas, mejoras, torretas, orbitales, dash y habilidad.
- Personajes, mapas, modos, núcleos de poder y metaprogreso persistente.
- Música y efectos con `audioplayers` y recursos gráficos/sonoros locales.
- Estadísticas: mejor tiempo, bajas, partidas, monedas y personajes desbloqueados.
- Soporte de pantalla completa y controles móviles.

El juego ocupa cerca de 5,000 líneas solo en su pantalla principal y representa una proporción importante del código y de los activos empaquetados.

## 5. Integraciones y permisos

- GLPI Legacy REST API por HTTP/HTTPS.
- SMTP Gmail u otro servidor compatible.
- Cámara para QR (`CAMERA` en Android y descripción en iOS).
- Internet en Android.
- Selector de archivos, apertura de URL/documentos, impresión y compartición.
- Sistema de archivos temporal mediante `path_provider`.

El servidor predeterminado usa `http://localhost:8081`. En Android moderno, HTTP sin cifrar puede ser bloqueado si no se habilita explícitamente *cleartext traffic*; además, `localhost` desde un móvil apunta al propio teléfono, no a la computadora con GLPI.

## 6. Datos y modelo de negocio

Los resguardos no son una entidad propia: se codifican dentro de tickets GLPI mediante texto con etiquetas (`Codigo:`, `Usuario:`, etc.) y enlaces `Item_Ticket`. Esto facilita operar sin plugin GLPI, pero es frágil:

- cambiar etiquetas, idioma o saltos de línea puede romper el parser;
- observaciones multilínea pierden estructura al reconstruir campos;
- búsquedas y reportes dependen de texto libre;
- no hay validación de unicidad del código más allá del segundo del reloj;
- un ticket normal que coincida con las marcas puede clasificarse como resguardo;
- solo se consultan los primeros 151 tickets, por lo que resguardos antiguos pueden quedar fuera.

Conviene crear un esquema formal (plugin/campos adicionales de GLPI o backend propio) o al menos almacenar un bloque JSON versionado además del texto visible.

## 7. Seguridad y privacidad

### Crítico

1. **Secretos reales incluidos en el código:** App Token y User Token GLPI; correo y App Password SMTP. Deben asumirse comprometidos, rotarse y eliminarse del historial Git.
2. **Cuenta bootstrap fija:** `pipe` / `pipelong` está hardcodeada. El flujo usa un token de servicio para crear esa cuenta y después presenta la sesión como Super-Admin. Incluso si crear el usuario no le asigna realmente el perfil en GLPI, la app fuerza localmente todos los permisos. Este diseño rompe la separación de privilegios y genera una puerta administrativa predecible.
3. **Almacenamiento sin cifrar:** tokens, SMTP, caché, cola offline y datos de empleados se guardan en `SharedPreferences`, que no es un almacén seguro de secretos.

### Alto

4. SMTP sale directamente del cliente; cualquier usuario con acceso al dispositivo/paquete puede recuperar la cuenta. Debe moverse a un backend.
5. El servidor por defecto es HTTP, exponiendo credenciales, tokens y datos si se usa fuera de un entorno aislado.
6. La opción `ignoreBadCertificate` permite degradar la seguridad TLS.
7. La caché puede contener nombres, correos, asignaciones y metadatos corporativos sin cifrado ni borrado al cerrar sesión.
8. No se observa bloqueo por intentos, expiración local, biometría, PIN de aplicación ni protección de sesión en segundo plano.

### Medio

9. Los permisos de UI se deducen de derechos parciales (`computer` y `ticket`) y del nombre de perfil; deben validarse siempre en servidor.
10. Errores y contenido remoto podrían mostrarse sin una política uniforme de sanitización/telemetría.
11. Destinatarios de correo están hardcodeados, incluyendo una dirección personal, y existen direcciones placeholder corporativas.

## 8. Calidad, confiabilidad y mantenibilidad

### Aspectos favorables

- Separación razonable entre pantallas, modelos, repositorios y servicios.
- Modelos tolerantes a variaciones de respuesta GLPI.
- Caché y paginación por tipo para inventarios grandes.
- Confirmaciones antes de operaciones destructivas.
- Manejo de permisos funcionales en UI.
- Reutilización de widgets y temas.
- Flujo documental bastante completo.

### Deuda y riesgos

- Solo hay **una prueba widget superficial** que verifica dos textos del splash.
- No hay pruebas unitarias de parsers, permisos, cola offline, PDF, correo ni API; tampoco pruebas de integración/end-to-end.
- El análisis estático no pudo concluir en esta revisión; no se confirmó compilación limpia.
- Hay archivos modificados y no rastreados en el árbol de trabajo; el estado analizado no corresponde necesariamente a un commit reproducible.
- Pantallas antiguas sin prefijo GLPI contienen datos simulados y servicios CRUD ficticios; no están en rutas activas.
- `glpi_sync_screen.dart` tampoco está conectado al enrutador vigente.
- Captura silenciosa de excepciones en varios puntos reduce visibilidad de fallos.
- Algunas consultas tienen límites fijos: usuarios 401, tickets 151, logs 100, catálogos 301.
- La carga de resguardos dispara una consulta de hijos por ticket en paralelo (patrón N+1), con riesgo de saturar GLPI.
- Creación y devolución ejecutan varias mutaciones sin transacción/compensación; un error intermedio deja estado parcial.
- La caché de inventario reemplaza todo con los resultados obtenidos, aun si algunos tipos fallan, pudiendo perder temporalmente datos cacheados útiles.
- Un `ValueNotifier<int>` se reasigna al mismo total para notificar cambios de responsable; si el valor no cambia, normalmente no notificará listeners.
- La función “alta frecuencia” persiste una preferencia, pero no se observa que cambie realmente la tasa de refresco del dispositivo.
- Textos y documentación muestran problemas de codificación mojibake en varios archivos.
- Nombre, descripción y branding del paquete siguen siendo genéricos (`inventoryfront`, “A new Flutter project”).

## 9. Estado por plataforma

| Plataforma | Evaluación del código |
|---|---|
| Android | Configurada con cámara e internet. Requiere resolver HTTP local/cleartext y validar almacenamiento/compartición. |
| iOS | Incluye texto de uso de cámara. No se encontró evidencia de pruebas reales ni endurecimiento de red. |
| Web | Estructura presente, pero SMTP directo, `dart:io`, selector/archivos y descarga/apertura deben validarse; no puede asumirse paridad. |
| Windows | Runner y plugins generados presentes. Requiere toolchain C++ y pruebas de QR/cámara/correo/documentos. |
| Linux/macOS | Scaffolding y plugins presentes, sin evidencia de certificación funcional. |

La afirmación documental “Web y Android funcionales” no fue comprobada de extremo a extremo en este análisis.

## 10. Migración incluida

Existe una herramienta PowerShell en `tool/migration` para migrar “Gestión TI” hacia GLPI, con README y estado de migración. Es una utilidad administrativa separada de la app Flutter. Debe probarse sobre respaldo, revisar idempotencia y proteger credenciales antes de usarla en producción.

## 11. Prioridades recomendadas

### P0 — antes de cualquier uso real

1. Rotar todos los tokens GLPI y la App Password SMTP expuestos.
2. Eliminar secretos del código y del historial Git; añadir escaneo automático de secretos.
3. Eliminar por completo el usuario bootstrap fijo y no forzar permisos localmente.
4. Exigir HTTPS con certificado válido.
5. Mover SMTP a un servicio backend y usar autenticación/autorización por usuario.
6. Usar almacenamiento seguro nativo para cualquier token inevitable y limpiar datos al cerrar sesión.

### P1 — estabilidad de negocio

7. Hacer transaccional/idempotente la creación y devolución de resguardos.
8. Rediseñar offline con estado por paso, claves idempotentes, adjuntos, reintentos y conflictos.
9. Formalizar el modelo de resguardo; evitar depender exclusivamente de texto de ticket.
10. Implementar paginación completa y limitar concurrencia de consultas N+1.
11. Conservar caché anterior por tipo cuando una sincronización parcial falla.
12. Agregar pruebas unitarias, integración con GLPI de staging y pruebas end-to-end.

### P2 — mantenimiento y producto

13. Retirar o archivar pantallas/servicios legacy y la pantalla sync desconectada.
14. Decidir si el juego pertenece al producto; si no, extraerlo para reducir superficie y tamaño.
15. Corregir codificación UTF-8, textos, branding, paquetes e iconos.
16. Añadir logging estructurado, reporte de errores y métricas sin datos sensibles.
17. Crear matriz certificada por plataforma y un pipeline CI con formato, análisis, pruebas y builds.

## 12. Plan de pruebas mínimo

- Login válido/inválido, token expirado, URL incorrecta, cambio de entidad y cierre.
- Matriz de perfiles GLPI: lectura, técnico, administrador y usuario sin permisos.
- Inventario de más de 6,000 activos por tipo, timeouts y fallo de un tipo.
- Alta/edición/borrado de computadora y rechazo del servidor.
- Resguardo de uno/múltiples activos; error después de crear ticket y antes de asignar todos.
- Firma cancelada, PDF con y sin firma, caracteres acentuados y múltiples páginas.
- Subida/apertura de documentos y reenvío de correo.
- Devolución parcial/fallida y repetición de la operación.
- Offline: cierre forzado, reinicio, reintento, duplicación, conflicto de responsable y adjuntos.
- QR válido, inválido, duplicado, cámara denegada y web sin cámara.
- Persistencia y borrado de datos al cerrar sesión.
- Android, web y Windows como mínimo; iOS/macOS/Linux según alcance comercial.

## 13. Conclusión

InventoryFront ya implementa gran parte del flujo operativo de resguardos TI y tiene valor como prototipo avanzado o herramienta interna en desarrollo. Su cobertura funcional es notable: GLPI, inventario, usuarios, tickets-resguardo, firmas, PDF, correo, QR, caché, offline parcial, historial y juego.

El obstáculo para producción no es la falta de funciones, sino seguridad, consistencia transaccional y verificabilidad. La exposición de secretos y el acceso bootstrap fijo requieren corrección inmediata. Después deben fortalecerse el modelo de resguardo, la sincronización offline, la paginación, las pruebas y la certificación por plataforma. Hasta completar al menos P0 y las pruebas críticas de P1, debe tratarse como sistema de desarrollo y utilizarse únicamente con datos/servidores de prueba aislados.

