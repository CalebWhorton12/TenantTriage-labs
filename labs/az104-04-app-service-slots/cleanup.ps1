#Requires -Version 7.2
#Requires -Modules Az.Accounts, Az.Resources
# Deletes what the "deployment slots" lab created. Only touches objects named TT-.
. "$PSScriptRoot/../_common/TTLab.ps1"

$null = Assert-TTContext
$rgName = 'TT-lab04-rg'; Confirm-TTName $rgName
if (Get-AzResourceGroup -Name $rgName -ErrorAction SilentlyContinue) {
    Remove-AzResourceGroup -Name $rgName -Force | Out-Null
    Write-Host "Deleted resource group $rgName (plan, app and slot)."
} else { Write-Host "Nothing to clean up." }
