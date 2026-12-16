#Requires -Version 7.2
#Requires -Modules Az.Accounts, Az.Resources
# Deletes what the "custom role" lab created. Only touches objects named TT-.
. "$PSScriptRoot/../_common/TTLab.ps1"

$null = Assert-TTContext
$roleName = 'TT-Lab VM Operator'; Confirm-TTName $roleName
$groupName = 'TT-lab01-vm-operators'; Confirm-TTName $groupName
$rgName = 'TT-lab01-rg'; Confirm-TTName $rgName

$role = Get-AzRoleDefinition -Name $roleName -ErrorAction SilentlyContinue
if ($role) {
    Get-AzRoleAssignment -RoleDefinitionId $role.Id -ErrorAction SilentlyContinue | ForEach-Object {
        Remove-AzRoleAssignment -ObjectId $_.ObjectId -RoleDefinitionId $role.Id -Scope $_.Scope | Out-Null
        Write-Host "Removed assignment at $($_.Scope)"
    }
}
if (Get-AzResourceGroup -Name $rgName -ErrorAction SilentlyContinue) {
    Remove-AzResourceGroup -Name $rgName -Force | Out-Null
    Write-Host "Deleted resource group $rgName"
}
if ($role -and $role.IsCustom) {
    Remove-AzRoleDefinition -Id $role.Id -Force | Out-Null
    Write-Host "Deleted custom role $roleName"
}
Get-AzADGroup -DisplayName $groupName -ErrorAction SilentlyContinue | Where-Object DisplayName -eq $groupName | ForEach-Object {
    Remove-AzADGroup -ObjectId $_.Id
    Write-Host "Deleted group $groupName"
}
