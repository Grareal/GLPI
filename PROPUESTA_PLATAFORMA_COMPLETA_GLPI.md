# Propuesta para una plataforma integral basada en GLPI

**Fecha:** 11 de julio de 2026  
**Contexto:** evolución de InventoryFront hacia una solución corporativa completa  
**Base recomendada:** GLPI 11.x estable, GLPI Agent y API v2/OAuth2

## 1. Objetivo

Construir una plataforma integral de Gestión de Servicios de TI (ITSM), activos (ITAM), operación, gobierno y autoservicio utilizando GLPI como sistema central de registro y InventoryFront como experiencia móvil/web especializada.

La idea correcta no es reconstruir GLPI dentro de Flutter. GLPI debe conservar reglas, datos, permisos, auditoría y automatizaciones; la aplicación debe ofrecer los recorridos que necesitan movilidad, cámara, firma, operación de campo, experiencia simplificada o identidad visual propia.

## 2. Visión del producto

La plataforma podría cubrir:

- inventario técnico y financiero de activos;
- descubrimiento automático mediante agentes y red;
- mesa de servicio y catálogo de solicitudes;
- incidentes, requerimientos, problemas, cambios y aprobaciones;
- resguardos, entregas, préstamos, devoluciones y bajas;
- compras, proveedores, contratos, garantías y presupuestos;
- licencias, software, certificados, dominios, SIM y telecomunicaciones;
- reservas de equipos y espacios;
- proyectos, tareas, costos, Gantt y Kanban;
- conocimiento, FAQ y autoservicio;
- usuarios, grupos, entidades, perfiles, reglas y seguridad;
- notificaciones, acuerdos de servicio, escalamiento y encuestas;
- tableros, indicadores, cumplimiento y auditoría;
- integraciones con directorio, correo, identidad, ERP/RH y herramientas externas.

GLPI ya ofrece gran parte de esto en su núcleo. Algunas capacidades avanzadas requieren configuración, GLPI Agent, plugins compatibles o desarrollo propio.

## 3. Arquitectura recomendada

```text
Usuarios y técnicos
   ├─ Portal web nativo GLPI: administración y operación avanzada
   ├─ InventoryFront: móvil, QR, firma, campo y autoservicio simplificado
   └─ Correo / formularios / integraciones
                    │
             API Gateway o BFF
       autenticación, reglas propias, firma,
       idempotencia, archivos y notificaciones
                    │
          GLPI 11 + API v2 OAuth2
       datos, permisos, flujos, SLA y auditoría
          ├─ GLPI Agent / Inventory
          ├─ LDAP/AD o proveedor de identidad
          ├─ SMTP / buzones recolectores
          ├─ ERP, compras y recursos humanos
          └─ almacenamiento y respaldos
```

Un Backend for Frontend (BFF) no es obligatorio para consultar datos simples, pero sí es recomendable para resguardos transaccionales, firmas, secretos, correo, integraciones corporativas y procesos que modifican varios objetos.

## 4. Capacidades de GLPI y cómo implementarlas

### 4.1 Organizaciones, sedes y separación de datos

**Qué puede hacer**

- Estructura jerárquica mediante entidades: corporativo, empresas, regiones, plantas, sucursales o clientes.
- Herencia recursiva de permisos, reglas, catálogos y configuraciones.
- Ubicaciones jerárquicas, grupos, departamentos y responsables.
- Operación multiempresa o multicliente con separación lógica.

**Cómo se hace**

1. Diseñar primero el árbol de entidades y ubicaciones.
2. Crear entidades en `Administración > Entidades`.
3. Definir grupos técnicos, grupos solicitantes y responsables.
4. Asignar perfiles por usuario, entidad y alcance recursivo.
5. Configurar por entidad soporte, notificaciones, SLA, inventario y valores predeterminados.
6. Evitar usar una sola entidad para toda la organización si existen requisitos reales de segregación.

**En InventoryFront**

- Selector de entidad solo para perfiles autorizados.
- Filtros por sede/ubicación y operación restringida al alcance recibido de GLPI.
- Nunca simular permisos en el cliente; el servidor debe ser la autoridad.

### 4.2 Usuarios, grupos, perfiles e identidad

**Qué puede hacer**

- Usuarios internos, técnicos, administradores, observadores y autoservicio.
- Grupos jerárquicos, equipos técnicos y grupos solicitantes.
- Perfiles con permisos finos sobre activos, tickets, cambios, proyectos, administración y configuración.
- Derechos distintos por entidad.
- Integración con directorios LDAP/Active Directory y otros mecanismos de autenticación según infraestructura.
- Autenticación de doble factor exigible por perfil.

**Cómo se hace**

