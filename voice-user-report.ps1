<#
.SYNOPSIS
    Exports a Microsoft Teams Phone user configuration report.
.DESCRIPTION
    Reports voice-related Teams user properties. By default, limits results to
    users whose FeatureTypes include PhoneSystem. Read-only.
#>
[CmdletBinding()]
param(
    [string]$OutputPath = (Join-Path $PSScriptRoot ("../output/teams-voice-users-{0}.csv" -f (Get-Date -Format "yyyyMMdd-HHmmss"))),
    [switch]$AllUsers,
    [switch]$SkipConnect
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
function Ensure-ParentDirectory{param([string]$Path);$p=Split-Path -Parent $Path;if($p -and -not(Test-Path $p)){New-Item -ItemType Directory -Path $p -Force|Out-Null}}
function Get-SafeProperty{param([object]$Object,[string]$Name);$prop=$Object.PSObject.Properties[$Name];if($prop){return $prop.Value};return $null}
if(-not(Get-Module -ListAvailable MicrosoftTeams)){throw 'MicrosoftTeams is not installed. Install-Module MicrosoftTeams -Scope CurrentUser'}
Import-Module MicrosoftTeams -ErrorAction Stop
$connectedHere=$false
if(-not $SkipConnect){Connect-MicrosoftTeams|Out-Null;$connectedHere=$true}
try{
    if($AllUsers){$users=Get-CsOnlineUser}else{$users=Get-CsOnlineUser -Filter "FeatureTypes -Contains 'PhoneSystem'"}
    $report=foreach($user in $users){[pscustomobject]@{DisplayName=Get-SafeProperty $user 'DisplayName';UserPrincipalName=Get-SafeProperty $user 'UserPrincipalName';AccountType=Get-SafeProperty $user 'AccountType';LineURI=Get-SafeProperty $user 'LineURI';EnterpriseVoiceEnabled=Get-SafeProperty $user 'EnterpriseVoiceEnabled';OnlineVoiceRoutingPolicy=Get-SafeProperty $user 'OnlineVoiceRoutingPolicy';TeamsCallingPolicy=Get-SafeProperty $user 'TeamsCallingPolicy';TenantDialPlan=Get-SafeProperty $user 'TenantDialPlan';UsageLocation=Get-SafeProperty $user 'UsageLocation';FeatureTypes=((Get-SafeProperty $user 'FeatureTypes') -join '; ')}}
    Ensure-ParentDirectory $OutputPath
    $report|Sort-Object DisplayName|Export-Csv $OutputPath -NoTypeInformation -Encoding UTF8
    Write-Host "Exported $($report.Count) Teams voice user records to $OutputPath"
}
finally{if($connectedHere){Disconnect-MicrosoftTeams -ErrorAction SilentlyContinue}}
