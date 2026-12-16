# Shared helpers for the TenantTriage real-tenant labs.
# Dot-source this from a lab script:  . "$PSScriptRoot/../_common/TTLab.ps1"
# Needs PowerShell 7.2 or later.

$script:TTFailures = 0
$script:TTChecks = 0

function Assert-TTContext {
    <# Stops unless you're signed in to Azure, and shows which subscription the lab will touch. #>
    $ctx = Get-AzContext
    if (-not $ctx) { throw "Not signed in. Run Connect-AzAccount first, then Set-AzContext -Subscription '<your lab subscription>'." }
    Write-Host "Subscription: $($ctx.Subscription.Name) ($($ctx.Subscription.Id))" -ForegroundColor Cyan
    return $ctx
}

function Test-TT {
    <# Prints PASS or FAIL for one check. $Condition is a script block that returns $true when the check passes. #>
    param([Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][scriptblock]$Condition, [string]$Hint)
    $script:TTChecks++
    $ok = $false
    try { $ok = [bool](& $Condition) } catch { $ok = $false; if (-not $Hint) { $Hint = $_.Exception.Message } }
    if ($ok) {
        Write-Host "PASS  $Name" -ForegroundColor Green
    } else {
        $script:TTFailures++
        Write-Host "FAIL  $Name" -ForegroundColor Red
        if ($Hint) { Write-Host "      $Hint" -ForegroundColor DarkYellow }
    }
}

function Complete-TT {
    <# Prints the score and exits 1 if anything failed, so the script can be used in a pipeline. #>
    $passed = $script:TTChecks - $script:TTFailures
    Write-Host ""
    if ($script:TTFailures -eq 0) {
        Write-Host "All $($script:TTChecks) checks passed." -ForegroundColor Green
        exit 0
    }
    Write-Host "$passed of $($script:TTChecks) checks passed." -ForegroundColor Yellow
    exit 1
}

function Get-TTArm {
    <# GET an Azure Resource Manager path and return the parsed JSON, or $null on 404. #>
    param([Parameter(Mandatory)][string]$Path)
    $r = Invoke-AzRestMethod -Method GET -Path $Path
    if ($r.StatusCode -eq 404) { return $null }
    if ($r.StatusCode -ge 300) { throw "GET $Path returned $($r.StatusCode): $($r.Content)" }
    return $r.Content | ConvertFrom-Json -Depth 50
}

function Confirm-TTName {
    <# Clean-up scripts only ever delete things whose name starts with TT- (any case). #>
    param([Parameter(Mandatory)][string]$Name)
    if ($Name -notlike 'TT-*') { throw "Refusing to touch '$Name': lab clean-up only deletes objects named TT-..." }
}

function Assert-TTGraph {
    <# Stops unless you're signed in to Microsoft Graph, and shows which tenant the lab will touch. #>
    param([string[]]$Scopes)
    $ctx = Get-MgContext
    if (-not $ctx) { throw "Not signed in. Run Connect-MgGraph -Scopes $($Scopes -join ',') first." }
    $missing = @($Scopes | Where-Object { $_ -notin $ctx.Scopes })
    if ($missing) { Write-Warning "Your Graph sign-in is missing: $($missing -join ', '). Some checks may fail. Reconnect with Connect-MgGraph -Scopes $($Scopes -join ',')." }
    Write-Host "Tenant: $($ctx.TenantId) as $($ctx.Account)" -ForegroundColor Cyan
    return $ctx
}
