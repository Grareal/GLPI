[CmdletBinding()]
param(
    [string]$ConfigPath = (Join-Path $PSScriptRoot '.glpi-e2e.local.json'),
    [switch]$SkipFlutter
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function ConvertFrom-SecureInput {
    param([Parameter(Mandatory)][Security.SecureString]$Value)
    $pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($Value)
    try {
        [Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer)
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer)
    }
}

function Get-OptionalProperty {
    param($Object, [Parameter(Mandatory)][string]$Name)
    if ($null -eq $Object) { return $null }
    $property = $Object.PSObject.Properties[$Name]
    if ($null -eq $property) { return $null }
    $property.Value
}

function Get-InputValue {
    param(
        $Config,
        [Parameter(Mandatory)][string]$Property,
        [Parameter(Mandatory)][string]$EnvironmentName,
        [string]$Default = '',
        [switch]$Secret
    )
    $environmentValue = [Environment]::GetEnvironmentVariable($EnvironmentName, 'Process')
    if (-not [string]::IsNullOrWhiteSpace($environmentValue)) {
        return $environmentValue
    }
    $configValue = Get-OptionalProperty $Config $Property
    if (-not [string]::IsNullOrWhiteSpace([string]$configValue) -and
        [string]$configValue -ne 'REPLACE_LOCALLY') {
        return [string]$configValue
    }
    if ($Secret) {
        return ConvertFrom-SecureInput (Read-Host "$Property (entrada oculta)" -AsSecureString)
    }
    $value = Read-Host "$Property [$Default]"
    if ([string]::IsNullOrWhiteSpace($value)) { return $Default }
    $value.Trim()
}

function Invoke-JsonRequest {
    param(
        [Parameter(Mandatory)][Net.Http.HttpClient]$Client,
        [Parameter(Mandatory)][string]$Url,
        [Parameter(Mandatory)][hashtable]$Headers
    )
    $request = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Get, $Url)
    foreach ($entry in $Headers.GetEnumerator()) {
        [void]$request.Headers.TryAddWithoutValidation([string]$entry.Key, [string]$entry.Value)
    }
    $stopwatch = [Diagnostics.Stopwatch]::StartNew()
    try {
        $response = $Client.SendAsync($request).GetAwaiter().GetResult()
        try {
            $text = $response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
            $json = $null
            if (-not [string]::IsNullOrWhiteSpace($text)) {
                try { $json = $text | ConvertFrom-Json } catch { $json = $null }
            }
            $stopwatch.Stop()
            [pscustomobject]@{
                Status = [int]$response.StatusCode
                ElapsedMs = $stopwatch.ElapsedMilliseconds
                Json = $json
            }
        } finally {
            $response.Dispose()
        }
    } finally {
        $stopwatch.Stop()
        $request.Dispose()
    }
}

function Get-SafeErrorCode {
    param($Response)
    if ($null -eq $Response) { return 'NO_RESPONSE' }
    $json = $Response.Json
    if ($json -is [array] -and $json.Count -gt 0) { return [string]$json[0] }
    $error = Get-OptionalProperty $json 'error'
    if ($null -ne $error) { return [string]$error }
    "HTTP_$($Response.Status)"
}

function Get-ItemList {
    param($Json)
    if ($Json -is [array]) { return @($Json) }
    $value = Get-OptionalProperty $Json 'value'
    if ($value -is [array]) { return @($value) }
    $data = Get-OptionalProperty $Json 'data'
    if ($data -is [array]) { return @($data) }
    @()
}

function Get-SessionData {
    param($Json)
    $session = Get-OptionalProperty $Json 'session'
    if ($null -ne $session) { return $session }
    $Json
}