1. Conectar el directorio corporativo y mapear identidad/campos.
2. Sincronizar usuarios y grupos; evitar crear contraseñas locales desde la app salvo cuentas técnicas excepcionales.
3. Definir perfiles mínimos: Solicitante, Aprobador, Técnico N1, Técnico N2, Gestor de activos, Gestor de cambios, Auditor y Administrador.
4. Construir una matriz de permisos por perfil y entidad.
5. Activar 2FA para perfiles privilegiados.
6. Automatizar altas/bajas desde RH o identidad para retirar acceso oportunamente.

**En InventoryFront**

- Inicio de sesión OAuth2 Authorization Code.
- Perfil propio, mis activos, mis solicitudes y aprobaciones pendientes.
- Administración de usuarios solo si existe una necesidad móvil real.

### 4.3 Inventario y ciclo de vida de activos

**Qué puede hacer**

- Computadoras, monitores, impresoras, periféricos, red, teléfonos, racks, PDU, gabinetes, equipos pasivos, cables, SIM, software, consumibles, cartuchos y activos no administrados.
- Datos técnicos: componentes, volúmenes, redes, puertos, VLAN, conexiones, virtualización, antivirus, administración remota y bases de datos detectadas.
- Estado, usuario, grupo, técnico, ubicación, entidad, fabricante, modelo, serie, número de inventario y comentarios.
- Relaciones entre equipos, aplicaciones, dominios, certificados, tickets, contratos, proyectos y documentos.
- Historial de cada cambio y bloqueo de campos para evitar que el inventario automático sobrescriba decisiones manuales.
- Datos administrativos y financieros: compra, entrega, puesta en servicio, garantía, valor, depreciación, presupuesto, baja y proveedor.

**Cómo se hace**

1. Normalizar catálogos: tipos, fabricantes, modelos, estados, ubicaciones y fuentes de actualización.
2. Definir un ciclo de vida: solicitado → comprado → almacén → asignado → reparación → disponible → baja.
3. Establecer reglas de nomenclatura y número patrimonial.
4. Activar información financiera por defecto si se administrará costo y garantía.
5. Configurar reglas de importación/vinculación para evitar duplicados.
6. Instalar GLPI Agent en equipos compatibles.
7. Usar inventario nativo para reporte de agente; para SNMP, despliegue de paquetes o recolección avanzada, evaluar GLPI Inventory compatible con la versión.
8. Ejecutar conciliación periódica y auditorías físicas con QR/código de barras.

**En InventoryFront**

- Alta rápida con cámara, QR, fotografías y geolocalización opcional.
- Consulta y edición autorizada.
- Conteos físicos por campaña, diferencias y evidencia.
- Asignación, transferencia, préstamo, devolución, reparación y baja.
- Operación offline con sincronización idempotente.

### 4.4 Software, licencias y cumplimiento

**Qué puede hacer**

- Catálogo de software y versiones detectadas o capturadas.
- Instalaciones por equipo.
- Licencias, cantidades, expiración, asignaciones y vínculos con activos/contratos.
- Diccionarios y reglas para normalizar nombres de software.
- Identificación de software no autorizado o instalaciones sin cobertura mediante reportes/reglas complementarias.

**Cómo se hace**

1. Inventariar automáticamente estaciones y servidores.
2. Crear reglas/diccionarios para consolidar editor, producto y versiones.
3. Registrar contratos y licencias adquiridas.
4. Asociar derechos a entidades, equipos o usuarios.
5. Construir indicadores: compradas, instaladas, disponibles, por vencer y potencialmente incumplidas.
6. Establecer revisiones mensuales y flujo de remediación.

### 4.5 Mesa de servicio: incidentes y solicitudes

**Qué puede hacer**

- Tickets de incidente o requerimiento alineados con prácticas ITIL.
- Categoría, origen, urgencia, impacto, prioridad, estado, solicitante, observadores y asignados.
- Seguimientos públicos/privados, tareas técnicas, adjuntos, costos y tiempos.
- Vínculos con activos, otros tickets, contratos, proyectos, problemas y cambios.
- Tickets padre/hijo, relacionados o duplicados.
- Plantillas, reglas automáticas de asignación, notificaciones y soluciones reutilizables.
- Aprobación de solicitudes/incidentes y aprobación de la solución.
- Encuesta de satisfacción y cierre automático.

**Cómo se hace**

1. Definir catálogo de categorías con propietario y grupo resolutor.
2. Diseñar matrices de impacto/urgencia/prioridad.
3. Crear plantillas por tipo de servicio.
4. Configurar reglas para asignación por entidad, categoría, ubicación, solicitante o activo.
5. Establecer estados y transiciones permitidas por perfil.
6. Crear SLA/OLA, calendarios laborales y escalaciones.
7. Configurar soluciones, cierre, reapertura y encuesta.
8. Habilitar canales: portal, app, correo recolector, formularios e integraciones.

