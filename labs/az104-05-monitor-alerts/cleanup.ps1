#Requires -Version 7.2
#Requires -Modules Az.Accounts, Az.Resources
# Deletes what the "monitor and alerts" lab created. Only touches objects named TT-.
. "$PSScriptRoot/../_common/TTLab.ps1"

$ctx = Assert-TTContext
$diagName = 'TT-lab05-activity'; Confirm-TTName $diagName
$rgName = 'TT-lab05-rg'; Confirm-TTName $rgName

$r = Invoke-AzRestMethod -Method DELETE -Path "/subscriptions/$($ctx.Subscription.Id)/providers/Microsoft.Insights/diagnosticSettings/$($diagName)?api-version=2021-05-01-preview"
if ($r.StatusCode -lt 300) { Write-Host "Deleted subscription diagnostic setting $diagName" }

if (Get-AzResourceGroup -Name $rgName -ErrorAction SilentlyContinue) {
    Remove-AzResourceGroup -Name $rgName -Force | Out-Null
    Write-Host "Deleted resource group $rgName"
}
