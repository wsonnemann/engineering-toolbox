<#
.SYNOPSIS
    Exports Exchange Online distribution group governance and membership reports.
.DESCRIPTION
    Creates a group summary and, optionally, a second member-level CSV.
    Read-only: no tenant changes are made.
#>
[CmdletBinding()]
param(
    [string]$OutputPath = (Join-Path $PSScriptRoot ("../output/distribution-groups-{0}.csv" -f (Get-Date -Format "yyyyMMdd-HHmmss"))),
    [switch]$IncludeMembers,
    [switch]$SkipConnect
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
function Ensure-ParentDirectory{param([string]$Path);$p=Split-Path -Parent $Path;if($p -and -not(Test-Path $p)){New-Item -ItemType Directory -Path $p -Force|Out-Null}}
if(-not(Get-Module -ListAvailable ExchangeOnlineManagement)){throw 'ExchangeOnlineManagement is not installed.'}
Import-Module ExchangeOnlineManagement -ErrorAction Stop
$connectedHere=$false
if(-not $SkipConnect){Connect-ExchangeOnline -ShowBanner:$false;$connectedHere=$true}
try{
    $groups=Get-DistributionGroup -ResultSize Unlimited
    $memberRows=[System.Collections.Generic.List[object]]::new()
    $summary=foreach($group in $groups){
        $members=@()
        try{$members=@(Get-DistributionGroupMember -Identity $group.Identity -ResultSize Unlimited)}catch{Write-Warning "Membership lookup failed for $($group.DisplayName)"}
        if($IncludeMembers){foreach($member in $members){$memberRows.Add([pscustomobject]@{GroupDisplayName=$group.DisplayName;GroupPrimarySmtpAddress=[string]$group.PrimarySmtpAddress;MemberDisplayName=$member.DisplayName;MemberPrimarySmtpAddress=[string]$member.PrimarySmtpAddress;MemberRecipientType=[string]$member.RecipientType;MemberRecipientTypeDetails=[string]$member.RecipientTypeDetails})}}
        [pscustomobject]@{DisplayName=$group.DisplayName;Alias=$group.Alias;PrimarySmtpAddress=[string]$group.PrimarySmtpAddress;RecipientTypeDetails=[string]$group.RecipientTypeDetails;ManagedBy=(($group.ManagedBy|ForEach-Object{[string]$_})-join '; ');MemberCount=$members.Count;RequireSenderAuthenticationEnabled=$group.RequireSenderAuthenticationEnabled;ModerationEnabled=$group.ModerationEnabled;HiddenFromAddressListsEnabled=$group.HiddenFromAddressListsEnabled}
    }
    Ensure-ParentDirectory $OutputPath
    $summary|Sort-Object DisplayName|Export-Csv $OutputPath -NoTypeInformation -Encoding UTF8
    Write-Host "Exported $($summary.Count) groups to $OutputPath"
    if($IncludeMembers){$dir=Split-Path -Parent $OutputPath;$base=[IO.Path]::GetFileNameWithoutExtension($OutputPath);$membersPath=Join-Path $dir "$base-members.csv";$memberRows|Export-Csv $membersPath -NoTypeInformation -Encoding UTF8;Write-Host "Exported $($memberRows.Count) membership records to $membersPath"}
}
finally{if($connectedHere){Disconnect-ExchangeOnline -Confirm:$false -ErrorAction SilentlyContinue}}