function Invoke-AuthenticationCheck {
    param(
        [Parameter(Mandatory)][Net.Http.HttpClient]$Client,
        [Parameter(Mandatory)][string]$Endpoint,
        [Parameter(Mandatory)][string]$Authorization,
        [Parameter(Mandatory)][string]$AppToken
    )
    $result = [ordered]@{
        endpoint = $Endpoint
        initSession = 'FAILED'
        sessionTokenObtained = $false
        getFullSession = 'NOT_RUN'
        getActiveProfile = 'NOT_RUN'
        getActiveEntities = 'NOT_RUN'
        getMyProfiles = 'NOT_RUN'
        availableProfiles = @()
        profileName = $null
        profileId = $null
        activeEntityName = $null
        activeEntityId = $null
        relevantRights = [ordered]@{}
        killSession = 'NOT_RUN'
        timingsMs = [ordered]@{}
        errorCode = $null
    }
    $sessionToken = $null
    try {
        $init = Invoke-JsonRequest $Client "$Endpoint/initSession" @{
            'Accept' = 'application/json'
            'Content-Type' = 'application/json'
            'Authorization' = $Authorization
            'App-Token' = $AppToken
        }
        $result.timingsMs.initSession = $init.ElapsedMs
        if ($init.Status -ne 200) {
            $result.errorCode = Get-SafeErrorCode $init
            return [pscustomobject]$result
        }
        $sessionToken = [string](Get-OptionalProperty $init.Json 'session_token')
        if ([string]::IsNullOrWhiteSpace($sessionToken)) {
            $result.errorCode = 'SESSION_TOKEN_NOT_RETURNED'
            return [pscustomobject]$result
        }
        $result.initSession = 'OK'
        $result.sessionTokenObtained = $true

        $sessionHeaders = @{
            'Accept' = 'application/json'
            'Content-Type' = 'application/json'
            'Session-Token' = $sessionToken
            'App-Token' = $AppToken
        }
        $full = Invoke-JsonRequest $Client "$Endpoint/getFullSession" $sessionHeaders
        $result.timingsMs.getFullSession = $full.ElapsedMs
        $result.getFullSession = if ($full.Status -eq 200) { 'OK' } else { Get-SafeErrorCode $full }

        $profile = Invoke-JsonRequest $Client "$Endpoint/getActiveProfile" $sessionHeaders
        $result.timingsMs.getActiveProfile = $profile.ElapsedMs
        $result.getActiveProfile = if ($profile.Status -eq 200) { 'OK' } else { Get-SafeErrorCode $profile }

        $entities = Invoke-JsonRequest $Client "$Endpoint/getActiveEntities" $sessionHeaders
        $result.timingsMs.getActiveEntities = $entities.ElapsedMs
        $result.getActiveEntities = if ($entities.Status -eq 200) { 'OK' } else { Get-SafeErrorCode $entities }

        $myProfiles = Invoke-JsonRequest $Client "$Endpoint/getMyProfiles" $sessionHeaders
        $result.timingsMs.getMyProfiles = $myProfiles.ElapsedMs
        $result.getMyProfiles = if ($myProfiles.Status -eq 200) { 'OK' } else { Get-SafeErrorCode $myProfiles }
        if ($myProfiles.Status -eq 200) {
            $profiles = Get-OptionalProperty $myProfiles.Json 'myprofiles'
            if ($profiles -is [array]) {
                $result.availableProfiles = @($profiles | ForEach-Object {
                    [ordered]@{ id = Get-OptionalProperty $_ 'id'; name = Get-OptionalProperty $_ 'name' }
                })
            }
        }

        $sessionData = Get-SessionData $full.Json
        $profileData = if ($profile.Status -eq 200) { Get-OptionalProperty $profile.Json 'active_profile' } else { $null }
        if ($null -eq $profileData -and $profile.Status -eq 200) { $profileData = $profile.Json }
        $sessionProfile = Get-OptionalProperty $sessionData 'glpiactiveprofile'
        if ($null -eq $profileData) { $profileData = $sessionProfile }
        $result.profileName = Get-OptionalProperty $profileData 'name'
        $result.profileId = Get-OptionalProperty $profileData 'id'
        $result.activeEntityName = Get-OptionalProperty $sessionData 'glpiactive_entity_name'
        $result.activeEntityId = Get-OptionalProperty $sessionData 'glpiactive_entity'
        foreach ($right in @('computer','monitor','printer','phone','peripheral','ticket','document','user','entity')) {
            $value = Get-OptionalProperty $profileData $right
            if ($null -ne $value) { $result.relevantRights[$right] = $value }
        }
    } catch {
        $result.errorCode = $_.Exception.GetType().Name
    } finally {
        if (-not [string]::IsNullOrWhiteSpace($sessionToken)) {
            try {
                $kill = Invoke-JsonRequest $Client "$Endpoint/killSession" @{
                    'Accept' = 'application/json'
                    'Content-Type' = 'application/json'
                    'Session-Token' = $sessionToken
                    'App-Token' = $AppToken
                }
                $result.timingsMs.killSession = $kill.ElapsedMs
                $result.killSession = if ($kill.Status -eq 200) { 'OK' } else { Get-SafeErrorCode $kill }
            } catch {
                $result.killSession = 'REQUEST_FAILED'
            }
        }
        $sessionToken = $null
    }
    [pscustomobject]$result
}

