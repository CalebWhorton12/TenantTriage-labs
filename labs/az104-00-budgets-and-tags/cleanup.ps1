#Requires -Version 7.2
#Requires -Modules Az.Accounts, Az.Resources
# Deletes what the "budgets and tags" lab created. Only touches objects named TT-.
. "$PSScriptRoot/../_common/TTLab.ps1"

$ctx = Assert-TTContext
$sub = $ctx.Subscription.Id
$rgName = 'TT-lab00-rg'
Confirm-TTName $rgName

$path = "/subscriptions/$sub/resourceGroups/$rgName/providers/Microsoft.Consumption/budgets/TT-lab00-budget?api-version=2026-06-01"
$r = Invoke-AzRestMethod -Method DELETE -Path $path
if ($r.StatusCode -lt 300) { Write-Host "Deleted budget TT-lab00-budget" } elseif ($r.StatusCode -ne 404) { Write-Warning "Budget delete returned $($r.StatusCode): $($r.Content)" }

if (Get-AzResourceGroup -Name $rgName -ErrorAction SilentlyContinue) {
    Remove-AzResourceGroup -Name $rgName -Force | Out-Null
    Write-Host "Deleted resource group $rgName"
}
