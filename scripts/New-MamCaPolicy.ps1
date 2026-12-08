<#
.SYNOPSIS
  Create the "require app protection policy on iOS" Conditional Access policy in report-only mode.
.NOTES
  Connect-MgGraph -Scopes 'Policy.ReadWrite.ConditionalAccess','Policy.Read.All','Group.Read.All','User.Read.All'
  "compliantApplication" is the Graph name of the "Require app protection policy" grant.
.EXAMPLE
  .\New-MamCaPolicy.ps1 -GroupName MAM-iOS-Users -BreakGlassUpn bg1@contoso.com,bg2@contoso.com -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)] [string] $GroupName,
    [Parameter(Mandatory)] [string[]] $BreakGlassUpn,
    [string] $Template = (Join-Path $PSScriptRoot '..\policies\ca-require-app-protection-ios.json')
)
$group = Get-MgGroup -Filter "displayName eq '$GroupName'"
if (@($group).Count -ne 1) { throw "Group '$GroupName' not found or not unique." }
$bg = foreach ($u in $BreakGlassUpn) { (Get-MgUser -UserId $u -ErrorAction Stop).Id }

$body = Get-Content $Template -Raw | ConvertFrom-Json -AsHashtable
$body.conditions.users.includeGroups = @($group.Id)
$body.conditions.users.excludeUsers  = @($bg)

$existing = Get-MgIdentityConditionalAccessPolicy -All | Where-Object DisplayName -eq $body.displayName
if ($existing) { Write-Warning "A policy named '$($body.displayName)' already exists ($($existing.Id)). Nothing created."; return }

if ($PSCmdlet.ShouldProcess($body.displayName, 'Create CA policy (report-only)')) {
    $p = New-MgIdentityConditionalAccessPolicy -BodyParameter $body
    "Created $($p.DisplayName) [$($p.Id)] state=$($p.State). Review sign-in logs for a week before switching it On."
}
