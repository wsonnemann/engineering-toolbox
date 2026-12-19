<# .SYNOPSIS User license assignment inventory. .NOTES Read-only. Required delegated Graph scope: User.Read.All. #>
 [CmdletBinding()]
 param(
     [string]$OutputPath = (Join-Path $PSScriptRoot '../../../output/license-assignment-report.csv'),
     [switch]$SkipConnect
 )
 Set-StrictMode -Version Latest
 $ErrorActionPreference = 'Stop'
 . (Join-Path $PSScriptRoot '../../shared/GraphReporting.ps1')
 Start-GraphReport -Scopes @('User.Read.All') -SkipConnect:$SkipConnect
 $items = @(Get-GraphCollection -Uri 'https://graph.microsoft.com/v1.0/users?$select=id,displayName,userPrincipalName,assignedLicenses&$top=999')
 $rows = @($items | ForEach-Object {
     $item = $_
     [pscustomobject]@{DisplayName=$item.displayName;UPN=$item.userPrincipalName;SkuIds=(@($item.assignedLicenses | ForEach-Object {$_.skuId}) -join '; ');Id=$item.id}
 })
 Save-GraphReport -Data $rows -OutputPath $OutputPath
