<# .SYNOPSIS Compares two CSV group membership snapshots locally; does not connect to a tenant. #>
[CmdletBinding()]
param(
 [Parameter(Mandatory)][string]$BeforePath,
 [Parameter(Mandatory)][string]$AfterPath,
 [string]$IdentityColumn = 'Id',
 [string]$OutputPath = (Join-Path $PSScriptRoot '../../../output/group-membership-diff.csv')
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$before = @(Import-Csv $BeforePath)
$after = @(Import-Csv $AfterPath)
foreach ($set in @($before,$after)) {
 if ($set.Count -gt 0 -and $IdentityColumn -notin $set[0].PSObject.Properties.Name) { throw "Missing column: $IdentityColumn" }
}
$b = @{}; $a = @{}
foreach ($item in $before) { $key=[string]$item.$IdentityColumn; if ($key) {$b[$key]=$true} }
foreach ($item in $after) { $key=[string]$item.$IdentityColumn; if ($key) {$a[$key]=$true} }
$changes = @(
 foreach ($key in $a.Keys) { if (-not $b.ContainsKey($key)) { [pscustomobject]@{Change='Added';Identity=$key} } }
 foreach ($key in $b.Keys) { if (-not $a.ContainsKey($key)) { [pscustomobject]@{Change='Removed';Identity=$key} } }
)
if ($changes.Count -eq 0) { Write-Host 'No membership changes.'; return }
$folder=Split-Path -Parent $OutputPath
if ($folder -and -not (Test-Path $folder)) { New-Item -ItemType Directory -Force -Path $folder | Out-Null }
$changes | Sort-Object Change,Identity | Export-Csv -NoTypeInformation -Encoding utf8 -Path $OutputPath
Write-Host "Exported $($changes.Count) changes to $OutputPath"
