param(
    [Parameter(Mandatory = $true)]
    [string]$SqlConnectionString,

    [Parameter(Mandatory = $true)]
    [string]$GlpiApiUrl,

    [Parameter(Mandatory = $true)]
    [string]$GlpiAppToken,

    [Parameter(Mandatory = $true)]
    [string]$GlpiUserToken,

    [int]$Limit = 0,

    [string]$StatePath = ".\tool\migration\migration_state.json",

    [switch]$Apply
)

$ErrorActionPreference = "Stop"

function Normalize-GlpiUrl {
    param([string]$Url)
    $clean = $Url.Trim().TrimEnd("/")
    if ($clean -notmatch "/apirest\.php$") {
        $clean = "$clean/apirest.php"
    }
    return $clean
}

function ConvertTo-PlainText {
    param($Value)
    if ($null -eq $Value -or $Value -is [DBNull]) { return "" }
    return $Value.ToString().Trim()
}

function ConvertTo-NullableDateText {
    param($Value)
    if ($null -eq $Value -or $Value -is [DBNull]) { return "" }
    try { return ([datetime]$Value).ToString("yyyy-MM-dd") } catch { return (ConvertTo-PlainText $Value) }
}

function Invoke-SqlSelect {
    param([string]$Query)

    $connection = New-Object System.Data.SqlClient.SqlConnection $SqlConnectionString
    $command = $connection.CreateCommand()
    $command.CommandText = $Query
    $command.CommandTimeout = 120
    $table = New-Object System.Data.DataTable
    $adapter = New-Object System.Data.SqlClient.SqlDataAdapter $command

    try {
        [void]$adapter.Fill($table)
        return ,$table
    }
    finally {
        $connection.Dispose()
    }
}

function New-Lookup {
    param(
        [System.Data.DataTable]$Table,
        [string]$KeyColumn,
        [string]$ValueColumn
    )

    $lookup = @{}
    foreach ($row in $Table.Rows) {
        $key = ConvertTo-PlainText $row.$KeyColumn
        if ([string]::IsNullOrWhiteSpace($key)) { continue }
        $lookup[$key] = ConvertTo-PlainText $row.$ValueColumn
    }
    return $lookup
}

function Get-LookupValue {
    param(
        [hashtable]$Lookup,
        $Key,
        [string]$Fallback = ""
    )

    $textKey = ConvertTo-PlainText $Key
    if ($Lookup.ContainsKey($textKey)) { return $Lookup[$textKey] }
    return $Fallback
}

function Get-GlpiItemTypeForArticle {
    param($FamilyId, $SubFamilyId)

    $sub = ConvertTo-PlainText $SubFamilyId
    switch ($sub) {
        { $_ -in @("2", "7", "14") } { return "Monitor" }
        { $_ -in @("3", "23", "35", "59", "67", "71", "79", "80") } { return "Printer" }
        { $_ -in @("19", "36", "40", "48", "49", "72", "73", "74", "77", "78") } { return "NetworkEquipment" }
        { $_ -in @("13", "15", "17", "69") } { return "Phone" }
        { $_ -in @("1", "5", "6", "8", "20", "26", "58", "63") } { return "Computer" }
    }

    $family = ConvertTo-PlainText $FamilyId
    switch ($family) {
        "1" { return "Computer" }
        "8" { return "Monitor" }
        "9" { return "Phone" }
        "12" { return "NetworkEquipment" }
        default { return "Peripheral" }
    }
}

function Load-State {
    if (Test-Path -LiteralPath $StatePath) {
        return Get-Content -LiteralPath $StatePath -Raw | ConvertFrom-Json
    }

    return [pscustomobject]@{
        users = @{}
        articles = @{}
        receipts = @{}
        details = @{}
    }
}

function Save-State {
    param($State)
    $folder = Split-Path -Parent $StatePath
    if ($folder -and !(Test-Path -LiteralPath $folder)) {
        New-Item -ItemType Directory -Path $folder | Out-Null
    }
    $State | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $StatePath -Encoding UTF8
}

