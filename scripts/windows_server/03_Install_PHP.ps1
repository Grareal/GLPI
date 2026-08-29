#requires -version 5.1
#requires -RunAsAdministrator

[CmdletBinding()]
param(
    [string]$PhpVersion = '8.3.33',
    [string]$DeployRoot = 'C:\InventoryFrontDeploy',
    [string]$PhpRoot = 'C:\PHP',
    [string]$DataRoot = 'D:\InventoryFrontData'
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$logRoot = Join-Path $DeployRoot 'logs'
$downloadRoot = Join-Path $DeployRoot 'downloads'
New-Item -ItemType Directory -Path $logRoot -Force | Out-Null
New-Item -ItemType Directory -Path $downloadRoot -Force | Out-Null
$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$transcriptPath = Join-Path $logRoot "03-install-php-$timestamp.log"
Start-Transcript -Path $transcriptPath -Force | Out-Null

try {
    $phpArchiveName = "php-$PhpVersion-nts-Win32-vs16-x64.zip"
    $phpUri = "https://downloads.php.net/~windows/releases/$phpArchiveName"
    $phpArchive = Join-Path $downloadRoot $phpArchiveName
    $phpVersionPath = Join-Path $PhpRoot $PhpVersion
    $phpCurrentPath = Join-Path $PhpRoot 'current'
    $vcRedistPath = Join-Path $downloadRoot 'vc_redist.x64.exe'
    $vcRedistUri = 'https://aka.ms/vs/17/release/vc_redist.x64.exe'

    Write-Host 'Descargando Microsoft Visual C++ Runtime...' -ForegroundColor Cyan
    Invoke-WebRequest -Uri $vcRedistUri -OutFile $vcRedistPath -UseBasicParsing
    $vcSignature = Get-AuthenticodeSignature -FilePath $vcRedistPath
    if ($vcSignature.Status -ne 'Valid' -or $vcSignature.SignerCertificate.Subject -notmatch 'Microsoft') {
        throw 'La firma del instalador Visual C++ no es válida o no pertenece a Microsoft.'
    }

    $vcProcess = Start-Process -FilePath $vcRedistPath `
        -ArgumentList '/install', '/quiet', '/norestart' `
        -Wait -PassThru
    if ($vcProcess.ExitCode -notin @(0, 1638, 3010)) {
        throw "Visual C++ Runtime terminó con código $($vcProcess.ExitCode)."
    }

    Write-Host "Descargando PHP $PhpVersion NTS x64 desde PHP.net..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri $phpUri -OutFile $phpArchive -UseBasicParsing
    if ((Get-Item -LiteralPath $phpArchive).Length -lt 20MB) {
        throw 'El archivo PHP descargado es demasiado pequeño o está incompleto.'
    }

    New-Item -ItemType Directory -Path $PhpRoot -Force | Out-Null
    if (Test-Path -LiteralPath $phpVersionPath) {
        if (-not (Test-Path -LiteralPath (Join-Path $phpVersionPath 'php.exe'))) {
            throw "$phpVersionPath existe pero no contiene una instalación PHP completa. No se sobrescribirá automáticamente."
        }
        Write-Host "Reutilizando la instalación existente en $phpVersionPath..." -ForegroundColor Yellow
    }
    else {
        Expand-Archive -LiteralPath $phpArchive -DestinationPath $phpVersionPath
    }

    if (Test-Path -LiteralPath $phpCurrentPath) {
        $currentItem = Get-Item -LiteralPath $phpCurrentPath -Force
        if (-not ($currentItem.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "$phpCurrentPath existe y no es un enlace administrado por este instalador."
        }
        $resolvedCurrentTarget = $currentItem.Target
        if ($resolvedCurrentTarget -is [array]) {
            $resolvedCurrentTarget = $resolvedCurrentTarget[0]
        }
        if ($resolvedCurrentTarget -and ([IO.Path]::GetFullPath([string]$resolvedCurrentTarget) -eq [IO.Path]::GetFullPath($phpVersionPath))) {
            Write-Host "$phpCurrentPath ya apunta a $phpVersionPath; se conservará el enlace." -ForegroundColor Yellow
        }
        else {
            # Directory.Delete elimina únicamente el junction; no recorre ni
            # elimina el contenido de su directorio destino.
            [IO.Directory]::Delete($phpCurrentPath)
            New-Item -ItemType Junction -Path $phpCurrentPath -Target $phpVersionPath | Out-Null
        }
    }
    else {
        New-Item -ItemType Junction -Path $phpCurrentPath -Target $phpVersionPath | Out-Null
    }

    $phpDataRoot = Join-Path $DataRoot 'php'
    $phpTempPath = Join-Path $phpDataRoot 'temp'
    $phpUploadPath = Join-Path $phpDataRoot 'upload'
    $phpSessionPath = Join-Path $phpDataRoot 'sessions'
    foreach ($path in @($phpDataRoot, $phpTempPath, $phpUploadPath, $phpSessionPath)) {
        New-Item -ItemType Directory -Path $path -Force | Out-Null
    }

    $extensionPath = (Join-Path $phpCurrentPath 'ext').Replace('\', '/')
    $tempIniPath = $phpTempPath.Replace('\', '/')
    $uploadIniPath = $phpUploadPath.Replace('\', '/')
    $sessionIniPath = $phpSessionPath.Replace('\', '/')
    $phpIni = @"
[PHP]
engine = On
short_open_tag = Off
precision = 14
output_buffering = 4096
expose_php = Off
max_execution_time = 120
max_input_time = 120
memory_limit = 384M
error_reporting = E_ALL
display_errors = Off
display_startup_errors = Off
log_errors = On
variables_order = "GPCS"
request_order = "GP"
post_max_size = 50M
default_charset = "UTF-8"
file_uploads = On
upload_tmp_dir = "$uploadIniPath"
upload_max_filesize = 50M
max_file_uploads = 20
date.timezone = "America/Mexico_City"
sys_temp_dir = "$tempIniPath"
extension_dir = "$extensionPath"
cgi.force_redirect = 0
cgi.fix_pathinfo = 1
fastcgi.impersonate = 1

extension=bz2
extension=curl
extension=exif
extension=fileinfo
extension=gd
extension=intl
extension=ldap
extension=mbstring
extension=mysqli
extension=openssl
extension=pdo_mysql
extension=sodium
extension=zip

[Session]
session.save_handler = files
session.save_path = "$sessionIniPath"
session.use_strict_mode = 1
session.cookie_httponly = 1
session.cookie_samesite = Lax

[opcache]
zend_extension=opcache
opcache.enable=1
opcache.enable_cli=0
opcache.memory_consumption=128
opcache.interned_strings_buffer=16
opcache.max_accelerated_files=10000
opcache.revalidate_freq=60
"@

    $phpIniPath = Join-Path $phpCurrentPath 'php.ini'
    Set-Content -LiteralPath $phpIniPath -Value $phpIni -Encoding ASCII

    $phpExe = Join-Path $phpCurrentPath 'php.exe'
    $phpCgi = Join-Path $phpCurrentPath 'php-cgi.exe'
    if (-not (Test-Path -LiteralPath $phpExe) -or -not (Test-Path -LiteralPath $phpCgi)) {
        throw 'La extracción no produjo php.exe y php-cgi.exe.'
    }

    $previousErrorPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $versionOutput = & $phpExe -v 2>&1
    }
    finally {
        $ErrorActionPreference = $previousErrorPreference
    }
    if ($LASTEXITCODE -ne 0 -or ($versionOutput -join "`n") -notmatch [regex]::Escape("PHP $PhpVersion")) {
        throw "PHP no inició con la versión esperada. Salida: $($versionOutput -join ' ')"
    }

    $requiredModules = @('bcmath', 'curl', 'fileinfo', 'gd', 'intl', 'mbstring', 'mysqli', 'openssl', 'pdo_mysql', 'sodium', 'zip', 'Zend OPcache')
    $ErrorActionPreference = 'Continue'
    try {
        $moduleOutput = @(& $phpExe -m 2>&1)
    }
    finally {
        $ErrorActionPreference = $previousErrorPreference
    }
    foreach ($module in $requiredModules) {
        if ($moduleOutput -notcontains $module) {
            throw "PHP no cargó el módulo requerido: $module"
        }
    }

    Write-Host 'Registrando PHP en IIS FastCGI...' -ForegroundColor Cyan
    Add-Type -Path "$env:windir\System32\inetsrv\Microsoft.Web.Administration.dll"
    $serverManager = New-Object Microsoft.Web.Administration.ServerManager
    $configuration = $serverManager.GetApplicationHostConfiguration()

    $fastCgiSection = $configuration.GetSection('system.webServer/fastCgi')
    $fastCgiCollection = $fastCgiSection.GetCollection()
    $fastCgiApplication = $null
    foreach ($item in $fastCgiCollection) {
        if ([string]$item.GetAttributeValue('fullPath') -eq $phpCgi) {
            $fastCgiApplication = $item
            break
        }
    }
    if ($null -eq $fastCgiApplication) {
        $fastCgiApplication = $fastCgiCollection.CreateElement('application')
        $fastCgiApplication.SetAttributeValue('fullPath', $phpCgi)
        $fastCgiCollection.Add($fastCgiApplication) | Out-Null
    }
    $fastCgiApplication.SetAttributeValue('maxInstances', [uint32]2)
    $fastCgiApplication.SetAttributeValue('instanceMaxRequests', [uint32]10000)
    # IIS almacena ambos timeouts como enteros sin signo en segundos, no
    # como objetos TimeSpan (ver IIS_schema.xml de Windows Server).
    $fastCgiApplication.SetAttributeValue('activityTimeout', [uint32]120)
    $fastCgiApplication.SetAttributeValue('requestTimeout', [uint32]120)

    $handlersSection = $configuration.GetSection('system.webServer/handlers')
    $handlersCollection = $handlersSection.GetCollection()
    $handler = $null
    foreach ($item in $handlersCollection) {
        if ([string]$item.GetAttributeValue('name') -eq 'PHP_via_FastCGI') {
            $handler = $item
            break
        }
    }
    $isNewHandler = $false
    if ($null -eq $handler) {
        $handler = $handlersCollection.CreateElement('add')
        $handler.SetAttributeValue('name', 'PHP_via_FastCGI')
        $isNewHandler = $true
    }
    $handler.SetAttributeValue('path', '*.php')
    $handler.SetAttributeValue('verb', 'GET,HEAD,POST,PUT,DELETE,OPTIONS')
    $handler.SetAttributeValue('modules', 'FastCgiModule')
    $handler.SetAttributeValue('scriptProcessor', $phpCgi)
    $handler.SetAttributeValue('resourceType', 'Either')
    $handler.SetAttributeValue('requireAccess', 'Script')
    if ($isNewHandler) {
        # IIS valida los atributos requeridos en AddAt, por lo que el elemento
        # debe estar completamente construido antes de insertarlo.
        $handlersCollection.AddAt(0, $handler) | Out-Null
    }

    $serverManager.CommitChanges()
    $serverManager.Dispose()

    $machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    if (($machinePath -split ';') -notcontains $phpCurrentPath) {
        [Environment]::SetEnvironmentVariable('Path', "$machinePath;$phpCurrentPath", 'Machine')
    }

    Restart-Service W3SVC -Force

    $result = [ordered]@{
        CompletedAt = (Get-Date).ToString('o')
        ComputerName = $env:COMPUTERNAME
        Success = $true
        PhpVersion = $PhpVersion
        PhpPath = $phpCurrentPath
        PhpArchiveSha256 = (Get-FileHash -LiteralPath $phpArchive -Algorithm SHA256).Hash
        LoadedRequiredModules = $requiredModules
        FastCgiMaxInstances = 2
        VisualCppExitCode = $vcProcess.ExitCode
        RestartRequestedByVisualCpp = $vcProcess.ExitCode -eq 3010
        Log = $transcriptPath
    }
    $resultPath = Join-Path $logRoot "03-install-php-$timestamp.json"
    $result | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $resultPath -Encoding UTF8

    Write-Host ''
    Write-Host 'PHP e IIS FastCGI quedaron configurados correctamente.' -ForegroundColor Green
    Write-Host "PHP:              $PhpVersion"
    Write-Host "Resultado:        $resultPath"
    Write-Host "Log:              $transcriptPath"
    Write-Host "Reinicio sugerido:$($result.RestartRequestedByVisualCpp)"
}
finally {
    Stop-Transcript | Out-Null
}
