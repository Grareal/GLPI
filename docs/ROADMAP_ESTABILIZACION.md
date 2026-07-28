# Roadmap de estabilización

## Incremento 1 — persistencia y sincronización

- Drift/SQLite para inventario, estado de sincronización y cola offline.
- Migración automática, una sola vez, desde `SharedPreferences`.
- Paginación remota de 250 elementos.
- Máximo de cuatro tipos de activo sincronizados en paralelo.
- Escritura por lotes y conservación de la última caché correcta por tipo.
- Búsqueda local indexable mediante la columna normalizada `search_text`.
- Identificador de idempotencia y estado de intentos en la cola offline.
- CI para generación, formato, análisis y pruebas.

La Legacy API no expone de manera uniforme un cursor incremental para todos los
tipos usados por la aplicación. El almacenamiento ya conserva generación y fecha
por tipo; el siguiente incremento conectará esos metadatos con API v2/BFF para
solicitar solo cambios desde la última sincronización.

## Incremento 2 — OAuth2 y cliente API v2

1. Registrar clientes OAuth separados para desarrollo y producción.
2. Implementar Authorization Code + PKCE y callback por plataforma.
3. Guardar refresh token en almacenamiento seguro, nunca en SharedPreferences.
4. Introducir `GlpiClient` común con timeout, cancelación, retry seguro y métricas.
5. Mantener adaptador Legacy detrás de la misma interfaz durante la transición.
6. Migrar sesión, perfil y lecturas de inventario; después mutaciones.

## Incremento 3 — resguardos estructurados

Antes de escribir código se debe elegir entre plugin GLPI o BFF con base propia.
El contrato debe incluir folio único, encabezado, activos, aprobaciones, tres
firmas, versiones PDF, hash, sello de tiempo, devoluciones parciales y una clave
idempotente aceptada por el servidor. Un ticket será una relación, no el almacén
principal del resguardo.