function Invoke-ReadonlyQueries {
    param(
        [Parameter(Mandatory)][Net.Http.HttpClient]$Client,
        [Parameter(Mandatory)][string]$Endpoint,
        [Parameter(Mandatory)][string]$Authorization,
        [Parameter(Mandatory)][string]$AppToken,
        [Parameter(Mandatory)][string]$Username
    )
    $result = [ordered]@{ status = 'FAILED'; timingsMs = [ordered]@{}; operations = [ordered]@{}; returned = [ordered]@{}; killSession = 'NOT_RUN'; errorCode = $null }
    $sessionToken = $null
    try {
        $init = Invoke-JsonRequest $Client "$Endpoint/initSession" @{
            'Accept'='application/json'; 'Content-Type'='application/json'; 'Authorization'=$Authorization; 'App-Token'=$AppToken
        }
        $result.timingsMs.initSession = $init.ElapsedMs
        if ($init.Status -ne 200) { $result.errorCode = Get-SafeErrorCode $init; return [pscustomobject]$result }
        $sessionToken = [string](Get-OptionalProperty $init.Json 'session_token')
        if ([string]::IsNullOrWhiteSpace($sessionToken)) { $result.errorCode='SESSION_TOKEN_NOT_RETURNED'; return [pscustomobject]$result }
        $headers = @{ 'Accept'='application/json'; 'Content-Type'='application/json'; 'Session-Token'=$sessionToken; 'App-Token'=$AppToken }

        function Invoke-Read([string]$Name, [string]$RelativeUrl) {
            $response = Invoke-JsonRequest $Client "$Endpoint/$RelativeUrl" $headers
            $result.timingsMs[$Name] = $response.ElapsedMs
            $result.operations[$Name] = if ($response.Status -eq 200 -or $response.Status -eq 206) { 'OK' } else { Get-SafeErrorCode $response }
            $response
        }

        $users = Invoke-Read 'listUsers' 'User?range=0-9'
        if ($result.operations.listUsers -eq 'OK') { $result.returned.users = @(Get-ItemList $users.Json).Count }

        $firstAsset = $null
        $firstAssetType = $null
        $assetTotal = 0
        foreach ($itemType in @('Computer','Monitor','Printer','Phone','Peripheral')) {
            $response = Invoke-Read "list$itemType" "${itemType}?range=0-9"
            if ($result.operations["list$itemType"] -ne 'OK') { continue }
            $items = @(Get-ItemList $response.Json)
            $assetTotal += $items.Count
            if ($null -eq $firstAsset -and $items.Count -gt 0) { $firstAsset=$items[0]; $firstAssetType=$itemType }
        }
        $result.returned.assets = $assetTotal

        if ($null -ne $firstAsset) {
            $assetId = Get-OptionalProperty $firstAsset 'id'
            if ($null -ne $assetId) {
                $detail = Invoke-Read 'assetDetail' "$firstAssetType/$assetId"
                if ($result.operations.assetDetail -eq 'OK') { $result.returned.assetDetail = 1 }
                $query = if ($result.operations.assetDetail -eq 'OK') { [string](Get-OptionalProperty $detail.Json 'name') } else { '' }
                if (-not [string]::IsNullOrWhiteSpace($query)) {
                    $encoded = [uri]::EscapeDataString($query)
                    $search = Invoke-Read 'searchAsset' "search/$firstAssetType`?criteria[0][field]=1&criteria[0][searchtype]=contains&criteria[0][value]=$encoded&range=0-9"
                    if ($result.operations.searchAsset -eq 'OK') { $result.returned.assetSearch = @(Get-ItemList $search.Json).Count }
                }
            }
        }

        foreach ($itemType in @('Location','Entity','State')) {
            $response = Invoke-Read "list$itemType" "${itemType}?range=0-19"
            if ($result.operations["list$itemType"] -eq 'OK') { $result.returned[$itemType.ToLowerInvariant()] = @(Get-ItemList $response.Json).Count }
        }
        $encodedUser = [uri]::EscapeDataString($Username)
        $userSearch = Invoke-Read 'searchUser' "search/User?criteria[0][field]=1&criteria[0][searchtype]=contains&criteria[0][value]=$encodedUser&range=0-9"
        if ($result.operations.searchUser -eq 'OK') { $result.returned.userSearch = @(Get-ItemList $userSearch.Json).Count }
        $failedOperations = @($result.operations.GetEnumerator() | Where-Object { $_.Value -ne 'OK' })
        $result.status = if ($failedOperations.Count -eq 0) { 'OK' } else { 'PARTIAL' }
    } catch {
        $result.errorCode = $_.Exception.Message
    } finally {
        if (-not [string]::IsNullOrWhiteSpace($sessionToken)) {
            try {
                $kill = Invoke-JsonRequest $Client "$Endpoint/killSession" @{ 'Accept'='application/json'; 'Content-Type'='application/json'; 'Session-Token'=$sessionToken; 'App-Token'=$AppToken }
                $result.timingsMs.killSession = $kill.ElapsedMs
                $result.killSession = if ($kill.Status -eq 200) { 'OK' } else { Get-SafeErrorCode $kill }
            } catch { $result.killSession = 'REQUEST_FAILED' }
        }
        $sessionToken = $null
    }
    [pscustomobject]$result
}

