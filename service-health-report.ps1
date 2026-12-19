<# .SYNOPSIS Microsoft 365 service health issue inventory. .NOTES Read-only. Required delegated Graph scope: ServiceHealth.Read.All. #>
 [CmdletBinding()]
 param(
     [string]$OutputPath = (Join-Path $PSScriptRoot '../../../output/service-health-report.csv'),
     [switch]$SkipConnect
 )
 Set-StrictMode -Version Latest
 $ErrorActionPreference = 'Stop'
 . (Join-Path $PSScriptRoot '../shared/GraphReporting.ps1')
 Start-GraphReport -Scopes @('ServiceHealth.Read.All') -SkipConnect:$SkipConnect
 $items = @(Get-GraphCollection -Uri 'https://graph.microsoft.com/v1.0/admin/serviceAnnouncement/issues?$top=999')
 $rows = @($items | ForEach-Object {
     $item = $_
     [pscustomobject]@{Title=$item.title;Status=$item.status;Classification=$item.classification;Start=$item.startDateTime;LastModified=$item.lastModifiedDateTime;Id=$item.id}
 })
 Save-GraphReport -Data $rows -OutputPath $OutputPath
