<# .SYNOPSIS App registration and credential expiration inventory. .NOTES Read-only. Required delegated Graph scope: Application.Read.All. #>
 [CmdletBinding()]
 param(
     [string]$OutputPath = (Join-Path $PSScriptRoot '../../../output/app-registration-audit.csv'),
     [switch]$SkipConnect
 )
 Set-StrictMode -Version Latest
 $ErrorActionPreference = 'Stop'
 . (Join-Path $PSScriptRoot '../../shared/GraphReporting.ps1')
 Start-GraphReport -Scopes @('Application.Read.All') -SkipConnect:$SkipConnect
 $items = @(Get-GraphCollection -Uri 'https://graph.microsoft.com/v1.0/applications?$select=id,appId,displayName,passwordCredentials,keyCredentials,createdDateTime&$top=999')
 $rows = @($items | ForEach-Object {
     $item = $_
     [pscustomobject]@{DisplayName=$item.displayName;AppId=$item.appId;Created=$item.createdDateTime;SecretExpirations=(@($item.passwordCredentials | ForEach-Object {$_.endDateTime}) -join '; ');CertificateExpirations=(@($item.keyCredentials | ForEach-Object {$_.endDateTime}) -join '; ');ObjectId=$item.id}
 })
 Save-GraphReport -Data $rows -OutputPath $OutputPath
