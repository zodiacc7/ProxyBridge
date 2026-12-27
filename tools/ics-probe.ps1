$ErrorActionPreference = "Stop"

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$isAdmin = ([Security.Principal.WindowsPrincipal]$identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$adapters = @(Get-NetAdapter -IncludeHidden | Select-Object Name, InterfaceDescription, InterfaceGuid, ifIndex, Status)
$routes = @(Get-NetRoute -AddressFamily IPv4 -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue | Select-Object InterfaceIndex, InterfaceAlias, NextHop, RouteMetric, State)
$routes6 = @(Get-NetRoute -AddressFamily IPv6 -DestinationPrefix "::/0" -ErrorAction SilentlyContinue | Select-Object InterfaceIndex, InterfaceAlias, NextHop, RouteMetric, State)
$profiles = @(Get-NetConnectionProfile -ErrorAction SilentlyContinue | Select-Object Name, InterfaceAlias, InterfaceIndex, NetworkCategory, IPv4Connectivity, IPv6Connectivity)
$icsService = Get-Service -Name SharedAccess -ErrorAction SilentlyContinue | Select-Object Name, Status, StartType
$connections = @()
$manager = $null

try {
    $manager = New-Object -ComObject HNetCfg.HNetShare

    foreach ($connection in $manager.EnumEveryConnection) {
        try {
            $props = $manager.NetConnectionProps($connection)
            $config = $manager.INetSharingConfigurationForINetConnection($connection)
            $mediaType = [int]$props.MediaType
            $characteristics = [int]$props.Characteristics
            $mediaName = switch ($mediaType) {
                0 { "NCM_NONE" }
                1 { "NCM_DIRECT" }
                2 { "NCM_ISDN" }
                3 { "NCM_LAN" }
                4 { "NCM_PHONE" }
                5 { "NCM_TUNNEL" }
                6 { "NCM_PPPOE" }
                7 { "NCM_BRIDGE" }
                8 { "NCM_SHAREDACCESSHOST_LAN" }
                9 { "NCM_SHAREDACCESSHOST_RAS" }
                default { "UNKNOWN" }
            }
            $enabled = [bool]$config.SharingEnabled
            $sharingType = $null
            if ($enabled) {
                $sharingType = [int]$config.SharingConnectionType
            }

            $connections += [pscustomobject]@{
                Name = [string]$props.Name
                DeviceName = [string]$props.DeviceName
                Guid = [string]$props.Guid
                Status = [int]$props.Status
                MediaType = $mediaName
                MediaTypeValue = $mediaType
                Characteristics = $characteristics
                IncomingOnly = (($characteristics -band 0x20) -ne 0)
                ShareCandidateByDocumentedRules = (($mediaType -in @(1, 2, 3, 4, 5, 6)) -and (($characteristics -band 0x20) -eq 0))
                SharingEnabled = $enabled
                SharingConnectionType = $sharingType
            }
        }
        catch {
            $connections += [pscustomobject]@{
                Error = $_.Exception.Message
            }
        }
    }
}
catch {
    $connections = @([pscustomobject]@{ Error = $_.Exception.Message })
}

[pscustomobject]@{
    CollectedAt = (Get-Date).ToString("o")
    ComputerName = $env:COMPUTERNAME
    IsAdministrator = $isAdmin
    IcsService = $icsService
    NetworkProfiles = $profiles
    Adapters = $adapters
    DefaultRoutesIPv4 = $routes
    DefaultRoutesIPv6 = $routes6
    IcsEnumerationCount = $connections.Count
    IcsConnections = $connections
} | ConvertTo-Json -Depth 6
