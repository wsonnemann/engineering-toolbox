<#
.SYNOPSIS
    Exports Microsoft Teams Call Queue configuration.
.DESCRIPTION
    Retrieves Call Queues with paging and exports selected operational settings.
    Read-only: no tenant changes are made.
#>
[CmdletBinding()]
param(
    [string]$OutputPath = (Join-Path $PSScriptRoot ("../output/teams-call-queues-{0}.csv" -f (Get-Date -Format "yyyyMMdd-HHmmss"))),
    [ValidateRange(1,500)][int]$PageSize=100,
    [switch]$SkipConnect
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
function Ensure-ParentDirectory{param([string]$Path);$p=Split-Path -Parent $Path;if($p -and -not(Test-Path $p)){New-Item -ItemType Directory -Path $p -Force|Out-Null}}
function Get-SafeProperty{param([object]$Object,[string]$Name);$prop=$Object.PSObject.Properties[$Name];if($prop){return $prop.Value};return $null}
function Get-CollectionCount{param([object]$Value);if($null -eq $Value){return 0};return @($Value).Count}
if(-not(Get-Module -ListAvailable MicrosoftTeams)){throw 'MicrosoftTeams is not installed.'}
Import-Module MicrosoftTeams -ErrorAction Stop
$connectedHere=$false
if(-not $SkipConnect){Connect-MicrosoftTeams|Out-Null;$connectedHere=$true}
try{
    $queues=[System.Collections.Generic.List[object]]::new();$skip=0
    do{$page=@(Get-CsCallQueue -First $PageSize -Skip $skip);foreach($queue in $page){$queues.Add($queue)};$skip+=$page.Count}while($page.Count -eq $PageSize)
    $report=foreach($queue in $queues){$users=Get-SafeProperty $queue 'Users';$agents=Get-SafeProperty $queue 'Agents';$dls=Get-SafeProperty $queue 'DistributionLists';$ras=Get-SafeProperty $queue 'OboResourceAccountIds';[pscustomobject]@{Name=Get-SafeProperty $queue 'Name';Identity=Get-SafeProperty $queue 'Identity';RoutingMethod=Get-SafeProperty $queue 'RoutingMethod';AgentAlertTime=Get-SafeProperty $queue 'AgentAlertTime';AllowOptOut=Get-SafeProperty $queue 'AllowOptOut';PresenceBasedRouting=Get-SafeProperty $queue 'PresenceBasedRouting';ConferenceMode=Get-SafeProperty $queue 'ConferenceMode';OverflowThreshold=Get-SafeProperty $queue 'OverflowThreshold';OverflowAction=Get-SafeProperty $queue 'OverflowAction';TimeoutThreshold=Get-SafeProperty $queue 'TimeoutThreshold';TimeoutAction=Get-SafeProperty $queue 'TimeoutAction';LanguageId=Get-SafeProperty $queue 'LanguageId';ChannelId=Get-SafeProperty $queue 'ChannelId';UserCount=Get-CollectionCount $users;AgentCount=Get-CollectionCount $agents;DistributionListCount=Get-CollectionCount $dls;ResourceAccountCount=Get-CollectionCount $ras}}
    Ensure-ParentDirectory $OutputPath
    $report|Sort-Object Name|Export-Csv $OutputPath -NoTypeInformation -Encoding UTF8
    Write-Host "Exported $($report.Count) Teams Call Queue records to $OutputPath"
}
finally{if($connectedHere){Disconnect-MicrosoftTeams -ErrorAction SilentlyContinue}}
