<# .SYNOPSIS Guest account inventory. .NOTES Read-only. Required delegated Graph scope: User.Read.All. #>
 [CmdletBinding()]
 param(
     [string]$OutputPath = (Join-Path $PSScriptRoot '../../../output/guest-user-audit.csv'),
     [switch]$SkipConnect
 )
 Set-StrictMode -Version Latest
 $ErrorActionPreference = 'Stop'
 . (Join-Path $PSScriptRoot '../../shared/GraphReporting.ps1')
 Start-GraphReport -Scopes @('User.Read.All') -SkipConnect:$SkipConnect
 $items = @(Get-GraphCollection -Uri 'https://graph.microsoft.com/v1.0/users?$select=id,displayName,userPrincipalName,mail,accountEnabled,createdDateTime,externalUserState,userType&$filter=userType eq 'Guest'&$top=999')
 $rows = @($items | ForEach-Object {
     $item = $_
     [pscustomobject]@{DisplayName=$item.displayName;UserPrincipalName=$item.userPrincipalName;Mail=$item.mail;Enabled=$item.accountEnabled;InvitationState=$item.externalUserState;Created=$item.createdDateTime;Id=$item.id}
 })
 Save-GraphReport -Data $rows -OutputPath $OutputPath