**En InventoryFront**

- Crear ticket con fotos, audio convertido a texto opcional, ubicación y activo escaneado.
- “Mis tickets”, conversación, adjuntos, aprobación y satisfacción.
- Bandeja técnica, aceptación, traslado, tarea, tiempo invertido y solución.
- Notificaciones push a través de un backend.

### 4.6 Catálogo de servicios y formularios

**Qué puede hacer**

- Formularios configurables publicados en el catálogo de servicios.
- Preguntas condicionales, validaciones, secciones y destinos.
- Creación de tickets y, según respuestas, otros elementos como problemas.
- Aplicación de plantillas y SLA.
- Formularios autenticados o públicos conforme a configuración y exposición aceptada.

**Cómo se hace**

1. Inventariar servicios ofrecidos: altas, accesos, equipo, software, cambios, soporte, bajas, etc.
2. Definir por servicio propietario, elegibilidad, aprobador, SLA, costo y datos requeridos.
3. Crear formulario y lógica condicional.
4. Configurar destino, plantilla, categoría y equipo asignado.
5. Probar con cada perfil y entidad.
6. Publicar por oleadas y medir abandono/retrabajo.

**En InventoryFront**

- Consumir el catálogo o recrear únicamente formularios prioritarios mediante un esquema entregado por el backend.
- No hardcodear cada formulario en Dart si cambiará con frecuencia.

### 4.7 SLA, OLA, calendarios y escalamiento

**Qué puede hacer**

- Tiempo máximo de atención/resolución y niveles de escalamiento.
- Calendarios laborales y días inhábiles.
- Acciones automáticas al aproximarse o incumplirse tiempos.
- Estadísticas de cumplimiento, tiempos de espera y resolución.

**Cómo se hace**

1. Acordar niveles por servicio y prioridad.
2. Crear calendarios por región/turno.
3. Configurar SLA hacia el cliente y OLA internos.
4. Asignar SLA desde reglas o plantillas.
5. Configurar escalaciones y destinatarios.
6. Verificar que las acciones automáticas de GLPI se ejecuten mediante cron/CLI.
7. Revisar mensualmente cumplimiento y causas de pausa.

### 4.8 Problemas y causa raíz

**Qué puede hacer**

- Agrupar incidentes recurrentes.
- Registrar impacto, causa, síntomas, solución temporal y solución definitiva.
- Vincular tickets, activos, proyectos y cambios.
- Crear conocimiento a partir de la solución.

**Cómo se hace**

1. Definir criterios para promover incidentes a problema.
2. Asignar un Problem Manager.
3. Usar una metodología de causa raíz.
4. Mantener error conocido y workaround.
5. Crear cambio para la corrección permanente.
6. Medir reducción de recurrencia.

### 4.9 Gestión de cambios

**Qué puede hacer**

- Cambios normales, estándar/recurrentes y de emergencia según diseño organizacional.
- Solicitantes, responsables, impacto, prioridad, planificación, tareas, costos y vínculos.
- Asociación con tickets, problemas, activos y proyectos.
- Análisis de impacto y procedimiento de implementación.

**Cómo se hace**

1. Definir tipos, riesgo y autoridad aprobadora.
2. Crear plantilla con plan, pruebas, ventana, respaldo, reversa y validación posterior.
3. Configurar flujo de aprobación y calendario de cambios.
4. Asociar activos/servicios afectados.
5. Registrar ejecución y revisión postimplementación.
6. Usar cambios recurrentes para operaciones controladas periódicas.

Para un CAB complejo, matriz de riesgo sofisticada o automatización DevOps, puede requerirse plugin o integración propia.

### 4.10 Conocimiento y autoservicio

**Qué puede hacer**

- Base de conocimiento privada y FAQ publicada.
- Artículos vinculados con activos y tickets.
- Búsqueda de conocimiento al resolver.
- Conversión de soluciones útiles en artículos.

**Cómo se hace**

1. Crear categorías, responsables editoriales y audiencia.
2. Diseñar estados de borrador, revisión, publicación y caducidad mediante proceso interno.
3. Migrar procedimientos vigentes y eliminar duplicados.
4. Vincular artículos a servicios/categorías/activos.
5. Medir vistas, utilidad y tickets evitados.

### 4.11 Reservas y préstamos

**Qué puede hacer**

- Marcar equipos como reservables.
- Calendario, franjas de tiempo y recurrencia.
- Búsqueda de un activo libre en un periodo.
- Modificación, cancelación y administración de disponibilidad.