function Ensure-StateMap {
    param($State)
    foreach ($name in @("users", "articles", "receipts", "details")) {
        if ($null -eq $State.$name) {
            $State | Add-Member -NotePropertyName $name -NotePropertyValue ([pscustomobject]@{})
        }
    }
}

function ConvertTo-StateKey {
    param([string]$Key)
    return "legacy_$Key"
}

function Get-StateValue {
    param($Map, [string]$Key)
    $stateKey = ConvertTo-StateKey $Key
    $property = $Map.PSObject.Properties[$stateKey]
    if ($null -eq $property) { return $null }
    return $property.Value
}

function Set-StateValue {
    param($Map, [string]$Key, $Value)
    $stateKey = ConvertTo-StateKey $Key
    $property = $Map.PSObject.Properties[$stateKey]
    if ($null -eq $property) {
        $Map | Add-Member -NotePropertyName $stateKey -NotePropertyValue $Value
    } else {
        $property.Value = $Value
    }
}

function Start-GlpiSession {
    $headers = @{
        "App-Token" = $GlpiAppToken
        "Authorization" = "user_token $GlpiUserToken"
    }
    $session = Invoke-RestMethod -Method Get -Uri "$script:GlpiBase/initSession?get_full_session=true" -Headers $headers
    return $session.session_token
}

function Stop-GlpiSession {
    param([string]$SessionToken)
    try {
        Invoke-RestMethod -Method Get -Uri "$script:GlpiBase/killSession" -Headers @{
            "App-Token" = $GlpiAppToken
            "Session-Token" = $SessionToken
        } | Out-Null
    } catch {
        Write-Warning "No se pudo cerrar sesion GLPI: $($_.Exception.Message)"
    }
}

function Invoke-GlpiCreate {
    param(
        [string]$ItemType,
        [hashtable]$Payload,
        [string]$SessionToken
    )

    if (!$Apply) {
        $label = if ($Payload.ContainsKey("name")) {
            $Payload.name
        } elseif ($Payload.ContainsKey("tickets_id") -and $Payload.ContainsKey("itemtype") -and $Payload.ContainsKey("items_id")) {
            "$($Payload.itemtype)/$($Payload.items_id) -> Ticket $($Payload.tickets_id)"
        } else {
            ($Payload | ConvertTo-Json -Compress -Depth 4)
        }

        Write-Host "[DRY-RUN] Crear ${ItemType}: $label"
        $id = $script:DryRunId
        $script:DryRunId--
        return $id
    }

    $body = @{ input = $Payload } | ConvertTo-Json -Depth 12
    $response = Invoke-RestMethod -Method Post -Uri "$script:GlpiBase/$ItemType/" -Headers @{
        "App-Token" = $GlpiAppToken
        "Session-Token" = $SessionToken
    } -ContentType "application/json; charset=utf-8" -Body $body

    if ($response.id) { return [int]$response.id }
    if ($response.ItemType.id) { return [int]$response.ItemType.id }
    if ($response -is [array] -and $response.Count -gt 0 -and $response[0].id) { return [int]$response[0].id }
    throw "GLPI no devolvio ID al crear ${ItemType}. Respuesta: $($response | ConvertTo-Json -Depth 6)"
}

function Find-GlpiItemByName {
    param(
        [string]$ItemType,
        [string]$Name,
        [string]$SessionToken
    )

    if ([string]::IsNullOrWhiteSpace($Name)) { return $null }

    $encodedName = [uri]::EscapeDataString($Name)
    $response = Invoke-RestMethod -Method Get -Uri "$script:GlpiBase/$ItemType/?range=0-10&searchText%5Bname%5D=$encodedName" -Headers @{
        "App-Token" = $GlpiAppToken
        "Session-Token" = $SessionToken
    }

    $items = if ($response.PSObject.Properties["value"]) { $response.value } else { $response }
    foreach ($item in $items) {
        if ((ConvertTo-PlainText $item.name) -eq $Name) {
            return [int]$item.id
        }
    }

    return $null
}

