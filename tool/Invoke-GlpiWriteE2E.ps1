[CmdletBinding()]
param(
    [string]$ConfigPath = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($ConfigPath)) {
    $ConfigPath = Join-Path $PSScriptRoot '.glpi-e2e.local.json'
}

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

function Get-LocalValue {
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

$config = $null
if (Test-Path -LiteralPath $ConfigPath) {
    $config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
}

$endpoint = (Get-LocalValue $config 'endpoint' 'GLPI_E2E_ENDPOINT' 'http://localhost:8081/api.php/v1').TrimEnd('/')
$username = Get-LocalValue $config 'username' 'GLPI_E2E_USERNAME' 'inventory_admin'
$appToken = Get-LocalValue $config 'appToken' 'GLPI_E2E_APP_TOKEN' -Secret
$password = Get-LocalValue $config 'password' 'GLPI_E2E_PASSWORD' -Secret

if ([string]::IsNullOrWhiteSpace($appToken) -or [string]::IsNullOrWhiteSpace($password)) {
    throw 'App-Token y password son obligatorios.'
}
if ($endpoint -notmatch '^http://localhost:8081/(api\.php/v1|apirest\.php)$') {
    throw 'La sonda de escritura solo admite la instancia UAT local autorizada en localhost:8081.'
}

$reportPath = Join-Path $PSScriptRoot 'glpi-e2e-write-report.local.json'
$outputPath = Join-Path $PSScriptRoot 'glpi-e2e-write-output.local.log'
$names = @(
    'GLPI_E2E_WRITE_RUN',
    'GLPI_E2E_ENDPOINT',
    'GLPI_E2E_USERNAME',
    'GLPI_E2E_PASSWORD',
    'GLPI_E2E_APP_TOKEN',
    'GLPI_E2E_WRITE_REPORT'
)
$previous = @{}
foreach ($name in $names) {
    $previous[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
}

try {
    $env:GLPI_E2E_WRITE_RUN = '1'
    $env:GLPI_E2E_ENDPOINT = $endpoint
    $env:GLPI_E2E_USERNAME = $username
    $env:GLPI_E2E_PASSWORD = $password
    $env:GLPI_E2E_APP_TOKEN = $appToken
    $env:GLPI_E2E_WRITE_REPORT = $reportPath

    Write-Host 'Ejecutando UAT de escritura contra localhost:8081. Los secretos no se mostraran.'
    & flutter test 'test\glpi_live_write_test.dart' --reporter expanded 2>&1 |
        Tee-Object -FilePath $outputPath
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0) {
        throw "La sonda UAT termino con codigo $exitCode. Revisa el reporte redactado."
    }
    Write-Host "Reporte UAT redactado: $reportPath"
} finally {
    foreach ($name in $names) {
        [Environment]::SetEnvironmentVariable($name, $previous[$name], 'Process')
    }
    $appToken = $null
    $password = $null
    [GC]::Collect()
}