**Cómo se hace**

1. Definir activos prestables y reglas de elegibilidad.
2. Activar la pestaña Reserva en cada activo o masivamente.
3. Configurar perfiles con derecho de reservar.
4. Publicar calendario y política de entrega/devolución.
5. Complementar con InventoryFront para escanear salida/entrada, firma, evidencia y penalizaciones.

### 4.12 Resguardos corporativos

GLPI no presenta el “resguardo mexicano firmado” como una entidad de negocio específica. Debe modelarse de forma explícita.

**Diseño recomendado**

- Plugin/objeto personalizado `Resguardo`, o backend con tabla propia vinculada a IDs GLPI.
- Encabezado: folio, empleado, entidad, ubicación, tipo, fechas, estado y responsables.
- Detalle: activos y estado al entregar/devolver.
- Versiones del documento, firmas, hash, sello de tiempo y auditoría.
- Flujo: borrador → aprobación → firma → activo → devolución parcial/completa → cerrado/cancelado.
- Operaciones idempotentes que actualicen GLPI y el documento en una sola orquestación.

**Evitar** continuar codificando todos los datos como líneas de texto dentro de un ticket. Los tickets pueden quedar vinculados para soporte, pero no deben ser la única base estructurada del resguardo.

### 4.13 Proveedores, contactos y contratos

**Qué puede hacer**

- Directorio de proveedores y contactos.
- Contratos de soporte, mantenimiento, renta, garantía u otros.
- Duración, renovación, costos, periodicidad y documentos.
- Asociación de contratos a activos, tickets y proveedores.
- Alertas de vencimiento.

**Cómo se hace**

1. Depurar padrón de proveedores.
2. Crear tipos y plantillas de contrato.
3. Cargar vigencia, renovación, costo, niveles de servicio y responsables.
4. Vincular activos cubiertos y documentos.
5. Configurar notificaciones previas al vencimiento.
6. Integrar con ERP/compras para no duplicar captura.

### 4.14 Presupuestos, costos y datos financieros

**Qué puede hacer**

- Presupuestos vinculados con activos y proyectos.
- Precio de compra, valor, garantía, depreciación y fechas del ciclo financiero.
- Costos de tickets, tareas, contratos y proyectos.
- Seguimiento de gasto por entidad, proveedor o categoría.

**Cómo se hace**

1. Definir qué sistema es maestro: GLPI o ERP.
2. Si ERP es maestro, sincronizar órdenes, facturas, centros de costo y presupuesto.
3. Activar administración financiera en tipos de activo.
4. Definir métodos/periodos de amortización según contabilidad.
5. Restringir datos financieros por perfil.
6. Crear conciliación mensual con Finanzas.

### 4.15 Consumibles y cartuchos

**Qué puede hacer**

- Catálogo, existencias, entradas y entregas.
- Asociación con impresoras/usuarios y seguimiento de consumo.
- Alertas y reportes de stock mediante configuración/extensión apropiada.

**Cómo se hace**

1. Normalizar modelos y compatibilidad.
2. Registrar recepciones y almacenes/ubicaciones.
3. Entregar contra usuario, equipo o área.
4. Definir mínimos y proceso de reposición.
5. Usar InventoryFront para recepción y entrega por QR.

### 4.16 Certificados, dominios, líneas, SIM y aplicaciones

**Qué puede hacer**

- Certificados y fechas de expiración.
- Dominios y relaciones con infraestructura.
- Líneas telefónicas y tarjetas SIM.
- Aplicaciones/appliances, bases de datos y relaciones con activos.
- Documentos, responsables y contratos vinculados.

**Cómo se hace**

1. Elegir propietario y fuente maestra de cada catálogo.
2. Importar registros y relacionarlos con activos/servicios.
3. Configurar alertas de expiración.
4. Crear revisiones periódicas de responsable y vigencia.
5. Integrar con DNS, PKI, telecom o CMDB externa si esos sistemas son maestros.

### 4.17 Proyectos

**Qué puede hacer**

- Proyectos, subproyectos y tareas jerárquicas.
- Equipos con usuarios, grupos, proveedores y contactos.
- Fechas previstas/reales, avance y costos.
- Gantt, Kanban, documentos y vínculos con tickets, problemas y cambios.

**Cómo se hace**

1. Crear tipos/estados y una plantilla de proyecto TI.
2. Definir equipo, hitos, tareas y dependencias.
3. Asociar tickets/cambios que consumen trabajo.
4. Registrar esfuerzo, avance y costo.
5. Usar GLPI para proyectos operativos; mantener una herramienta especializada si se necesita portafolio avanzado, capacidad o planificación financiera compleja.

