<# .SYNOPSIS Enterprise application/service principal inventory. .NOTES Read-only. Required delegated Graph scope: Application.Read.All. #>
 [CmdletBinding()]
 param(
     [string]$OutputPath = (Join-Path $PSScriptRoot '../../../output/enterprise-app-audit.csv'),
     [switch]$SkipConnect
 )
 Set-StrictMode -Version Latest
 $ErrorActionPreference = 'Stop'
 . (Join-Path $PSScriptRoot '../../shared/GraphReporting.ps1')
 Start-GraphReport -Scopes @('Application.Read.All') -SkipConnect:$SkipConnect
 $items = @(Get-GraphCollection -Uri 'https://graph.microsoft.com/v1.0/servicePrincipals?$select=id,appId,displayName,accountEnabled,servicePrincipalType,appRoleAssignmentRequired&$top=999')
 $rows = @($items | ForEach-Object {
     $item = $_
     [pscustomobject]@{DisplayName=$item.displayName;AppId=$item.appId;Enabled=$item.accountEnabled;Type=$item.servicePrincipalType;AssignmentRequired=$item.appRoleAssignmentRequired;ObjectId=$item.id}
 })
 Save-GraphReport -Data $rows -OutputPath $OutputPath
