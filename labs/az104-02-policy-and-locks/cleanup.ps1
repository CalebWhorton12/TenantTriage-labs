#Requires -Version 7.2
#Requires -Modules Az.Accounts, Az.Resources
# Deletes what the "policy and locks" lab created. Only touches objects named TT-.
. "$PSScriptRoot/../_common/TTLab.ps1"

$ctx = Assert-TTContext
$rgName = 'TT-lab02-rg'; Confirm-TTName $rgName
$rgScope = "/subscriptions/$($ctx.Subscription.Id)/resourceGroups/$rgName"
if (-not (Get-AzResourceGroup -Name $rgName -ErrorAction SilentlyContinue)) { Write-Host "Nothing to clean up."; return }

Get-AzResourceLock -ResourceGroupName $rgName -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'TT-*' } | ForEach-Object {
    Remove-AzResourceLock -LockId $_.LockId -Force | Out-Null
    Write-Host "Removed lock $($_.Name)"
}
foreach ($name in 'TT-lab02-allowed-locations', 'TT-lab02-require-owner-tag') {
    $r = Invoke-AzRestMethod -Method DELETE -Path "$rgScope/providers/Microsoft.Authorization/policyAssignments/$($name)?api-version=2023-04-01"
    if ($r.StatusCode -lt 300) { Write-Host "Removed policy assignment $name" }
}
$left = Get-AzResourceLock -ResourceGroupName $rgName -ErrorAction SilentlyContinue
if ($left) { Write-Warning "Locks not created by this lab are still on $rgName ($($left.Name -join ', ')). Remove them yourself, then run this again."; return }
Remove-AzResourceGroup -Name $rgName -Force | Out-Null
Write-Host "Deleted resource group $rgName"