### 4.18 Notificaciones y entrada por correo

**Qué puede hacer**

- Notificaciones por eventos con plantillas y destinatarios.
- Recolectores de correo que convierten mensajes en tickets.
- Seguimiento por correo, aprobaciones y avisos de vencimiento.

**Cómo se hace**

1. Configurar SMTP en el servidor GLPI, nunca con una contraseña incluida en la app.
2. Crear buzones por servicio y recolectores.
3. Definir reglas de clasificación y asignación.
4. Personalizar plantillas por idioma/entidad.
5. Ejecutar acciones automáticas de correo por cron.
6. Configurar SPF, DKIM y DMARC en la infraestructura de correo.

### 4.19 Reglas, automatizaciones y acciones programadas

**Qué puede hacer**

- Reglas para tickets, usuarios, inventario, entidades, software e importación.
- Acciones automáticas para notificaciones, cierres, recolectores, expiraciones y tareas periódicas.
- Plantillas y valores predeterminados.

**Cómo se hace**

1. Catalogar cada automatización con dueño, condición, acción y excepción.
2. Implementar reglas simples primero y ordenar su prioridad.
3. Ejecutar acciones automáticas en modo CLI mediante scheduler del servidor.
4. Monitorear última ejecución, errores y cola.
5. Versionar/exportar configuración crítica o documentarla como código operativo.

### 4.20 Reportes, tableros y auditoría

**Qué puede hacer**

- Búsquedas guardadas, estadísticas y reportes de activos/tickets.
- Historial por objeto y trazabilidad de modificaciones.
- Métricas de tiempos, SLA, satisfacción y carga.
- Plugins o BI externo para analítica ejecutiva avanzada.

**Indicadores recomendados**

- exactitud y cobertura de inventario;
- activos sin usuario, ubicación, serie o garantía;
- diferencias de auditoría física;
- licencias instaladas vs. adquiridas;
- tickets por canal/categoría/entidad y reincidencia;
- primera respuesta, resolución, backlog y cumplimiento SLA;
- satisfacción, reapertura y transferencia entre grupos;
- cambios exitosos/fallidos y con incidentes posteriores;
- contratos/certificados/garantías por vencer;
- costo por activo, servicio y usuario.

Para BI, usar una réplica de lectura o ETL soportado; no consultar agresivamente la base productiva ni escribir directamente en tablas GLPI.

## 5. APIs e integración

### 5.1 Recomendación para GLPI 11

- Usar API v2 de alto nivel.
- Registrar InventoryFront como cliente en `Configuración > OAuth Clients`.
- Para una app con usuarios, utilizar OAuth2 Authorization Code.
- Usar access token Bearer de corta vida y refresh token protegido.
- Solicitar únicamente scopes necesarios (`api`, `user`, etc.).
- Usar `/api.php/doc` como contrato Swagger de la instancia instalada.
- Considerar GraphQL para lecturas que hoy producen muchas llamadas; es de solo lectura y puede reducir el patrón N+1.
- Reservar Client Credentials para el scope de inventario soportado, no para suplantar usuarios.

### 5.2 Compatibilidad con el sistema actual

InventoryFront usa Legacy API v1, App Token, User Token y Session Token. GLPI aún la documenta, pero para evolución debe crearse una capa de acceso nueva y migrar progresivamente:

1. encapsular la API actual detrás de interfaces;
2. crear cliente v2 OAuth2;
3. migrar primero sesión y lecturas;
4. migrar mutaciones por módulo;
5. validar paridad y permisos;
6. retirar tokens fijos y API legacy cuando la cobertura sea suficiente.

### 5.3 Integraciones prioritarias

- **Identidad:** AD/LDAP, SSO/proveedor corporativo y ciclo de vida de RH.
- **Correo:** SMTP y recolectores gestionados en servidor.
- **Inventario:** GLPI Agent, SNMP y descubrimiento controlado.
- **ERP/compras:** proveedores, órdenes, facturas, presupuestos, centros de costo.
- **RH:** empleado, puesto, jefe, departamento, sede, alta y baja.
- **MDM/EDR:** postura y datos complementarios si son fuentes autorizadas.
- **BI:** extracción de lectura y modelo analítico.
- **Firma:** proveedor de firma electrónica si se requiere validez avanzada; de lo contrario, firma manuscrita con evidencia, consentimiento, hash y sello de tiempo.

## 6. Plugins y extensiones

Antes de adoptar un plugin se debe verificar compatibilidad exacta con la versión de GLPI, mantenimiento, licencia, migraciones, soporte y seguridad. Casos típicos:

