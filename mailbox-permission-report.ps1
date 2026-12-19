<# .SYNOPSIS Exports FullAccess, SendAs, and SendOnBehalf grants. Read-only. #>
[CmdletBinding()]
param([string]$OutputPath=(Join-Path $PSScriptRoot '../../output/mailbox-permission-report.csv'),[switch]$SkipConnect)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
Import-Module ExchangeOnlineManagement -ErrorAction Stop
if (-not $SkipConnect) { Connect-ExchangeOnline -ShowBanner:$false -ErrorAction Stop | Out-Null }
$rows = @(
 foreach ($mailbox in @(Get-EXOMailbox -ResultSize Unlimited -RecipientTypeDetails UserMailbox,SharedMailbox -Properties GrantSendOnBehalfTo)) {
  $address=[string]$mailbox.PrimarySmtpAddress
  try {
   foreach ($entry in @(Get-EXOMailboxPermission -Identity $address -ErrorAction Stop)) {
    if (-not $entry.IsInherited -and -not $entry.Deny -and [string]$entry.User -ne 'NT AUTHORITY\SELF') {
     [pscustomobject]@{Mailbox=$address;Permission='FullAccess';Trustee=[string]$entry.User;Details=(@($entry.AccessRights) -join ';')}
    }
   }
  } catch { Write-Warning "FullAccess lookup failed for ${address}: $($_.Exception.Message)" }
  try {
   foreach ($entry in @(Get-RecipientPermission -Identity $address -ErrorAction Stop)) {
    if (-not $entry.IsInherited -and [string]$entry.Trustee -ne 'NT AUTHORITY\SELF') {
     [pscustomobject]@{Mailbox=$address;Permission='SendAs';Trustee=[string]$entry.Trustee;Details=(@($entry.AccessRights) -join ';')}
    }
   }
  } catch { Write-Warning "SendAs lookup failed for ${address}: $($_.Exception.Message)" }
  foreach ($trustee in @($mailbox.GrantSendOnBehalfTo)) {
   if ($null -ne $trustee) { [pscustomobject]@{Mailbox=$address;Permission='SendOnBehalf';Trustee=[string]$trustee;Details=''} }
  }
 }
)
$folder=Split-Path -Parent $OutputPath
if ($folder -and -not (Test-Path $folder)) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
if ($rows.Count) { $rows | Export-Csv -NoTypeInformation -Encoding utf8 -Path $OutputPath; Write-Host "Exported $($rows.Count) permission entries." } else { Write-Warning 'No explicit permission entries returned.' }
