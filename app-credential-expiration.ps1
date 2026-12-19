<# .SYNOPSIS Reports application secrets/certificates expiring within N days. Read-only. #>
[CmdletBinding()]
param(
 [int]$Days = 30,
 [string]$OutputPath = (Join-Path $PSScriptRoot '../output/app-credential-expiration.csv'),
 [switch]$SkipConnect
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot '../shared/GraphReporting.ps1')
Start-GraphReport -Scopes @('Application.Read.All') -SkipConnect:$SkipConnect
$apps = @(Get-GraphCollection -Uri 'https://graph.microsoft.com/v1.0/applications?$select=id,appId,displayName,passwordCredentials,keyCredentials&$top=999')
$now=[datetimeoffset]::UtcNow; $cutoff=$now.AddDays($Days)
$rows = @(
 foreach ($app in $apps) {
  foreach ($kind in @('passwordCredentials','keyCredentials')) {
   foreach ($credential in @($app[$kind])) {
    if (-not $credential.endDateTime) { continue }
    $end=[datetimeoffset]::Parse([string]$credential.endDateTime)
    if ($end -le $cutoff) {
     [pscustomobject]@{Application=$app.displayName;AppId=$app.appId;CredentialType=$kind;CredentialName=$credential.displayName;ExpiresUtc=$end.UtcDateTime;DaysRemaining=[math]::Floor(($end-$now).TotalDays);ObjectId=$app.id}
    }
   }
  }
 }
)
Save-GraphReport -Data $rows -OutputPath $OutputPath