- inventario avanzado, SNMP, despliegue y recolección;
- importación masiva e inyección de datos;
- objetos/campos personalizados;
- reportes y tableros;
- flujos/formularios adicionales;
- integraciones con autenticación, mensajería o firma;
- administración de datos o relaciones no cubiertas por el núcleo.

Regla arquitectónica: preferir núcleo GLPI; después configuración; después plugin mantenido; luego integración por API; y solo al final modificar/desarrollar sobre GLPI. Nunca alterar archivos del core porque dificulta seguridad y actualizaciones.

## 7. Seguridad y gobierno

### Controles obligatorios

- HTTPS en todos los entornos.
- OAuth2, secretos fuera del repositorio y rotación periódica.
- 2FA para perfiles privilegiados.
- mínimo privilegio y separación de funciones.
- cuentas técnicas individuales por integración, no compartidas.
- respaldos cifrados y pruebas de restauración.
- actualizaciones regulares de GLPI, plugins, PHP, servidor y base de datos.
- entornos separados: desarrollo, pruebas y producción.
- bitácora central, alertas y revisión de acciones administrativas.
- política de retención para tickets, adjuntos, firmas y datos personales.
- cifrado/almacenamiento seguro en dispositivos; borrado al cerrar sesión o revocar equipo.
- revisión de privacidad, transferencias y base legal aplicable.

### Decisiones de gobierno

- dueño funcional de cada módulo;
- fuente maestra de cada dato;
- comité de catálogo y cambios de configuración;
- proceso de alta de plugins;
- ventanas de actualización y pruebas de regresión;
- responsables de calidad de inventario;
- RACI de incidentes, problemas, cambios, contratos y activos.

## 8. Roadmap propuesto

### Fase 0 — saneamiento y diseño (3–5 semanas)

- Rotar secretos actualmente expuestos.
- Instalar GLPI 11 de staging soportado y documentar versiones.
- Definir entidades, ubicaciones, perfiles, identidad y catálogos.
- Inventariar procesos, datos maestros e integraciones.
- Elegir arquitectura BFF y estrategia de resguardos.
- Definir indicadores y criterios de aceptación.

### Fase 1 — cimientos operativos (6–10 semanas)

- Identidad, usuarios, grupos, perfiles, 2FA y entidades.
- GLPI Agent e inventario normalizado.
- Mesa de servicio básica, categorías, reglas, correo y SLA.
- Portal de autoservicio y primeros formularios.
- API v2 OAuth2 en InventoryFront.
- CI/CD, respaldos, monitoreo y staging.

### Fase 2 — activos y resguardos (8–12 semanas)

- Ciclo de vida completo de activos y auditoría QR.
- Objeto/servicio formal de resguardos.
- Firma, PDF, aprobación, entrega y devolución.
- Offline transaccional e idempotente.
- Integración RH para altas/bajas y ERP para compras.
- Reservas y préstamos.

### Fase 3 — madurez ITSM (8–12 semanas)

- Problemas, cambios, conocimiento y satisfacción.
- SLA/OLA avanzados, escalamiento y tableros.
- Licencias y cumplimiento de software.
- Contratos, garantías, proveedores y certificados.
- Catálogo ampliado y automatización.

### Fase 4 — gobierno y optimización continua

- Proyectos, finanzas y BI ejecutivo.
- Descubrimiento/SNMP/despliegue si aplica.
- Mejora de calidad, capacidad y experiencia.
- Auditoría de seguridad, continuidad y recuperación.
- Revisión trimestral de procesos e indicadores.

Los tiempos son rangos iniciales; deben ajustarse después de conocer usuarios, sedes, activos, fuentes, integraciones, personal y calidad de datos.

## 9. Equipo mínimo sugerido

- Product Owner de TI/Operaciones.
- Arquitecto o líder GLPI.
- Administrador GLPI/infraestructura.
- Desarrollador backend/integraciones.
- Desarrollador Flutter.
- Analista de procesos ITSM/ITAM.
- QA automatización y pruebas funcionales.
- Seguridad/identidad y DBA con participación parcial.
- Dueños de RH, Compras, Finanzas y Mesa de Servicio como stakeholders.

## 10. Decisiones que deben tomarse antes de desarrollar

1. ¿GLPI será el maestro de activos, tickets y contratos o coexistirá con ERP/CMDB?
2. ¿Cuántas empresas, entidades, sedes, usuarios y activos habrá?
3. ¿Se usará GLPI 11 desde el inicio?
4. ¿Qué módulos estarán en portal GLPI y cuáles en InventoryFront?
5. ¿El resguardo necesita firma electrónica con requisitos legales específicos?
6. ¿Qué operaciones deben funcionar offline y durante cuánto tiempo?
7. ¿Qué directorio/SSO y MDM existen?
8. ¿Qué datos vienen de RH y compras y con qué frecuencia?
9. ¿Qué SLA/OLA y horarios son contractuales?
10. ¿Qué plugins están permitidos y quién mantendrá actualizaciones?

