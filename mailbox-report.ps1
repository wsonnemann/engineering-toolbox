<#
.SYNOPSIS
    Exports an Exchange Online mailbox inventory report.
.DESCRIPTION
    Retrieves mailbox configuration with Get-EXOMailbox and optionally enriches
    each record with mailbox statistics. Read-only: no tenant changes are made.
#>
[CmdletBinding()]
param(
    [string]$OutputPath = (Join-Path $PSScriptRoot ("../output/mailbox-report-{0}.csv" -f (Get-Date -Format "yyyyMMdd-HHmmss"))),
    [switch]$IncludeShared,
    [switch]$IncludeStatistics,
    [switch]$SkipConnect
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Ensure-ParentDirectory {
    param([Parameter(Mandatory)][string]$Path)
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
}

if (-not (Get-Module -ListAvailable -Name ExchangeOnlineManagement)) {
    throw "ExchangeOnlineManagement is not installed. Install-Module ExchangeOnlineManagement -Scope CurrentUser"
}
Import-Module ExchangeOnlineManagement -ErrorAction Stop

$connectedHere = $false
if (-not $SkipConnect) { Connect-ExchangeOnline -ShowBanner:$false; $connectedHere = $true }

try {
    $types = @('UserMailbox')
    if ($IncludeShared) { $types += @('SharedMailbox','RoomMailbox','EquipmentMailbox') }

    $mailboxes = Get-EXOMailbox -ResultSize Unlimited -RecipientTypeDetails $types -Properties @(
        'DisplayName','UserPrincipalName','PrimarySmtpAddress','RecipientTypeDetails','ArchiveStatus',
        'RetentionPolicy','LitigationHoldEnabled','WhenMailboxCreated','ExternalDirectoryObjectId',
        'ProhibitSendQuota','ProhibitSendReceiveQuota'
    )

    $report = foreach ($mailbox in $mailboxes) {
        $stats = $null
        if ($IncludeStatistics) {
            try { $stats = Get-EXOMailboxStatistics -PrimarySmtpAddress $mailbox.PrimarySmtpAddress }
            catch { Write-Warning "Statistics failed for $($mailbox.PrimarySmtpAddress): $($_.Exception.Message)" }
        }
        [pscustomobject]@{
            DisplayName               = $mailbox.DisplayName
            UserPrincipalName         = $mailbox.UserPrincipalName
            PrimarySmtpAddress        = [string]$mailbox.PrimarySmtpAddress
            RecipientTypeDetails      = [string]$mailbox.RecipientTypeDetails
            ArchiveStatus             = [string]$mailbox.ArchiveStatus
            RetentionPolicy           = [string]$mailbox.RetentionPolicy
            LitigationHoldEnabled     = $mailbox.LitigationHoldEnabled
            WhenMailboxCreated        = $mailbox.WhenMailboxCreated
            ExternalDirectoryObjectId = $mailbox.ExternalDirectoryObjectId
            ProhibitSendQuota         = [string]$mailbox.ProhibitSendQuota
            ProhibitSendReceiveQuota  = [string]$mailbox.ProhibitSendReceiveQuota
            ItemCount                 = if ($stats) { $stats.ItemCount } else { $null }
            TotalItemSize             = if ($stats) { [string]$stats.TotalItemSize } else { $null }
            LastLogonTime             = if ($stats) { $stats.LastLogonTime } else { $null }
        }
    }

    Ensure-ParentDirectory $OutputPath
    $report | Sort-Object DisplayName | Export-Csv $OutputPath -NoTypeInformation -Encoding UTF8
    Write-Host "Exported $($report.Count) mailbox records to $OutputPath"
}
finally {
    if ($connectedHere) { Disconnect-ExchangeOnline -Confirm:$false -ErrorAction SilentlyContinue }
}