function Find-GlpiMigratedAsset {
    param(
        [string]$ItemType,
        [string]$Name,
        [string]$LegacyId,
        [string]$Serial,
        [string]$OtherSerial,
        [string]$SessionToken
    )

    if ([string]::IsNullOrWhiteSpace($Name)) { return $null }

    $encodedName = [uri]::EscapeDataString($Name)
    $response = Invoke-RestMethod -Method Get -Uri "$script:GlpiBase/$ItemType/?range=0-100&searchText%5Bname%5D=$encodedName" -Headers @{
        "App-Token" = $GlpiAppToken
        "Session-Token" = $SessionToken
    }

    $items = if ($response.PSObject.Properties["value"]) { $response.value } else { $response }
    foreach ($item in $items) {
        $comment = ConvertTo-PlainText $item.comment
        if ($comment -match "IdArticulo=$([regex]::Escape($LegacyId))(\D|$)") {
            return [int]$item.id
        }
    }

    foreach ($item in $items) {
        $itemSerial = ConvertTo-PlainText $item.serial
        $itemOtherSerial = ConvertTo-PlainText $item.otherserial
        $serialMatches = ![string]::IsNullOrWhiteSpace($Serial) -and $itemSerial -eq $Serial
        $otherSerialMatches = ![string]::IsNullOrWhiteSpace($OtherSerial) -and $itemOtherSerial -eq $OtherSerial
        if ($serialMatches -or $otherSerialMatches) {
            return [int]$item.id
        }
    }

    return $null
}

function Invoke-GlpiUpdate {
    param(
        [string]$ItemType,
        [int]$Id,
        [hashtable]$Payload,
        [string]$SessionToken
    )

    if (!$Apply) {
        Write-Host "[DRY-RUN] Actualizar $ItemType/$Id"
        return
    }

    $merged = @{ id = $Id }
    foreach ($key in $Payload.Keys) {
        $merged[$key] = $Payload[$key]
    }
    $body = @{ input = $merged } | ConvertTo-Json -Depth 12
    Invoke-RestMethod -Method Put -Uri "$script:GlpiBase/$ItemType/$Id" -Headers @{
        "App-Token" = $GlpiAppToken
        "Session-Token" = $SessionToken
    } -ContentType "application/json; charset=utf-8" -Body $body | Out-Null
}

function Build-TopClause {
    if ($Limit -gt 0) { return "TOP ($Limit)" }
    return ""
}

$script:GlpiBase = Normalize-GlpiUrl $GlpiApiUrl
$script:DryRunId = -1
$state = Load-State
Ensure-StateMap $state

$top = Build-TopClause
if ($Limit -gt 0) {
    $receiptScope = @"
SELECT TOP ($Limit) IdResguardo
FROM GESTION_TI2020.dbo.TI_Resguardos
ORDER BY IdResguardo
"@

    $usersQuery = @"
SELECT DISTINCT
    u.IdUsuario, u.ClaveEmpresa, u.ClaveEmpleado, u.UsrName, u.NombreCompletoUsuario, u.Estatus, u.VoBo
FROM GESTION_TI2020.dbo.TI_Usuarios u
INNER JOIN GESTION_TI2020.dbo.TI_Resguardos r
    ON r.ClaveEmpresa = u.ClaveEmpresa AND r.ClaveEmpleado = u.ClaveEmpleado
INNER JOIN ($receiptScope) scoped ON scoped.IdResguardo = r.IdResguardo
ORDER BY u.IdUsuario
"@

    $articlesQuery = @"
SELECT DISTINCT
    a.IdArticulo, a.Descripcion, a.IdMarca, a.Modelo, a.NoSerie, a.NoInterno, a.IdFamilia, a.IdSubFamilia,
    a.ActivoFijo, a.IdEstatus, a.Observaciones, a.ClaveEmpresa
FROM GESTION_TI2020.dbo.TI_Articulos a
INNER JOIN GESTION_TI2020.dbo.TI_DetalleResguardos d ON d.IdArticulo = a.IdArticulo
INNER JOIN ($receiptScope) scoped ON scoped.IdResguardo = d.IdResguardo
ORDER BY a.IdArticulo
"@
} else {
    $usersQuery = @"
SELECT
    IdUsuario, ClaveEmpresa, ClaveEmpleado, UsrName, NombreCompletoUsuario, Estatus, VoBo
FROM GESTION_TI2020.dbo.TI_Usuarios
ORDER BY IdUsuario
"@

    $articlesQuery = @"
SELECT
    IdArticulo, Descripcion, IdMarca, Modelo, NoSerie, NoInterno, IdFamilia, IdSubFamilia,
    ActivoFijo, IdEstatus, Observaciones, ClaveEmpresa
FROM GESTION_TI2020.dbo.TI_Articulos
ORDER BY IdArticulo
"@
}

