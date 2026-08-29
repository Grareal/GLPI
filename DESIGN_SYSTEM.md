# InventoryFront Design System

Estado: implementado y auditado el 2026-08-16. Este documento describe exclusivamente la capa visual/UX. No modifica contratos GLPI, endpoints, sincronización, idempotencia, almacenamiento Drift ni reglas de negocio.

## Filosofía visual

InventoryFront es una herramienta operativa empresarial. La interfaz prioriza lectura rápida, baja distracción, densidad controlada y estados inequívocos. Los módulos comparten una sola identidad; el color distingue jerarquía y semántica, no áreas funcionales.

Principios:

- azul petróleo para identidad, navegación seleccionada y acción principal;
- superficies y bordes fríos en lugar de gradientes y sombras decorativas;
- una jerarquía tipográfica corta y predecible;
- estado comunicado por icono, texto y color;
- contenido progresivo sin bloquear datos ya disponibles;
- componentes Material 3 accesibles, con foco visible y objetivos táctiles de al menos 48 px;
- ancho de lectura máximo de 1200 px en web/escritorio.

## Auditoría visual inicial

El barrido inicial de `lib/screens`, `lib/widgets` y `lib/themes` encontró:

- 51 colores hexadecimales declarados fuera de una paleta semántica coherente;
- 569 referencias directas a `Colors.*`;
- 16 gradientes, incluidos fondos animados en casi todos los módulos;
- 24 sombras;
- 208 `TextStyle` locales;
- radios de 10, 12, 14, 16, 18, 20, 22, 24, 26, 36 y 999 px;
- `EdgeInsets.all` con 10 valores distintos;
- tamaños tipográficos locales desde 10 hasta 22 px, además del tema;
- tarjetas, badges y estados vacíos repetidos en Activos, Usuarios, Resguardos e Historial;
- dashboard con un color decorativo distinto por módulo;
- navegación limitada a un drawer móvil aunque la app se usara en escritorio;
- formularios y loaders con estilos propios por pantalla;
- mensajes de error capaces de exponer texto técnico;
- pantallas históricas duplicadas sin rutas activas (`inventory_screen.dart`, `users_screen.dart`, `receipts_screen.dart`, `new_receipt_screen.dart` y equivalentes). Se conservan como código no alcanzable para no hacer una eliminación/refactor funcional en esta fase. Las rutas GLPI y Legacy ICS vigentes sí reciben el sistema visual nuevo.

Después de la consolidación, las pantallas GLPI activas no contienen colores hexadecimales propios. Los hex restantes están centralizados en tema/tokens o pertenecen a las vistas históricas no alcanzables. El fondo animado fue sustituido por la superficie del tema; se mantienen únicamente animaciones discretas de carga/entrada y el splash.

## Paleta

| Token | Valor | Uso |
|---|---:|---|
| `primary` | `#155E75` | Identidad, acciones principales, selección |
| `primaryDark` | `#0F3D4C` | Marca y panel de acceso en escritorio |
| `accent` | `#2563EB` | Énfasis secundario excepcional |
| `background` | `#F8FAFC` | Fondo claro |
| `surface` | `#FFFFFF` | Tarjetas, formularios, navegación |
| `surfaceSecondary` | `#F1F5F9` | Agrupación y estados neutros |
| `border` | `#CBD5E1` | Contornos y separadores |
| `textPrimary` | `#0F172A` | Texto principal |
| `textSecondary` | `#475569` | Metadata y ayuda |
| `success` | `#15803D` | Completado/sincronizado |
| `warning` | `#B45309` | Pendiente/offline/advertencia |
| `error` | `#B91C1C` | Error/conflicto/cancelación/destructivo |
| `darkBackground` | `#0F172A` | Fondo oscuro |
| `darkSurface` | `#1E293B` | Superficie oscura |
| `darkSurfaceSecondary` | `#334155` | Agrupación oscura |
| `darkText` | `#F8FAFC` | Texto principal oscuro |

