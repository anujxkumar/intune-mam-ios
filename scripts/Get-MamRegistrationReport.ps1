<#
.SYNOPSIS
  Report MAM app registrations (which users have which protected apps, versions, last check-in).
.NOTES
  Connect-MgGraph -Scopes 'DeviceManagementApps.Read.All','User.Read.All'
.EXAMPLE
  .\Get-MamRegistrationReport.ps1 -Platform iOS -StaleDays 30 | Export-Csv mam-report.csv -NoTypeInformation
#>
[CmdletBinding()]
param(
    [ValidateSet('iOS','Android','All')] [string] $Platform = 'iOS',
    [int] $StaleDays = 30
)
$uri = 'https://graph.microsoft.com/v1.0/deviceAppManagement/managedAppRegistrations'
$regs = [System.Collections.Generic.List[object]]::new()
do {
    $r = Invoke-MgGraphRequest -Method GET -Uri $uri
    $r.value | ForEach-Object { $regs.Add($_) }
    $uri = $r.'@odata.nextLink'
} while ($uri)

$userCache = @{}
foreach ($g in $regs) {
    $type = $g.'@odata.type' -replace '#microsoft.graph.',''
    if ($Platform -ne 'All' -and $type -notmatch $Platform) { continue }
    if (-not $userCache[$g.userId]) {
        $userCache[$g.userId] = (Get-MgUser -UserId $g.userId -Property UserPrincipalName -ErrorAction SilentlyContinue).UserPrincipalName
    }
    $last = if ($g.lastSyncDateTime) { [datetime]$g.lastSyncDateTime } else { $null }
    [pscustomobject]@{
        User        = $userCache[$g.userId]
        App         = $g.appIdentifier.bundleId
        AppVersion  = $g.applicationVersion
        Device      = $g.deviceName
        DeviceType  = $g.deviceType
        OSVersion   = $g.platformVersion
        LastSync    = $last
        Stale       = ($last -and $last -lt (Get-Date).AddDays(-$StaleDays))
        Type        = $type
    }
}