$receiptsQuery = @"
SELECT $top
    IdResguardo, FolioResguardo, ClaveEmpresa, ClaveEmpleado, NumDepartamento, NumPuesto,
    NumDivision, NumCentroCosto, FechaResguardo, TipoMovimiento, IdEstatusResguardo,
    FechaDevolucion, TipoPrestamo, ResguardoArchivo, Observaciones, UsrAlta, FechaAlta,
    UsrModifica, FechaModifica, UsrCancela, FechaCancela, VoBo, IdPlaza
FROM GESTION_TI2020.dbo.TI_Resguardos
ORDER BY IdResguardo
"@

if ($Limit -gt 0) {
    $detailsQuery = @"
SELECT d.IdDetalleResguardo, d.IdResguardo, d.IdArticulo, d.Cantidad, d.IdEstatusResguardo,
       d.IdUbicacion, d.FechaDevolucion, d.Observaciones
FROM GESTION_TI2020.dbo.TI_DetalleResguardos d
INNER JOIN (
    SELECT $top IdResguardo
    FROM GESTION_TI2020.dbo.TI_Resguardos
    ORDER BY IdResguardo
) r ON r.IdResguardo = d.IdResguardo
ORDER BY d.IdDetalleResguardo
"@
} else {
    $detailsQuery = @"
SELECT IdDetalleResguardo, IdResguardo, IdArticulo, Cantidad, IdEstatusResguardo,
       IdUbicacion, FechaDevolucion, Observaciones
FROM GESTION_TI2020.dbo.TI_DetalleResguardos
ORDER BY IdDetalleResguardo
"@
}

Write-Host "Leyendo SQL Server en modo solo lectura..."
$families = Invoke-SqlSelect "SELECT IdFamilia, Familia FROM GESTION_TI2020.dbo.TI_Familias"
$subFamilies = Invoke-SqlSelect "SELECT IdSubFamilia, SubFamilia FROM GESTION_TI2020.dbo.TI_SubFamilias"
$brands = Invoke-SqlSelect "SELECT IdMarca, Marca FROM GESTION_TI2020.dbo.TI_Marcas"
$assetStatuses = Invoke-SqlSelect "SELECT IdEstatus, Estatus FROM GESTION_TI2020.dbo.TI_Estatus"
$receiptStatuses = Invoke-SqlSelect "SELECT IdEstatusResguardo, Estatus FROM GESTION_TI2020.dbo.TI_EstatusResguardo"
$loanTypes = Invoke-SqlSelect "SELECT IdPrestamo, TipoPrestamo FROM GESTION_TI2020.dbo.TI_TipoPrestamo"
$locations = Invoke-SqlSelect "SELECT IdUbicacion, Ubicacion FROM GESTION_TI2020.dbo.TI_Ubicaciones"
$plazas = Invoke-SqlSelect "SELECT IdPlaza, Plaza FROM GESTION_TI2020.dbo.TI_Plazas"
$companies = Invoke-SqlSelect "SELECT ClaveEmpresa, Nombre FROM GESTION_TI2020.dbo.TI_Empresas"

$familyLookup = New-Lookup $families "IdFamilia" "Familia"
$subFamilyLookup = New-Lookup $subFamilies "IdSubFamilia" "SubFamilia"
$brandLookup = New-Lookup $brands "IdMarca" "Marca"
$assetStatusLookup = New-Lookup $assetStatuses "IdEstatus" "Estatus"
$receiptStatusLookup = New-Lookup $receiptStatuses "IdEstatusResguardo" "Estatus"
$loanTypeLookup = New-Lookup $loanTypes "IdPrestamo" "TipoPrestamo"
$locationLookup = New-Lookup $locations "IdUbicacion" "Ubicacion"
$plazaLookup = New-Lookup $plazas "IdPlaza" "Plaza"
$companyLookup = New-Lookup $companies "ClaveEmpresa" "Nombre"

