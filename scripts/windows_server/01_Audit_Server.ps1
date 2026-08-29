#requires -version 5.1
#requires -RunAsAdministrator

[CmdletBinding()]
param(
    [string]$OutputRoot = 'C:\InventoryFrontDeploy\audit'
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null
$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$reportPath = Join-Path $OutputRoot "server-audit-$timestamp.json"
$transcriptPath = Join-Path $OutputRoot "server-audit-$timestamp.log"

Start-Transcript -Path $transcriptPath -Force | Out-Null

function Invoke-SafeCheck {
    param(
        [Parameter(Mandatory)] [scriptblock]$Action,
        $Fallback = $null
    )

    try {
        & $Action
    }
    catch {
        [pscustomobject]@{
            Error = $_.Exception.Message
            Fallback = $Fallback
        }
    }
}

try {
    Write-Host 'Auditando Windows Server...' -ForegroundColor Cyan

    $operatingSystem = Get-CimInstance Win32_OperatingSystem
    $computerSystem = Get-CimInstance Win32_ComputerSystem
    $processors = @(Get-CimInstance Win32_Processor)
    $logicalDisks = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object {
        [pscustomobject]@{
            DeviceId = $_.DeviceId
            SizeGB = [math]::Round($_.Size / 1GB, 2)
            FreeGB = [math]::Round($_.FreeSpace / 1GB, 2)
            FreePercent = if ($_.Size) { [math]::Round(($_.FreeSpace / $_.Size) * 100, 1) } else { 0 }
        }
    })

    $network = Invoke-SafeCheck {
        @(Get-NetIPAddress -AddressFamily IPv4 | Where-Object {
            $_.IPAddress -notlike '127.*' -and $_.AddressState -eq 'Preferred'
        } | Select-Object InterfaceAlias, IPAddress, PrefixLength)
    }

    $networkProfiles = Invoke-SafeCheck {
        @(Get-NetConnectionProfile | Select-Object InterfaceAlias, Name, NetworkCategory, IPv4Connectivity)
    }

    $dnsServers = Invoke-SafeCheck {
        @(Get-DnsClientServerAddress -AddressFamily IPv4 | Where-Object { $_.ServerAddresses } |
            Select-Object InterfaceAlias, ServerAddresses)
    }

    $features = Invoke-SafeCheck {
        Import-Module ServerManager
        @(Get-WindowsFeature | Where-Object Installed | Select-Object Name, DisplayName)
    }

    $relevantServiceNames = @('W3SVC', 'WAS', 'WinRM', 'MariaDB', 'MySQL80')
    $services = @($relevantServiceNames | ForEach-Object {
        $service = Get-Service -Name $_ -ErrorAction SilentlyContinue
        if ($service) {
            [pscustomobject]@{
                Name = $service.Name
                DisplayName = $service.DisplayName
                Status = $service.Status.ToString()
                StartType = $service.StartType.ToString()
            }
        }
    })

    $listeningPorts = Invoke-SafeCheck {
        @(Get-NetTCPConnection -State Listen | Where-Object {
            $_.LocalPort -in @(80, 443, 3306, 3307, 3389, 5080, 5985, 5986, 8080, 8081)
        } | ForEach-Object {
            $process = Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue
            [pscustomobject]@{
                LocalAddress = $_.LocalAddress
                LocalPort = $_.LocalPort
                ProcessId = $_.OwningProcess
                ProcessName = if ($process) { $process.ProcessName } else { $null }
            }
        })
    }

    $installedSoftware = Invoke-SafeCheck {
        $registryPaths = @(
            'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
            'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
        )
        @(Get-ItemProperty $registryPaths -ErrorAction SilentlyContinue | Where-Object {
            $_.DisplayName -match 'PHP|MariaDB|MySQL|IIS URL Rewrite|Visual C\+\+|GLPI'
        } | Select-Object DisplayName, DisplayVersion, Publisher, InstallLocation)
    }

    $sessionManagerState = Get-ItemProperty `
        'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' `
        -ErrorAction SilentlyContinue
    $pendingReboot = [ordered]@{
        ComponentBasedServicing = Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'
        WindowsUpdate = Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
        PendingFileRenameOperations = $null -ne $sessionManagerState.PendingFileRenameOperations
    }

    $internetChecks = [ordered]@{}
    foreach ($uri in @('https://www.glpi-project.org', 'https://windows.php.net')) {
        $internetChecks[$uri] = Invoke-SafeCheck {
            $response = Invoke-WebRequest -Uri $uri -Method Head -UseBasicParsing -TimeoutSec 15
            [pscustomobject]@{ StatusCode = [int]$response.StatusCode; Reachable = $true }
        }
    }

    $report = [ordered]@{
        AuditVersion = '1.0'
        GeneratedAt = (Get-Date).ToString('o')
        ComputerName = $env:COMPUTERNAME
        Domain = $computerSystem.Domain
        PartOfDomain = $computerSystem.PartOfDomain
        PowerShellVersion = $PSVersionTable.PSVersion.ToString()
        TimeZone = (Get-TimeZone).Id
        OperatingSystem = [ordered]@{
            Caption = $operatingSystem.Caption
            Version = $operatingSystem.Version
            BuildNumber = $operatingSystem.BuildNumber
            LastBootUpTime = $operatingSystem.LastBootUpTime
        }
        Hardware = [ordered]@{
            Manufacturer = $computerSystem.Manufacturer
            Model = $computerSystem.Model
            PhysicalMemoryGB = [math]::Round($computerSystem.TotalPhysicalMemory / 1GB, 2)
            ProcessorCount = $processors.Count
            Cores = ($processors | Measure-Object NumberOfCores -Sum).Sum
            LogicalProcessors = ($processors | Measure-Object NumberOfLogicalProcessors -Sum).Sum
            ProcessorNames = @($processors.Name)
        }
        Disks = $logicalDisks
        Network = $network
        NetworkProfiles = $networkProfiles
        DnsServers = $dnsServers
        InstalledWindowsFeatures = $features
        RelevantServices = $services
        RelevantListeningPorts = $listeningPorts
        RelevantInstalledSoftware = $installedSoftware
        PendingReboot = $pendingReboot
        InternetChecks = $internetChecks
        ExistingPaths = [ordered]@{
            Inetpub = Test-Path 'C:\inetpub'
            Glpi = Test-Path 'C:\inetpub\glpi'
            InventoryFront = Test-Path 'C:\inetpub\inventoryfront'
            Php = Test-Path 'C:\PHP'
            MariaDb = Test-Path 'C:\Program Files\MariaDB 10.11'
        }
    }

    $report | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $reportPath -Encoding UTF8

    Write-Host ''
    Write-Host 'Auditoría terminada.' -ForegroundColor Green
    Write-Host "Reporte: $reportPath"
    Write-Host "Log:     $transcriptPath"
    Write-Host ''
    Write-Host 'Resumen:' -ForegroundColor Cyan
    Write-Host "  Equipo:       $($report.ComputerName)"
    Write-Host "  OS:           $($report.OperatingSystem.Caption) build $($report.OperatingSystem.BuildNumber)"
    Write-Host "  RAM:          $($report.Hardware.PhysicalMemoryGB) GB"
    Write-Host "  CPU:          $($report.Hardware.Cores) core(s), $($report.Hardware.LogicalProcessors) lógico(s)"
    Write-Host "  Dominio:      $($report.Domain)"
    Write-Host "  Reinicio:     $($pendingReboot.Values -contains $true)"
    Write-Host "  Discos:       $($logicalDisks.Count)"
    Write-Host "  Puertos clave:$(@($listeningPorts).Count)"
}
finally {
    Stop-Transcript | Out-Null
}
