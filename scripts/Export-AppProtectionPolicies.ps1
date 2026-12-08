<#
.SYNOPSIS
  Export iOS app protection policies (settings, targeted apps, assignments) to JSON files.
.NOTES
  Connect-MgGraph -Scopes 'DeviceManagementApps.Read.All','Group.Read.All'
.EXAMPLE
  .\Export-AppProtectionPolicies.ps1 -OutDir .\export
#>
[CmdletBinding()]
param([string] $OutDir = '.\app-protection-export')
New-Item $OutDir -ItemType Directory -Force | Out-Null
$base = 'https://graph.microsoft.com/v1.0/deviceAppManagement/iosManagedAppProtections'
$list = (Invoke-MgGraphRequest -Method GET -Uri $base).value
foreach ($p in $list) {
    $uri  = '{0}/{1}?$expand=apps,assignments' -f $base, $p.id
    $full = Invoke-MgGraphRequest -Method GET -Uri $uri
    $groups = foreach ($a in $full.assignments) {
        $gid = $a.target.groupId
        if ($gid) { (Get-MgGroup -GroupId $gid -ErrorAction SilentlyContinue).DisplayName + " ($($a.target.'@odata.type' -replace '#microsoft.graph.',''))" }
    }
    $full['assignedGroupNames'] = @($groups)
    $file = Join-Path $OutDir (($p.displayName -replace '[^\w\-]', '_') + '.json')
    $full | ConvertTo-Json -Depth 20 | Set-Content $file -Encoding UTF8
    [pscustomobject]@{
        Policy  = $p.displayName
        Apps    = ($full.apps | ForEach-Object { $_.mobileAppIdentifier.bundleId }) -join ', '
        Groups  = $groups -join '; '
        PinRequired = $full.pinRequired
        SaveAsBlocked = $full.saveAsBlocked
        File    = $file
    }
}