$config = $null
if (Test-Path -LiteralPath $ConfigPath) {
    $config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
}

$baseUrl = (Get-InputValue $config 'baseUrl' 'GLPI_E2E_BASE_URL' 'http://localhost:8081').TrimEnd('/')
$username = Get-InputValue $config 'username' 'GLPI_E2E_USERNAME' 'inventory_admin'
$appToken = Get-InputValue $config 'appToken' 'GLPI_E2E_APP_TOKEN' -Secret
$password = Get-InputValue $config 'password' 'GLPI_E2E_PASSWORD' -Secret

if ([string]::IsNullOrWhiteSpace($appToken) -or [string]::IsNullOrWhiteSpace($password)) {
    throw 'App-Token y password son obligatorios.'
}

Add-Type -AssemblyName System.Net.Http
$client = [Net.Http.HttpClient]::new()
$client.Timeout = [TimeSpan]::FromSeconds(30)
$basicBytes = [Text.Encoding]::UTF8.GetBytes("$username`:$password")
$authorization = 'Basic ' + [Convert]::ToBase64String($basicBytes)
[Array]::Clear($basicBytes, 0, $basicBytes.Length)

$endpointCandidates = @("$baseUrl/api.php/v1", "$baseUrl/apirest.php")
$authentication = @()
$readOnly = $null
$preferredEndpoint = $null
$flutterExitCode = $null
$reportPath = Join-Path $PSScriptRoot 'glpi-e2e-report.local.json'
$flutterReportPath = Join-Path $PSScriptRoot 'glpi-e2e-flutter-report.local.json'
$flutterOutputPath = Join-Path $PSScriptRoot 'glpi-e2e-flutter-output.local.log'

try {
    foreach ($endpoint in $endpointCandidates) {
        $authentication += Invoke-AuthenticationCheck $client $endpoint $authorization $appToken
    }
    $successful = @($authentication | Where-Object { $_.initSession -eq 'OK' -and $_.getFullSession -eq 'OK' -and $_.getActiveProfile -eq 'OK' -and $_.killSession -eq 'OK' })
    if ($successful.Count -gt 0) {
        $official = $successful | Where-Object { $_.endpoint -like '*/api.php/v1' } | Select-Object -First 1
        $preferredEndpoint = if ($null -ne $official) { $official.endpoint } else { $successful[0].endpoint }
        $readOnly = Invoke-ReadonlyQueries $client $preferredEndpoint $authorization $appToken $username
    }

    $safeReport = [ordered]@{
        generatedAt = [DateTime]::UtcNow.ToString('o')
        glpiVersion = '11.0.8'
        authentication = $authentication
        preferredEndpoint = $preferredEndpoint
        readonly = $readOnly
        flutter = [ordered]@{ executed = $false; exitCode = $null; reportPath = $null }
    }
    $safeReport | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $reportPath -Encoding UTF8

    if (-not $SkipFlutter -and -not [string]::IsNullOrWhiteSpace($preferredEndpoint)) {
        $previous = @{}
        foreach ($name in @('GLPI_E2E_RUN','GLPI_E2E_ENDPOINT','GLPI_E2E_USERNAME','GLPI_E2E_PASSWORD','GLPI_E2E_APP_TOKEN','GLPI_E2E_FLUTTER_REPORT')) {
            $previous[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
        }
        try {
            $env:GLPI_E2E_RUN = '1'
            $env:GLPI_E2E_ENDPOINT = $preferredEndpoint
            $env:GLPI_E2E_USERNAME = $username
            $env:GLPI_E2E_PASSWORD = $password
            $env:GLPI_E2E_APP_TOKEN = $appToken
            $env:GLPI_E2E_FLUTTER_REPORT = $flutterReportPath
            & flutter test 'test\glpi_live_readonly_test.dart' --reporter expanded 2>&1 | Tee-Object -FilePath $flutterOutputPath
            $flutterExitCode = $LASTEXITCODE
        } finally {
            foreach ($name in $previous.Keys) {
                [Environment]::SetEnvironmentVariable($name, $previous[$name], 'Process')
            }
        }
        $safeReport.flutter.executed = $true
        $safeReport.flutter.exitCode = $flutterExitCode
        $safeReport.flutter.reportPath = if (Test-Path -LiteralPath $flutterReportPath) { $flutterReportPath } else { $null }
        $safeReport | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $reportPath -Encoding UTF8
    }

    Write-Host "Reporte redactado: $reportPath"
    $safeReport | ConvertTo-Json -Depth 10
} finally {
    $client.Dispose()
    $authorization = $null
    $appToken = $null
    $password = $null
    [GC]::Collect()
}