En modo oscuro, los estados usan variantes claras de éxito/advertencia/error para conservar contraste. `ColorScheme` es la fuente preferida dentro de widgets; `AppColors` queda para estados semánticos y compatibilidad.

## ColorScheme y Material 3

`lib/themes/app_theme.dart` construye los temas claro y oscuro desde la misma identidad. Configura Material 3 para:

- AppBar;
- Filled/Elevated/Outlined/Text/Icon buttons;
- FloatingActionButton;
- campos y dropdowns;
- Card, Chip y ListTile;
- Dialog, SnackBar y MaterialBanner;
- ProgressIndicator;
- NavigationRail, NavigationBar y Drawer;
- DataTable y Tooltip.

Las superficies no usan `surfaceTint` ni elevación decorativa. El borde y el espacio crean la separación principal.

## Tipografía

Familia de interfaz: Roboto local, declarada en `pubspec.yaml`. La misma familia local ya sostiene el PDF Unicode offline; la UI no depende de una descarga de fuente.

| Rol | Tamaño | Peso |
|---|---:|---:|
| Display | 28–32 px | 600 |
| Page title / `headlineSmall` | 24 px | 600 |
| Section title / `titleLarge` | 20 px | 600 |
| Card title / `titleMedium` | 16 px | 600 |
| Body large | 16 px | 400 |
| Body | 14 px | 400 |
| Metadata / label | 12–14 px | 400–600 |

Se evita el uso generalizado de bold. Los labels, no el contenido completo, aportan jerarquía.

## Spacing, radius y tamaños

`lib/themes/app_tokens.dart` centraliza:

- spacing: 4, 8, 12, 16, 24, 32 y 48 px;
- radius: 8, 12 y 16 px; 999 solo para pills;
- iconos: 16, 20 y 24 px;
- objetivo táctil mínimo: 48 px;
- contenido máximo: 1200 px;
- navegación lateral: 264 px;
- breakpoints: 600, 1024 y 1280 px;
- microinteracciones: 150 y 220 ms.

## Componentes

Componentes consolidados en `lib/widgets`:

- `AppPageList` y `AppResponsiveContent`: scroll y ancho responsivo común;
- `AppCard`: superficie con borde, foco e interacción opcional;
- `AppHeroHeader`: encabezado de página sobrio y adaptable;
- `AppSectionHeader`: título, ayuda, icono y acción secundaria;
- `AppStatusChip`: estado con icono, texto, color y Semantics;
- `AppMetricCard`: métrica neutral con señal semántica discreta;
- `AppStateView`: empty/error/offline con acción opcional;
- `AppSkeletonList`: carga progresiva para listados sin contenido;
- `AppDetailRow`: metadata de detalle legible y envolvente;
- `CustomTextField`: compatibilidad con formularios existentes usando el tema central;
- `CustomButton`: compatibilidad convertida a `FilledButton` Material 3;
- `AnimatedMenuItem`: acceso de módulo neutral con hover/foco discreto;
- `ReceiptHistoryList`: historial paginado con tarjetas y estados comunes;
- diálogo de firma: canvas amplio, estado firmado/no firmado y acciones claras;
- diálogo QR: superficie, encabezado y marco alineados al sistema.

No se crearon wrappers para cada variante de botón: el tema Material 3 cubre Primary, Secondary y Text; las acciones destructivas usan semántica de error de manera explícita.

## Navegación

En el dashboard:

- `< 1024 px`: AppBar + Drawer;
- `>= 1024 px`: sidebar fija de 264 px;
- navegación seleccionada con `primaryContainer`, no con un color por módulo;
- marca, módulos, estado de sincronización, usuario/perfil y logout integrados;
- QR permanece como acción contextual en búsquedas/selección de activos.

Las rutas existentes no cambiaron. Las pantallas secundarias continúan usando `Navigator.pushNamed` y AppBar consistente.

## Patrones por pantalla

