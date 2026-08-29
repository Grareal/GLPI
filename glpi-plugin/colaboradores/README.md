# Plugin GLPI: colaboradores

Este plugin mantiene a GLPI como puerta de entrada:

`InventoryFront -> GLPI -> ApiColaborador -> nomina`

Rutas (requieren un `Session-Token` valido de GLPI):

- `GET /plugins/colaboradores/api/empresas`
- `GET /plugins/colaboradores/api/colaboradores/{empresa}/{empleado}`
- `POST /plugins/colaboradores/api/colaboradores/{empresa}/{empleado}/ensure-user`
- `GET /plugins/colaboradores/api/resguardos?page=1&pageSize=25`
- `GET /plugins/colaboradores/api/resguardos?search=RES-2026`
- `GET /plugins/colaboradores/api/resguardos/{ticketId}`

Las rutas de resguardos respetan las entidades activas de la sesion, agrupan
las consultas de activos por tipo y devuelven `total` y `hasMore`. Flutter asi
carga paginas pequenas en vez de descargar y procesar todos los tickets.

Instalacion local:

1. Copiar esta carpeta a `C:\xampp\htdocs\glpi\plugins\colaboradores`.
2. Copiar `config.local.php.example` como `config.local.php` y establecer la URL y llave de ApiColaborador. El archivo real esta excluido de Git.
3. Instalar y activar **API de colaboradores** en Configuracion > Plugins de GLPI.
4. Reiniciar Apache despues de cambios de configuracion.

La llave interna nunca se envia a Flutter. El plugin valida el `Session-Token`, registra una auditoria en los logs de GLPI y solo entonces consulta ApiColaborador. `ensure-user` crea, si hace falta, un usuario de catalogo sin contraseña y sin perfil; su login unico usa `colab_{empresa}_{empleado}`.
