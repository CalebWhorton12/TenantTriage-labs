#Requires -Version 7.2
#Requires -Modules Az.Accounts, Az.Resources
# Checks the "custom role" lab. Read-only: it changes nothing.
. "$PSScriptRoot/../_common/TTLab.ps1"

$ctx = Assert-TTContext
$sub = $ctx.Subscription.Id
$rgScope = "/subscriptions/$sub/resourceGroups/TT-lab01-rg"

$role  = Get-AzRoleDefinition -Name 'TT-Lab VM Operator' -ErrorAction SilentlyContinue
$group = Get-AzADGroup -DisplayName 'TT-lab01-vm-operators' -ErrorAction SilentlyContinue | Select-Object -First 1
$assignments = if ($group) { @(Get-AzRoleAssignment -ObjectId $group.Id -ErrorAction SilentlyContinue) } else { @() }

Test-TT "Resource group TT-lab01-rg exists" { $null -ne (Get-AzResourceGroup -Name 'TT-lab01-rg' -ErrorAction SilentlyContinue) }
Test-TT "Group TT-lab01-vm-operators exists" { $null -ne $group }
Test-TT "Custom role TT-Lab VM Operator exists" { $role -and $role.IsCustom }
foreach ($a in 'start/action', 'restart/action', 'deallocate/action') {
    Test-TT "The role can $($a.Split('/')[0]) VMs" { $role.Actions -contains "Microsoft.Compute/virtualMachines/$a" }
}
Test-TT "The role can't create, change or delete VMs" {
    $bad = $role.Actions | Where-Object { $_ -eq '*' -or ($_ -like 'Microsoft.Compute/*' -and ($_ -like '*/write' -or $_ -like '*/delete' -or $_.EndsWith('/*'))) }
    @($bad).Count -eq 0
} "Remove write, delete and wildcard permissions. The team only needs read, start, restart and deallocate."
Test-TT "The group has the role on TT-lab01-rg" {
    @($assignments | Where-Object { $_.RoleDefinitionName -eq 'TT-Lab VM Operator' -and $_.Scope -eq $rgScope }).Count -gt 0
} "Assign it on the resource group's Access control (IAM), not the subscription's."
Test-TT "The group has nothing at subscription scope" {
    @($assignments | Where-Object { $_.Scope -eq "/subscriptions/$sub" }).Count -eq 0
} "An assignment on the subscription reaches every resource group in it."

Complete-TT
