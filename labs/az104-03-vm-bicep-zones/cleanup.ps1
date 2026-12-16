#Requires -Version 7.2
#Requires -Modules Az.Accounts, Az.Resources
# Deletes what the "VM with Bicep" lab created. Only touches objects named TT-.
. "$PSScriptRoot/../_common/TTLab.ps1"

$null = Assert-TTContext
$rgName = 'TT-lab03-rg'; Confirm-TTName $rgName
if (Get-AzResourceGroup -Name $rgName -ErrorAction SilentlyContinue) {
    Write-Host "Deleting $rgName. This takes a few minutes..."
    Remove-AzResourceGroup -Name $rgName -Force | Out-Null
    Write-Host "Deleted resource group $rgName"
} else { Write-Host "Nothing to clean up." }