## 11. Alcance recomendado para InventoryFront

### Sí conviene implementar

- OAuth2 y perfil del usuario.
- Mis activos y aceptación de resguardo.
- Crear/consultar tickets y catálogo prioritario.
- QR/código de barras, fotos y documentos.
- Técnicos en campo: tareas, tiempos, evidencias y solución.
- Entrega, transferencia, préstamo, devolución y auditoría física.
- Aprobaciones, firma y notificaciones push.
- Offline robusto para procesos de campo.

### Conviene dejar en GLPI web

- diseño de entidades, perfiles y reglas;
- configuración de SLA, notificaciones y acciones automáticas;
- administración completa de catálogos;
- contratos y finanzas complejas;
- construcción de formularios y plantillas;
- administración masiva y reportes avanzados;
- instalación/configuración de plugins.

## 12. Resultado esperado

Al concluir las fases prioritarias, la organización tendría una sola plataforma trazable para saber:

- qué activos posee, dónde están, quién los usa y cuánto cuestan;
- qué software/licencias existen y qué riesgos de cumplimiento hay;
- qué solicita cada usuario y cómo se atiende;
- qué incidentes son recurrentes y qué cambios los corrigen;
- qué equipos están prestados, reservados, en reparación o dados de baja;
- qué contratos, garantías y certificados están por vencer;
- si se cumplen SLA, quién aprueba y qué acciones se auditaron;
- qué inversiones y mejoras deben priorizarse.

## 13. Fuentes oficiales consultadas

