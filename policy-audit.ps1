<#
.SYNOPSIS
    Audits Microsoft Teams Phone routing, gateways, dial plans, and calling policies.
.DESCRIPTION
    Exports configuration reports plus conservative review findings. Read-only.
#>
[CmdletBinding()]
param(
    [string]$OutputDirectory=(Join-Path $PSScriptRoot '../output'),
    [string]$Prefix=("teams-policy-audit-{0}" -f (Get-Date -Format 'yyyyMMdd-HHmmss')),
    [switch]$SkipConnect
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
function Get-SafeProperty{param([object]$Object,[string]$Name);$prop=$Object.PSObject.Properties[$Name];if($prop){return $prop.Value};return $null}
function Join-Values{param([object]$Value);if($null -eq $Value){return ''};return (@($Value)|ForEach-Object{[string]$_}) -join '; '}
if(-not(Test-Path $OutputDirectory)){New-Item -ItemType Directory -Path $OutputDirectory -Force|Out-Null}
if(-not(Get-Module -ListAvailable MicrosoftTeams)){throw 'MicrosoftTeams is not installed.'}
Import-Module MicrosoftTeams -ErrorAction Stop
$connectedHere=$false
if(-not $SkipConnect){Connect-MicrosoftTeams|Out-Null;$connectedHere=$true}
try{
    $voicePolicies=@(Get-CsOnlineVoiceRoutingPolicy);$voiceRoutes=@(Get-CsOnlineVoiceRoute);$gateways=@(Get-CsOnlinePSTNGateway);$dialPlans=@(Get-CsTenantDialPlan);$callingPolicies=@(Get-CsTeamsCallingPolicy)
    $vp=foreach($p in $voicePolicies){[pscustomobject]@{Identity=Get-SafeProperty $p 'Identity';Description=Get-SafeProperty $p 'Description';OnlinePstnUsages=Join-Values (Get-SafeProperty $p 'OnlinePstnUsages');RouteType=Get-SafeProperty $p 'RouteType'}}
    $vr=foreach($r in $voiceRoutes){[pscustomobject]@{Identity=Get-SafeProperty $r 'Identity';Description=Get-SafeProperty $r 'Description';Priority=Get-SafeProperty $r 'Priority';NumberPattern=Get-SafeProperty $r 'NumberPattern';OnlinePstnUsages=Join-Values (Get-SafeProperty $r 'OnlinePstnUsages');OnlinePstnGatewayList=Join-Values (Get-SafeProperty $r 'OnlinePstnGatewayList')}}
    $gw=foreach($g in $gateways){[pscustomobject]@{Identity=Get-SafeProperty $g 'Identity';Enabled=Get-SafeProperty $g 'Enabled';SipSignalingPort=Get-SafeProperty $g 'SipSignalingPort';ForwardCallHistory=Get-SafeProperty $g 'ForwardCallHistory';ForwardPai=Get-SafeProperty $g 'ForwardPai';SendSipOptions=Get-SafeProperty $g 'SendSipOptions';MediaBypass=Get-SafeProperty $g 'MediaBypass';MaxConcurrentSessions=Get-SafeProperty $g 'MaxConcurrentSessions'}}
    $dp=foreach($p in $dialPlans){$rules=Get-SafeProperty $p 'NormalizationRules';[pscustomobject]@{Identity=Get-SafeProperty $p 'Identity';SimpleName=Get-SafeProperty $p 'SimpleName';Description=Get-SafeProperty $p 'Description';NormalizationRuleCount=@($rules).Count;NormalizationRules=Join-Values (@($rules)|ForEach-Object{$_.Name})}}
    $cp=foreach($p in $callingPolicies){[pscustomobject]@{Identity=Get-SafeProperty $p 'Identity';AllowPrivateCalling=Get-SafeProperty $p 'AllowPrivateCalling';AllowCallForwardingToPhone=Get-SafeProperty $p 'AllowCallForwardingToPhone';AllowCallForwardingToUser=Get-SafeProperty $p 'AllowCallForwardingToUser';AllowDelegation=Get-SafeProperty $p 'AllowDelegation';AllowVoicemail=Get-SafeProperty $p 'AllowVoicemail';AllowCloudRecordingForCalls=Get-SafeProperty $p 'AllowCloudRecordingForCalls';PreventTollBypass=Get-SafeProperty $p 'PreventTollBypass';SpamFilteringEnabledType=Get-SafeProperty $p 'SpamFilteringEnabledType'}}
    $findings=[System.Collections.Generic.List[object]]::new()
    foreach($r in $voiceRoutes){if(@(Get-SafeProperty $r 'OnlinePstnGatewayList').Count -eq 0){$findings.Add([pscustomobject]@{Severity='Review';Category='VoiceRoute';Object=Get-SafeProperty $r 'Identity';Finding='Voice route has no PSTN gateway assigned.'})}}
    foreach($g in $gateways){if((Get-SafeProperty $g 'Enabled') -eq $false){$findings.Add([pscustomobject]@{Severity='Info';Category='PSTNGateway';Object=Get-SafeProperty $g 'Identity';Finding='PSTN gateway is disabled. Confirm whether this is intentional.'})}}
    foreach($p in $dialPlans){if(@(Get-SafeProperty $p 'NormalizationRules').Count -eq 0){$findings.Add([pscustomobject]@{Severity='Review';Category='DialPlan';Object=Get-SafeProperty $p 'Identity';Finding='Tenant dial plan contains no normalization rules.'})}}
    foreach($p in $voicePolicies){if(@(Get-SafeProperty $p 'OnlinePstnUsages').Count -eq 0){$findings.Add([pscustomobject]@{Severity='Review';Category='VoiceRoutingPolicy';Object=Get-SafeProperty $p 'Identity';Finding='Voice routing policy contains no PSTN usages.'})}}
    $vp|Export-Csv (Join-Path $OutputDirectory "$Prefix-voice-routing-policies.csv") -NoTypeInformation -Encoding UTF8;$vr|Export-Csv (Join-Path $OutputDirectory "$Prefix-voice-routes.csv") -NoTypeInformation -Encoding UTF8;$gw|Export-Csv (Join-Path $OutputDirectory "$Prefix-pstn-gateways.csv") -NoTypeInformation -Encoding UTF8;$dp|Export-Csv (Join-Path $OutputDirectory "$Prefix-dial-plans.csv") -NoTypeInformation -Encoding UTF8;$cp|Export-Csv (Join-Path $OutputDirectory "$Prefix-calling-policies.csv") -NoTypeInformation -Encoding UTF8;$findings|Export-Csv (Join-Path $OutputDirectory "$Prefix-findings.csv") -NoTypeInformation -Encoding UTF8
    Write-Host "Teams Phone policy audit complete. Findings: $($findings.Count). Output: $OutputDirectory"
}
finally{if($connectedHere){Disconnect-MicrosoftTeams -ErrorAction SilentlyContinue}}
