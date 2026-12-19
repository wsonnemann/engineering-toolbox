# Common read-only Microsoft Graph reporting helpers. Requires Microsoft.Graph.Authentication.
function Start-GraphReport {
    param([string[]]$Scopes,[switch]$SkipConnect)
    Import-Module Microsoft.Graph.Authentication -ErrorAction Stop
    if (-not $SkipConnect) { Connect-MgGraph -Scopes $Scopes -NoWelcome -ErrorAction Stop | Out-Null }
    if (-not (Get-MgContext)) { throw 'No Graph session. Run Connect-MgGraph with required scopes, or omit -SkipConnect.' }
}
function Get-GraphCollection {
    param([Parameter(Mandatory)][string]$Uri)
    $results = [System.Collections.Generic.List[object]]::new()
    do {
        $page = Invoke-MgGraphRequest -Method GET -Uri $Uri -ErrorAction Stop
        if ($null -ne $page.value) { foreach ($item in $page.value) { $results.Add($item) } }
        $Uri = $page.'@odata.nextLink'
    } while ($Uri)
    return $results.ToArray()
}
function Save-GraphReport {
    param([object[]]$Data,[string]$OutputPath)
    $folder = Split-Path -Parent $OutputPath
    if ($folder -and -not (Test-Path $folder)) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
    if (@($Data).Count -eq 0) { Write-Warning 'No records returned; no output file created.'; return }
    $Data | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding utf8
    Write-Host "Exported $(@($Data).Count) records to $OutputPath"
}
function ConvertTo-JsonCompact { param($Value) if ($null -eq $Value) { return '' }; return ($Value | ConvertTo-Json -Depth 15 -Compress) }
