<# .SYNOPSIS Active directory role assignment inventory. .NOTES Read-only. Required delegated Graph scope: RoleManagement.Read.Directory. #>
 [CmdletBinding()]
 param(
     [string]$OutputPath = (Join-Path $PSScriptRoot '../../../output/privileged-role-audit.csv'),
     [switch]$SkipConnect
 )
 Set-StrictMode -Version Latest
 $ErrorActionPreference = 'Stop'
 . (Join-Path $PSScriptRoot '../../shared/GraphReporting.ps1')
 Start-GraphReport -Scopes @('RoleManagement.Read.Directory') -SkipConnect:$SkipConnect
 $items = @(Get-GraphCollection -Uri 'https://graph.microsoft.com/v1.0/roleManagement/directory/roleAssignments?$expand=principal,roleDefinition&$top=999')
 $rows = @($items | ForEach-Object {
     $item = $_
     [pscustomobject]@{Role=$item.roleDefinition.displayName;Principal=$item.principal.displayName;PrincipalId=$item.principalId;DirectoryScopeId=$item.directoryScopeId;AssignmentId=$item.id}
 })
 Save-GraphReport -Data $rows -OutputPath $OutputPath
