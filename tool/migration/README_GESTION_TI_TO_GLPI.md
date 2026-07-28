# Migracion GESTION_TI2020 -> GLPI

Esta carpeta contiene una herramienta de migracion segura para leer datos legacy de SQL Server y crearlos en GLPI.

## Principios

- SQL Server se usa solo en lectura. El script ejecuta `SELECT`; no hace `INSERT`, `UPDATE` ni `DELETE` en `GESTION_TI2020`.
- GLPI solo se modifica cuando pasas `-Apply`.
- Sin `-Apply`, el script corre en modo simulacion y solo muestra conteos/mapeos.
- El script guarda un archivo local de mapeo para evitar duplicar migraciones: `migration_state.json`.

## Tablas origen

- `GESTION_TI2020.dbo.TI_Usuarios`
- `GESTION_TI2020.dbo.TI_Articulos`
- `GESTION_TI2020.dbo.TI_Resguardos`
- `GESTION_TI2020.dbo.TI_DetalleResguardos`
- Catalogos de apoyo: familias, subfamilias, marcas, estatus, tipo de prestamo, ubicaciones, plazas y empresas.

## Mapeo GLPI

- `TI_Usuarios` -> `User`
- `TI_Articulos` -> `Computer`, `Monitor`, `Printer`, `NetworkEquipment`, `Phone` o `Peripheral`, segun familia/subfamilia.
- `TI_Resguardos` -> `Ticket`
- `TI_DetalleResguardos` -> `Item_Ticket`

Los folios/resguardos se guardan como tickets con contenido `[RESGUARDO]`, compatible con la app Flutter actual.
Las contrasenas legacy de `TI_Usuarios.UsrPassword` no se migran a GLPI.

## Uso

Primero corre simulacion. Con `-Limit`, el limite aplica a resguardos y el script arrastra automaticamente sus usuarios, articulos y detalles relacionados:

```powershell
.\tool\migration\Invoke-GestionTiToGlpiMigration.ps1 `
  -SqlConnectionString "Server=SERVIDOR;Database=GESTION_TI2020;Trusted_Connection=True;TrustServerCertificate=True" `
  -GlpiApiUrl "http://localhost:8081/apirest.php" `
  -GlpiAppToken "APP_TOKEN" `
  -GlpiUserToken "USER_TOKEN"
```

Para migrar una muestra pequena:

```powershell
.\tool\migration\Invoke-GestionTiToGlpiMigration.ps1 `
  -SqlConnectionString "Server=SERVIDOR;Database=GESTION_TI2020;Trusted_Connection=True;TrustServerCertificate=True" `
  -GlpiApiUrl "http://localhost:8081/apirest.php" `
  -GlpiAppToken "APP_TOKEN" `
  -GlpiUserToken "USER_TOKEN" `
  -Limit 10 `
  -Apply
```

Para migrar todo:

```powershell
.\tool\migration\Invoke-GestionTiToGlpiMigration.ps1 `
  -SqlConnectionString "Server=SERVIDOR;Database=GESTION_TI2020;Trusted_Connection=True;TrustServerCertificate=True" `
  -GlpiApiUrl "http://localhost:8081/apirest.php" `
  -GlpiAppToken "APP_TOKEN" `
  -GlpiUserToken "USER_TOKEN" `
  -Apply
```

## Recomendacion

1. Ejecuta sin `-Apply`.
2. Ejecuta con `-Limit 5 -Apply`.
3. Revisa en GLPI que usuarios, articulos, tickets y relaciones se vean bien.
4. Conserva `tool/migration/migration_state.json`; ese archivo evita duplicar lo ya migrado.
5. Si todo esta correcto, migra por lotes mayores o ejecuta la migracion completa.