- Dashboard: encabezado operativo, métricas neutrales, avisos semánticos y módulos responsivos.
- Activos/Usuarios/Resguardos: encabezado, métricas/rol, búsqueda, filtros, skeleton, empty/error y cards relacionadas visualmente.
- Búsqueda global: encabezado, ámbito segmentado, filtros/QR, historial y resultados por sección.
- Detalle: información general, asignación/ubicación/estado, historial y acciones con separación, sin una nube de tarjetas decorativas.
- Nuevo resguardo: indicador de seis etapas; secciones 1 Responsable, 2 Activos y 3 Datos; las firmas, revisión y confirmación conservan el comportamiento actual al enviar.
- Firma: canvas de 260 px en móvil y 320 px en tablet/escritorio; limpiar/cancelar/guardar con targets táctiles amplios.
- Sincronización/Configuración: estado con icono + texto + color, pendientes, retry/conflicto, conectividad y catálogos agrupados.
- Login: composición móvil apilada y escritorio 45/55 con panel de marca sobrio.
- Legacy ICS alcanzable: hereda tema, ancho y componentes neutros sin cambiar su acceso a datos.

## Feedback y errores

`appUserSafeError` actúa solo en presentación. Evita mostrar URLs, JSON, stack traces, nombres de excepción, status codes o detalles de socket. No altera excepciones, logs internos ni decisiones de retry.

Convenciones:

- success: frase corta de confirmación;
- warning: estado y acción siguiente;
- error: explicación comprensible + reintento cuando existe;
- destructivo: diálogo de confirmación y color error solo en la acción destructiva;
- loading sin datos: skeleton; loading con datos: progreso lineal no bloqueante.

## Responsive

Anchos automatizados: 360, 390, 600, 768, 1024, 1280 y 1440 px. Reglas:

- formularios de dos columnas se apilan bajo 540–620 px;
- métricas pasan de 1 a 2 y hasta 4 columnas;
- módulos pasan de 1 a 3/4 columnas según espacio;
- contenido mantiene máximo de 1200 px;
- metadata envuelve; no se fuerza una tabla en móvil;
- el flujo de resguardo usa un indicador compacto envolvente bajo 720 px;
- los botones conservan altura mínima de 48 px.

Prueba: `test/design_system_test.dart` recorre los siete anchos y falla ante overflow.

## Dark mode

El tema oscuro conserva azul petróleo, jerarquía y semántica. No usa negro absoluto como fondo general. Las superficies `#1E293B` y `#334155`, bordes fríos y estados aclarados mantienen separación y legibilidad.

La captura tablet oscura valida estados success/warning/error/primary en una misma composición.

## Accesibilidad

- contraste base automatizado con umbral WCAG AA 4.5:1 para texto normal;
- 48 px como objetivo táctil mínimo;
- foco de Material 3 y hover discreto en web;
- tooltips en icon buttons operativos;
- Semantics en cards accionables, métricas, etapas y estados;
- estados nunca dependen solo del color;
- labels persistentes en campos;
- texto secundario desde `onSurfaceVariant` para funcionar en ambos temas;
- scroll y wrapping en anchos compactos.

La conformidad AA completa requiere todavía auditoría con lector de pantalla y teclado en cada plataforma física; esta fase aporta la base y pruebas automatizadas razonables.

## Evidencia visual

Capturas generadas y revisadas:

- `test/goldens/login_mobile_390.png`;
- `test/goldens/login_desktop_1440.png`;
- `test/goldens/components_dark_768.png`.

`test/visual_capture_test.dart` protege estas composiciones contra regresión visual. Los iconos pueden mostrarse como glifos sustitutos en el renderer de tests de Flutter, pero la app y el build web incluyen Material Icons.

## Límites de esta fase

No se modificaron API GLPI, endpoints, contratos, Drift, sincronización/offline, idempotencia, asignación, seguridad, SMTP ni arquitectura BFF/plugin. El PDF funcional y su hash no se tocaron en esta fase; se conserva el trabajo previo de espacio/proporción de firmas y NOTA final.