- [Documentación general de activos GLPI](https://help.glpi-project.org/documentation/modules/assets)
- [Detalle de computadoras y relaciones disponibles](https://help.glpi-project.org/documentation/modules/assets/computers)
- [Gestión de tickets e ITIL](https://help.glpi-project.org/documentation/modules/assistance/tickets/ticketmanagement)
- [Formularios y catálogo de servicios](https://help.glpi-project.org/documentation/modules/administration/forms)
- [Perfiles y permisos](https://help.glpi-project.org/documentation/modules/administration/profiles/profiles)
- [Proyectos](https://help.glpi-project.org/documentation/modules/tools/projects)
- [Reservas](https://help.glpi-project.org/documentation/modules/tools/reservations)
- [Información administrativa y financiera](https://help.glpi-project.org/documentation/modules/tabs/management)
- [API REST v2, OAuth2 y GraphQL](https://help.glpi-project.org/documentation/modules/configuration/general/api/restful-api-v2)
- [Clientes OAuth de GLPI 11](https://help.glpi-project.org/documentation/modules/configuration/oauth-clients)
- [API Legacy v1](https://help.glpi-project.org/documentation/modules/configuration/general/api/api)

## 14. Evaluación adicional de rendimiento de InventoryFront

La aplicación es un prototipo funcional ambicioso, pero presenta decisiones típicas de una primera implementación. No todas causarán lentitud en una base pequeña; varias se vuelven críticas al crecer en tickets, activos o usuarios.

### Prioridad alta

| Hallazgo | Efecto probable | Mejora propuesta |
|---|---|---|
| Carga de resguardos con una consulta de hijos por cada ticket | Patrón N+1, muchos requests simultáneos, lentitud y saturación de PHP/GLPI | API v2/GraphQL de lectura, endpoint agregado en BFF, paginación y concurrencia limitada |
| Sincronización simultánea de 16 tipos, hasta 6,000 registros por tipo | Picos de red, memoria y carga del servidor; hasta 96,000 objetos potenciales | Sincronización incremental por fecha, lotes, cola con 3–4 workers, ETag/versiones y progreso cancelable |
| Inventario completo serializado en `SharedPreferences` | JSON grande, arranque/escritura lenta, copias completas en memoria y riesgo de límite por plataforma | Base local SQLite/Drift o Isar con índices, actualizaciones por registro y consultas paginadas |
| Sustituir toda la caché aunque fallen tipos | Datos que desaparecen temporalmente y resincronizaciones costosas | Transacción local por tipo; conservar última versión correcta y registrar fecha/estado |
| Listas grandes filtradas/ordenadas en memoria | Caídas de FPS y consumo creciente | Búsqueda indexada local, paginación y listas virtualizadas; debounce de 250–400 ms |
| PDF, conversión de imágenes y JSON voluminoso en el flujo de UI | Bloqueos visibles al firmar/generar/guardar | Isolates (`compute`/`Isolate.run`) o generación en backend; compresión y límites de imagen |
| Juego de ~5,000 líneas en un único `StatefulWidget` con actualización frecuente | Alto costo de rebuild, difícil perfilado y riesgo de jank/batería | Separar motor/estado/render, limitar repaint con `RepaintBoundary`, pools de objetos y perfilado en modo profile |

### Prioridad media

- `fetchUsers`, tickets, logs y catálogos usan topes fijos en vez de paginación real. Esto no solo omite datos: obliga a recargar bloques completos. Implementar repositorios paginados y cache-first.
- Las pantallas GLPI y legacy suman archivos muy grandes; dividirlas por casos de uso reduce rebuilds accidentales y facilita pruebas/perfilado.
- El estado con singletons y `ValueNotifier` funciona para una app pequeña, pero las dependencias no están delimitadas. Usar una capa de casos de uso y estado por módulo; Riverpod/BLoC es opcional, la meta es granularidad y testabilidad.
- La actualización del responsable asigna a `totalAssets` el mismo número. `ValueNotifier` normalmente no notifica si el valor no cambia; usar un notifier de revisión/lista inmutable o almacenamiento reactivo.
- Hay animaciones globales y medición continua de `FrameTiming`. Desactivar callbacks/animaciones no esenciales cuando la app queda en segundo plano y permitir modo de bajo consumo.
- Las imágenes de firma deben redimensionarse y comprimirse antes de persistir/subir. Establecer resolución y tamaño máximos.
- Agregar timeouts homogéneos, cancelación, reintentos solo para operaciones seguras, backoff con jitter y límites de concurrencia.
- Evitar capturar excepciones silenciosamente; una falla invisible suele provocar recargas/reintentos que parecen problemas de rendimiento.
- Separar configuración, secretos y datos operativos; no reserializar un gran objeto por cambiar una preferencia.

### Mejoras de base de código

- Retirar pantallas antiguas no enrutadas, servicios con datos simulados y `glpi_sync_screen.dart` si no tendrán uso.
- Separar `survivor_game_screen.dart`, `new_receipt_screen.dart` y pantallas extensas en componentes y controladores probables.
- Introducir interfaces para API/caché, inyección de dependencias y modelos inmutables.
- Centralizar manejo de errores, sesión, paginación, retry y telemetría.
- Ejecutar `dart format`, `flutter analyze` y pruebas en CI en cada cambio.
- Añadir pruebas de rendimiento con conjuntos sintéticos de 1k, 10k, 50k y 100k activos.

### Cómo medir antes y después

1. Ejecutar Flutter en modo `profile`, no `debug`.
2. Medir tiempo de arranque frío/caliente y tiempo hasta primer contenido útil.
3. Usar DevTools para frames mayores a 16.7 ms, memoria, CPU, red y reconstrucciones.
4. Instrumentar cada operación GLPI: cantidad de requests, p50/p95/p99, bytes y errores.
5. Medir sincronización con distintos volúmenes y red lenta/intermitente.
6. Definir presupuestos: inicio menor a 2 s, interacción menor a 100 ms, búsqueda local menor a 300 ms y cero frames prolongados en tareas comunes.
7. Repetir en Android de gama media, navegador y Windows; el equipo de desarrollo no representa al dispositivo objetivo.

### Orden recomendado de optimización

1. Migrar inventario local de `SharedPreferences` a base indexada.
2. Eliminar N+1 y limitar concurrencia de red.
3. Añadir paginación e incremental sync.
4. Sacar PDF/imagen/JSON pesado del hilo principal.
5. Modularizar pantallas y estado, empezando por resguardos e inventario.
6. Perfilar y optimizar el juego de forma separada al producto corporativo.

No conviene “optimizar” cambiando widgets al azar. Primero se debe instrumentar; después resolver red, almacenamiento y trabajo pesado, que son los cuellos de botella más evidentes por diseño.

## 15. Conclusión

GLPI puede ser el núcleo de un sistema empresarial mucho más amplio que el inventario/resguardo actual. Su mayor valor aparece cuando se conectan activos, usuarios, tickets, cambios, contratos, costos y conocimiento bajo una sola estructura de permisos y auditoría.

La recomendación es adoptar GLPI 11 como plataforma, configurar primero sus capacidades nativas y desarrollar InventoryFront como canal especializado. El primer trabajo no debe ser agregar pantallas, sino sanear seguridad, modelar entidades y procesos, definir fuentes maestras y migrar a OAuth2. Con esos cimientos, los módulos pueden liberarse por fases sin crear otro monolito difícil de mantener.
