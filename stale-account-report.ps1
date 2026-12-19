<# .SYNOPSIS User sign-in activity report (not a definitive inactivity determination). .NOTES Read-only. Required delegated Graph scope: AuditLog.Read.All. #>
 [CmdletBinding()]
 param(
     [string]$OutputPath = (Join-Path $PSScriptRoot '../../../output/stale-account-report.csv'),
     [switch]$SkipConnect
 )
 Set-StrictMode -Version Latest
 $ErrorActionPreference = 'Stop'
 . (Join-Path $PSScriptRoot '../../shared/GraphReporting.ps1')
 Start-GraphReport -Scopes @('AuditLog.Read.All') -SkipConnect:$SkipConnect
 $items = @(Get-GraphCollection -Uri 'https://graph.microsoft.com/v1.0/users?$select=id,displayName,userPrincipalName,accountEnabled,signInActivity&$top=999')
 $rows = @($items | ForEach-Object {
     $item = $_
     [pscustomobject]@{DisplayName=$item.displayName;UPN=$item.userPrincipalName;Enabled=$item.accountEnabled;LastSuccessfulSignIn=$item.signInActivity.lastSuccessfulSignInDateTime;LastInteractiveAttempt=$item.signInActivity.lastSignInDateTime;Id=$item.id}
 })
 Save-GraphReport -Data $rows -OutputPath $OutputPath