$users = Invoke-SqlSelect $usersQuery
$articles = Invoke-SqlSelect $articlesQuery
$receipts = Invoke-SqlSelect $receiptsQuery
$details = Invoke-SqlSelect $detailsQuery

Write-Host "Registros detectados:"
Write-Host "  Usuarios:   $($users.Rows.Count)"
Write-Host "  Articulos:  $($articles.Rows.Count)"
Write-Host "  Resguardos: $($receipts.Rows.Count)"
Write-Host "  Detalles:   $($details.Rows.Count)"

if (!$Apply) {
    Write-Host ""
    Write-Host "Modo simulacion. No se escribira en GLPI. Agrega -Apply para migrar."
}

$sessionToken = Start-GlpiSession
try {
    Write-Host "Sesion GLPI iniciada en $script:GlpiBase"

    foreach ($row in $users.Rows) {
        $legacyId = ConvertTo-PlainText $row.IdUsuario
        if (Get-StateValue $state.users $legacyId) { continue }

        $fullName = ConvertTo-PlainText $row.NombreCompletoUsuario
        $parts = $fullName.Split(" ", [System.StringSplitOptions]::RemoveEmptyEntries)
        $firstName = if ($parts.Count -gt 0) { $parts[0] } else { ConvertTo-PlainText $row.UsrName }
        $lastName = if ($parts.Count -gt 1) { ($parts[1..($parts.Count - 1)] -join " ") } else { "" }

        $login = ConvertTo-PlainText $row.UsrName
        if ([string]::IsNullOrWhiteSpace($login)) {
            $login = "legacy-$($row.ClaveEmpleado)"
        }

        $isActive = if ((ConvertTo-PlainText $row.Estatus) -eq "0") { 0 } else { 1 }

        if ($Apply) {
            $existingId = Find-GlpiItemByName -ItemType "User" -Name $login -SessionToken $sessionToken
            if ($existingId) {
                Write-Host "Reusar User existente: $login -> $existingId"
                Set-StateValue $state.users $legacyId $existingId
                Save-State $state
                continue
            }
        }

        $payload = @{
            name = $login
            firstname = $firstName
            realname = $lastName
            registration_number = ConvertTo-PlainText $row.ClaveEmpleado
            comment = "Migrado desde GESTION_TI2020.TI_Usuarios IdUsuario=$legacyId; ClaveEmpresa=$($row.ClaveEmpresa); VoBo=$($row.VoBo)"
            is_active = $isActive
        }

        $newId = Invoke-GlpiCreate -ItemType "User" -Payload $payload -SessionToken $sessionToken
        Set-StateValue $state.users $legacyId $newId
        if ($Apply) {
            Save-State $state
        }
    }

    foreach ($row in $articles.Rows) {
        $legacyId = ConvertTo-PlainText $row.IdArticulo
        if (Get-StateValue $state.articles $legacyId) { continue }

        $itemType = Get-GlpiItemTypeForArticle $row.IdFamilia $row.IdSubFamilia
        $name = ConvertTo-PlainText $row.Descripcion
        if ([string]::IsNullOrWhiteSpace($name)) {
            $name = "Articulo legacy $legacyId"
        }

        if ($Apply) {
            $existingId = Find-GlpiMigratedAsset `
                -ItemType $itemType `
                -Name $name `
                -LegacyId $legacyId `
                -Serial (ConvertTo-PlainText $row.NoSerie) `
                -OtherSerial (ConvertTo-PlainText $row.NoInterno) `
                -SessionToken $sessionToken
            if ($existingId) {
                Write-Host "Reusar ${itemType} existente: $name -> $existingId"
                Set-StateValue $state.articles $legacyId $existingId
                Save-State $state
                continue
            }
        }

        $payload = @{
            name = $name
            serial = ConvertTo-PlainText $row.NoSerie
            otherserial = ConvertTo-PlainText $row.NoInterno
            comment = @(
                "Migrado desde GESTION_TI2020.TI_Articulos IdArticulo=$legacyId"
                "Modelo=$($row.Modelo)"
                "Marca=$(Get-LookupValue $brandLookup $row.IdMarca $row.IdMarca)"
                "Familia=$(Get-LookupValue $familyLookup $row.IdFamilia $row.IdFamilia)"
                "SubFamilia=$(Get-LookupValue $subFamilyLookup $row.IdSubFamilia $row.IdSubFamilia)"
                "ActivoFijo=$($row.ActivoFijo)"
                "EstatusLegacy=$(Get-LookupValue $assetStatusLookup $row.IdEstatus $row.IdEstatus)"
                "Empresa=$(Get-LookupValue $companyLookup $row.ClaveEmpresa $row.ClaveEmpresa)"
                "Observaciones=$($row.Observaciones)"
            ) -join "`n"
        }

        $newId = Invoke-GlpiCreate -ItemType $itemType -Payload $payload -SessionToken $sessionToken
        Set-StateValue $state.articles $legacyId $newId
        if ($Apply) {
            Save-State $state
        }
    }

    $knownArticleIds = @{}
    foreach ($row in $articles.Rows) {
        $knownArticleIds[(ConvertTo-PlainText $row.IdArticulo)] = $true
    }

    foreach ($row in $details.Rows) {
        $missingArticleId = ConvertTo-PlainText $row.IdArticulo
        if ([string]::IsNullOrWhiteSpace($missingArticleId)) { continue }
        if ($knownArticleIds.ContainsKey($missingArticleId)) { continue }
        if (Get-StateValue $state.articles $missingArticleId) { continue }

        $placeholderName = "Articulo legacy faltante $missingArticleId"
        if ($Apply) {
            $existingId = Find-GlpiItemByName -ItemType "Peripheral" -Name $placeholderName -SessionToken $sessionToken
            if ($existingId) {
                Write-Host "Reusar Peripheral placeholder: $placeholderName -> $existingId"
                Set-StateValue $state.articles $missingArticleId $existingId
                Save-State $state
                continue
            }
        }

        $payload = @{
            name = $placeholderName
            comment = @(
                "Placeholder creado por migracion GESTION_TI2020"
                "TI_DetalleResguardos referencia IdArticulo=$missingArticleId, pero no existe fila relacionada en TI_Articulos"
                "Primer detalle detectado IdDetalleResguardo=$($row.IdDetalleResguardo); IdResguardo=$($row.IdResguardo)"
            ) -join "`n"
        }

        $newId = Invoke-GlpiCreate -ItemType "Peripheral" -Payload $payload -SessionToken $sessionToken
        Set-StateValue $state.articles $missingArticleId $newId
        if ($Apply) {
            Save-State $state
        }
    }

    foreach ($row in $receipts.Rows) {
        $legacyId = ConvertTo-PlainText $row.IdResguardo
        if (Get-StateValue $state.receipts $legacyId) { continue }

        $folio = ConvertTo-PlainText $row.FolioResguardo
        if ([string]::IsNullOrWhiteSpace($folio)) {
            $folio = "LEGACY-$legacyId"
        }

        $requesterId = $null
        $employee = ConvertTo-PlainText $row.ClaveEmpleado
        foreach ($u in $users.Rows) {
            if ((ConvertTo-PlainText $u.ClaveEmpleado) -eq $employee -and
                (ConvertTo-PlainText $u.ClaveEmpresa) -eq (ConvertTo-PlainText $row.ClaveEmpresa)) {
                $requesterId = Get-StateValue $state.users (ConvertTo-PlainText $u.IdUsuario)
                break
            }
        }

        $signatureStatus = if ([string]::IsNullOrWhiteSpace((ConvertTo-PlainText $row.ResguardoArchivo))) {
            "Firma pendiente"
        } else {
            "Firmado"
        }
        $receiptStatus = if ((ConvertTo-PlainText $row.FechaDevolucion) -ne "") {
            "Devuelto"
        } else {
            "Activo"
        }

        $legacyReceiptStatus = Get-LookupValue $receiptStatusLookup $row.IdEstatusResguardo $row.IdEstatusResguardo
        $legacyLoanType = Get-LookupValue $loanTypeLookup $row.TipoPrestamo $row.TipoPrestamo
        $legacyCompany = Get-LookupValue $companyLookup $row.ClaveEmpresa $row.ClaveEmpresa
        $legacyPlaza = Get-LookupValue $plazaLookup $row.IdPlaza $row.IdPlaza

        $content = @(
            "[RESGUARDO]"
            "Codigo: $folio"
            "Usuario: $employee"
            "Tipo de movimiento: $($row.TipoMovimiento)"
            "Tipo de prestamo: $legacyLoanType"
            "Ubicacion: $legacyPlaza"
            "Departamento: $($row.NumDepartamento)"
            "Puesto: $($row.NumPuesto)"
            "Sede: $($row.NumCentroCosto)"
            "Empresa: $legacyCompany"
            "Aprobado por: $($row.VoBo)"
            "Fecha devolucion: $(ConvertTo-NullableDateText $row.FechaDevolucion)"
            "Observaciones: $($row.Observaciones)"
            "Estatus de firma: $signatureStatus"
            "Estatus de resguardo: $receiptStatus"
            "Estatus legacy: $legacyReceiptStatus"
            "Archivo legacy: $($row.ResguardoArchivo)"
            "Legacy IdResguardo: $legacyId"
        ) -join "`n"

        $payload = @{
            name = "$folio | $employee | Legacy"
            content = $content
            status = 1
            urgency = 3
            impact = 3
            priority = 3
            type = 1
        }
        if ($requesterId) {
            $payload.users_id_recipient = [int]$requesterId
        }

        if ($Apply) {
            $existingId = Find-GlpiItemByName -ItemType "Ticket" -Name $payload.name -SessionToken $sessionToken
            if ($existingId) {
                Write-Host "Reusar Ticket existente: $($payload.name) -> $existingId"
                Set-StateValue $state.receipts $legacyId $existingId
                Save-State $state
                continue
            }
        }

        $newId = Invoke-GlpiCreate -ItemType "Ticket" -Payload $payload -SessionToken $sessionToken
        Set-StateValue $state.receipts $legacyId $newId
        if ($Apply) {
            Save-State $state
        }
    }

    foreach ($row in $details.Rows) {
        $legacyId = ConvertTo-PlainText $row.IdDetalleResguardo
        if (Get-StateValue $state.details $legacyId) { continue }

        $ticketId = Get-StateValue $state.receipts (ConvertTo-PlainText $row.IdResguardo)
        $articleId = Get-StateValue $state.articles (ConvertTo-PlainText $row.IdArticulo)
        $articleRow = $articles.Rows | Where-Object { (ConvertTo-PlainText $_.IdArticulo) -eq (ConvertTo-PlainText $row.IdArticulo) } | Select-Object -First 1
        $itemType = if ($articleRow) {
            Get-GlpiItemTypeForArticle $articleRow.IdFamilia $articleRow.IdSubFamilia
        } else {
            "Peripheral"
        }

        if (!$ticketId -or !$articleId) {
            Write-Warning "Detalle $legacyId omitido: no hay mapeo de IdResguardo=$($row.IdResguardo) o IdArticulo=$($row.IdArticulo)"
            continue
        }

        $payload = @{
            tickets_id = [int]$ticketId
            itemtype = $itemType
            items_id = [int]$articleId
        }

        $newId = Invoke-GlpiCreate -ItemType "Item_Ticket" -Payload $payload -SessionToken $sessionToken
        Set-StateValue $state.details $legacyId $newId
        if ($Apply) {
            Save-State $state
        }
    }

    Write-Host "Migracion terminada."
    if (!$Apply) {
        Write-Host "Fue simulacion; no se creo nada en GLPI."
    }
}
finally {
    Stop-GlpiSession $sessionToken
}
