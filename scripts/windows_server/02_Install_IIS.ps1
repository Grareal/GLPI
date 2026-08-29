#requires -version 5.1
#requires -RunAsAdministrator

[CmdletBinding()]
param(
    [string]$DeployRoot = 'C:\InventoryFrontDeploy',
    [string]$WebRoot = 'C:\inetpub',
    [string]$DataRoot = 'D:\InventoryFrontData',
    [string]$BackupRoot = 'D:\InventoryFrontBackups'
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$logRoot = Join-Path $DeployRoot 'logs'
New-Item -ItemType Directory -Path $logRoot -Force | Out-Null
$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$transcriptPath = Join-Path $logRoot "02-install-iis-$timestamp.log"
Start-Transcript -Path $transcriptPath -Force | Out-Null

try {
    Write-Host 'Instalando componentes IIS para GLPI y Flutter Web...' -ForegroundColor Cyan

    $sessionManagerState = Get-ItemProperty `
        'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' `
        -ErrorAction SilentlyContinue
    $pendingReboot =
        (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') -or
        (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') -or
        ($null -ne $sessionManagerState.PendingFileRenameOperations)

    if ($pendingReboot) {
        throw 'El servidor tiene un reinicio pendiente. No se instalará IIS hasta contar con una ventana de mantenimiento y reiniciar de forma autorizada.'
    }

    Import-Module ServerManager

    $requiredFeatures = @(
        'Web-Server',
        'Web-WebServer',
        'Web-Common-Http',
        'Web-Default-Doc',
        'Web-Http-Errors',
        'Web-Static-Content',
        'Web-Health',
        'Web-Http-Logging',
        'Web-Request-Monitor',
        'Web-Performance',
        'Web-Stat-Compression',
        'Web-Dyn-Compression',
        'Web-Security',
        'Web-Filtering',
        'Web-App-Dev',
        'Web-CGI',
        'Web-Mgmt-Tools',
        'Web-Mgmt-Console'
    )

    $unknownFeatures = @($requiredFeatures | Where-Object {
        -not (Get-WindowsFeature -Name $_ -ErrorAction SilentlyContinue)
    })
    if ($unknownFeatures.Count -gt 0) {
        throw "Windows no reconoce estas características: $($unknownFeatures -join ', ')"
    }

    $installation = Install-WindowsFeature -Name $requiredFeatures -IncludeManagementTools
    if (-not $installation.Success) {
        throw 'Windows no confirmó la instalación correcta de IIS.'
    }

    $paths = @(
        $DeployRoot,
        $logRoot,
        (Join-Path $DeployRoot 'downloads'),
        (Join-Path $DeployRoot 'packages'),
        (Join-Path $DeployRoot 'scripts'),
        (Join-Path $WebRoot 'glpi'),
        (Join-Path $WebRoot 'inventoryfront'),
        $DataRoot,
        (Join-Path $DataRoot 'mariadb'),
        (Join-Path $DataRoot 'glpi-files'),
        $BackupRoot
    )

    foreach ($path in $paths) {
        New-Item -ItemType Directory -Path $path -Force | Out-Null
    }

    Set-Service -Name W3SVC -StartupType Automatic
    Set-Service -Name WAS -StartupType Automatic
    Start-Service -Name WAS
    Start-Service -Name W3SVC

    Import-Module WebAdministration
    if (Test-Path 'IIS:\Sites\Default Web Site') {
        Stop-Website -Name 'Default Web Site' -ErrorAction SilentlyContinue
        Set-ItemProperty 'IIS:\Sites\Default Web Site' -Name serverAutoStart -Value $false
    }

    $featureResult = @($requiredFeatures | ForEach-Object {
        $feature = Get-WindowsFeature -Name $_
        [pscustomobject]@{
            Name = $feature.Name
            Installed = $feature.Installed
        }
    })

    $result = [ordered]@{
        CompletedAt = (Get-Date).ToString('o')
        ComputerName = $env:COMPUTERNAME
        Success = -not ($featureResult.Installed -contains $false)
        RestartNeeded = $installation.RestartNeeded.ToString()
        Features = $featureResult
        Paths = $paths
        DefaultWebSiteStopped = $true
        Log = $transcriptPath
    }

    $resultPath = Join-Path $logRoot "02-install-iis-$timestamp.json"
    $result | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $resultPath -Encoding UTF8

    Write-Host ''
    Write-Host 'IIS y directorios base quedaron preparados.' -ForegroundColor Green
    Write-Host "Resultado:       $resultPath"
    Write-Host "Log:             $transcriptPath"
    Write-Host "Reinicio pedido: $($installation.RestartNeeded)"
    Write-Host 'El sitio IIS predeterminado quedó detenido hasta configurar GLPI.'
}
finally {
    Stop-Transcript | Out-Null
}
