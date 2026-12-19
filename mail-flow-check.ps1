<#
.SYNOPSIS
    Queries Exchange Online message trace data for mail-flow troubleshooting.
.DESCRIPTION
    Uses Get-MessageTraceV2. Read-only: no tenant changes are made.
.NOTES
    Requires ExchangeOnlineManagement 3.7.0+.
#>
[CmdletBinding()]
param(
    [datetime]$StartDate = (Get-Date).AddHours(-24),
    [datetime]$EndDate = (Get-Date),
    [string]$SenderAddress,
    [string]$RecipientAddress,
    [string]$Subject,
    [string[]]$Status,
    [ValidateRange(1,5000)][int]$ResultSize = 5000,
    [string]$OutputPath = (Join-Path $PSScriptRoot ("../output/mail-flow-{0}.csv" -f (Get-Date -Format "yyyyMMdd-HHmmss"))),
    [switch]$SkipConnect
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Ensure-ParentDirectory {
    param([Parameter(Mandatory)][string]$Path)
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
}

$module = Get-Module -ListAvailable ExchangeOnlineManagement | Sort-Object Version -Descending | Select-Object -First 1
if (-not $module) { throw "ExchangeOnlineManagement is not installed." }
if ($module.Version -lt [version]'3.7.0') { throw "Get-MessageTraceV2 requires ExchangeOnlineManagement 3.7.0+. Installed: $($module.Version)" }
Import-Module ExchangeOnlineManagement -MinimumVersion 3.7.0 -ErrorAction Stop

if ($EndDate -le $StartDate) { throw 'EndDate must be later than StartDate.' }
if (($EndDate - $StartDate).TotalDays -gt 10) { throw 'Get-MessageTraceV2 supports a maximum 10-day span per query.' }
if ($StartDate -lt (Get-Date).AddDays(-90)) { throw 'StartDate is older than the current 90-day trace window.' }

$connectedHere = $false
if (-not $SkipConnect) { Connect-ExchangeOnline -ShowBanner:$false; $connectedHere = $true }

try {
    $params = @{ StartDate=$StartDate; EndDate=$EndDate; ResultSize=$ResultSize }
    if ($SenderAddress)    { $params.SenderAddress = $SenderAddress }
    if ($RecipientAddress) { $params.RecipientAddress = $RecipientAddress }
    if ($Status)           { $params.Status = $Status }
    if ($Subject)          { $params.Subject = $Subject; $params.SubjectFilterType = 'Contains' }

    $results = Get-MessageTraceV2 @params
    $report = $results | Select-Object Received,SenderAddress,RecipientAddress,Subject,Status,Size,MessageId,MessageTraceId,FromIP,ToIP

    Ensure-ParentDirectory $OutputPath
    $report | Export-Csv $OutputPath -NoTypeInformation -Encoding UTF8
    Write-Host "Trace results: $($report.Count)"
    $report | Group-Object Status | Sort-Object Count -Descending | ForEach-Object { Write-Host "  $($_.Name): $($_.Count)" }
    Write-Host "Exported to $OutputPath"
}
finally {
    if ($connectedHere) { Disconnect-ExchangeOnline -Confirm:$false -ErrorAction SilentlyContinue }
}
