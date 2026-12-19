<# .SYNOPSIS Exports Teams Phone auto attendant configurations. Read-only. #>
[CmdletBinding()]
param([string]$OutputPath=(Join-Path $PSScriptRoot '../../output/auto-attendant-report.csv'),[switch]$SkipConnect)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
Import-Module MicrosoftTeams -ErrorAction Stop
if (-not $SkipConnect) { Connect-MicrosoftTeams -ErrorAction Stop | Out-Null }
$items = @(Get-CsAutoAttendant)
$rows = @($items | ForEach-Object {
 [pscustomobject]@{Name=$_.Name;Identity=$_.Identity;LanguageId=$_.LanguageId;TimeZoneId=$_.TimeZoneId;DefaultCallFlowName=$_.DefaultCallFlow.Name;CallFlowCount=@($_.CallFlows).Count;ScheduleCount=@($_.Schedules).Count}
})
$folder=Split-Path -Parent $OutputPath
if ($folder -and -not (Test-Path $folder)) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
if ($rows.Count) { $rows | Export-Csv -NoTypeInformation -Encoding utf8 -Path $OutputPath; Write-Host "Exported $($rows.Count) auto attendants." } else { Write-Warning 'No auto attendants returned.' }
