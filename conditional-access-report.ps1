<# .SYNOPSIS Conditional Access policy inventory. .NOTES Read-only. Required delegated Graph scope: Policy.Read.All. #>
 [CmdletBinding()]
 param(
     [string]$OutputPath = (Join-Path $PSScriptRoot '../../../output/conditional-access-report.csv'),
     [switch]$SkipConnect
 )
 Set-StrictMode -Version Latest
 $ErrorActionPreference = 'Stop'
 . (Join-Path $PSScriptRoot '../../shared/GraphReporting.ps1')
 Start-GraphReport -Scopes @('Policy.Read.All') -SkipConnect:$SkipConnect
 $items = @(Get-GraphCollection -Uri 'https://graph.microsoft.com/v1.0/identity/conditionalAccess/policies?$top=999')
 $rows = @($items | ForEach-Object {
     $item = $_
     [pscustomobject]@{Name=$item.displayName;State=$item.state;Created=$item.createdDateTime;Modified=$item.modifiedDateTime;ConditionsJson=(ConvertTo-JsonCompact $item.conditions);GrantControlsJson=(ConvertTo-JsonCompact $item.grantControls);Id=$item.id}
 })
 Save-GraphReport -Data $rows -OutputPath $OutputPath
