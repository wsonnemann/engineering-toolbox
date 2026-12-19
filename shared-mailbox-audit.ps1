<#
.SYNOPSIS
    Audits Exchange Online shared mailbox delegation and governance settings.
.DESCRIPTION
    Reports Full Access, Send As, Send on Behalf, archive, retention, and hold data.
    Read-only: no tenant changes are made.
#>
[CmdletBinding()]
param(
    [string]$OutputPath = (Join-Path $PSScriptRoot ("../output/shared-mailbox-audit-{0}.csv" -f (Get-Date -Format "yyyyMMdd-HHmmss"))),
    [switch]$SkipConnect
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Ensure-ParentDirectory { param([string]$Path); $p=Split-Path -Parent $Path; if($p -and -not(Test-Path $p)){New-Item -ItemType Directory -Path $p -Force|Out-Null} }
function Join-Values { param([object]$Value); if($null -eq $Value){return ''}; return (@($Value)|ForEach-Object{[string]$_}) -join '; ' }

if (-not (Get-Module -ListAvailable ExchangeOnlineManagement)) { throw 'ExchangeOnlineManagement is not installed.' }
Import-Module ExchangeOnlineManagement -ErrorAction Stop
$connectedHere=$false
if(-not $SkipConnect){Connect-ExchangeOnline -ShowBanner:$false;$connectedHere=$true}

try {
    $mailboxes = Get-EXOMailbox -RecipientTypeDetails SharedMailbox -ResultSize Unlimited -Properties GrantSendOnBehalfTo,ArchiveStatus,RetentionPolicy,LitigationHoldEnabled,WhenMailboxCreated
    $report = foreach($mailbox in $mailboxes){
        $smtp=[string]$mailbox.PrimarySmtpAddress
        $full=@(); $sendAs=@()
        try { $full = @(Get-EXOMailboxPermission -Identity $smtp -ResultSize Unlimited | Where-Object { -not $_.IsInherited -and -not $_.Deny -and ($_.AccessRights -contains 'FullAccess') -and ([string]$_.User -notmatch 'NT AUTHORITY\\SELF') } | ForEach-Object {[string]$_.User}) } catch { Write-Warning "Full Access lookup failed for $smtp" }
        try { $sendAs = @(Get-EXORecipientPermission -Identity $smtp -ResultSize Unlimited | Where-Object { ($_.AccessRights -contains 'SendAs') -and ([string]$_.Trustee -notmatch 'NT AUTHORITY\\SELF') } | ForEach-Object {[string]$_.Trustee}) } catch { Write-Warning "Send As lookup failed for $smtp" }
        [pscustomobject]@{
            DisplayName=$mailbox.DisplayName; PrimarySmtpAddress=$smtp; ArchiveStatus=[string]$mailbox.ArchiveStatus;
            RetentionPolicy=[string]$mailbox.RetentionPolicy; LitigationHoldEnabled=$mailbox.LitigationHoldEnabled; WhenMailboxCreated=$mailbox.WhenMailboxCreated;
            FullAccessDelegateCount=$full.Count; FullAccessDelegates=Join-Values $full;
            SendAsDelegateCount=$sendAs.Count; SendAsDelegates=Join-Values $sendAs;
            SendOnBehalfDelegateCount=@($mailbox.GrantSendOnBehalfTo).Count; SendOnBehalfDelegates=Join-Values $mailbox.GrantSendOnBehalfTo
        }
    }
    Ensure-ParentDirectory $OutputPath
    $report|Sort-Object DisplayName|Export-Csv $OutputPath -NoTypeInformation -Encoding UTF8
    Write-Host "Audited $($report.Count) shared mailboxes. Exported to $OutputPath"
}
finally { if($connectedHere){Disconnect-ExchangeOnline -Confirm:$false -ErrorAction SilentlyContinue} }
