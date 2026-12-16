#Requires -Version 7.2
#Requires -Modules Az.Accounts, Az.Resources
# Deletes what the "policy and locks" lab created. Only touches objects named TT-.
. "$PSScriptRoot/../_common/TTLab.ps1"

$ctx = Assert-TTContext
$rgName = 'TT-lab02-rg'; Confirm-TTName $rgName
$rgScope = "/subscriptions/$($ctx.Subscription.Id)/resourceGroups/$rgName"
if (-not (Get-AzResourceGroup -Name $rgName -ErrorAction SilentlyContinue)) { Write-Host "Nothing to clean up."; return }

# Without -AtScope this also lists locks on resources inside the group, which block the delete too.
# Only remove TT- locks that sit inside this resource group, never one on the subscription.
Get-AzResourceLock -ResourceGroupName $rgName -ErrorAction SilentlyContinue |
  Where-Object { $_.Name -like 'TT-*' -and $_.LockId -like "$rgScope/*" } | ForEach-Object {
    Remove-AzResourceLock -LockId $_.LockId -Force | Out-Null
    Write-Host "Removed lock $($_.Name)"
}
foreach ($name in 'TT-lab02-allowed-locations', 'TT-lab02-require-owner-tag') {
    $r = Invoke-AzRestMethod -Method DELETE -Path "$rgScope/providers/Microsoft.Authorization/policyAssignments/$($name)?api-version=2023-04-01"
    if ($r.StatusCode -lt 300) { Write-Host "Removed policy assignment $name" }
}
$left = Get-AzResourceLock -ResourceGroupName $rgName -ErrorAction SilentlyContinue
if ($left) { Write-Warning "Other locks still stop $rgName being deleted ($($left.Name -join ', ')), on the group, a resource in it or the subscription. Remove them yourself, then run this again."; return }
Remove-AzResourceGroup -Name $rgName -Force | Out-Null
Write-Host "Deleted resource group $rgName"
