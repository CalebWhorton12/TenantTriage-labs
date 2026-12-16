#Requires -Version 7.2
#Requires -Modules Az.Accounts, Az.Resources
# Checks the "policy and locks" lab. Read-only: it changes nothing.
. "$PSScriptRoot/../_common/TTLab.ps1"

$ctx = Assert-TTContext
$sub = $ctx.Subscription.Id
$rgName = 'TT-lab02-rg'
$rgScope = "/subscriptions/$sub/resourceGroups/$rgName"
$rg = Get-AzResourceGroup -Name $rgName -ErrorAction SilentlyContinue
Test-TT "Resource group $rgName exists" { $null -ne $rg }

$list = if ($rg) { Get-TTArm "$rgScope/providers/Microsoft.Authorization/policyAssignments?api-version=2023-04-01" }
$here = @($list.value | Where-Object { $_.properties.scope -eq $rgScope })
$defName = @{}
foreach ($a in $here) {
    $d = Get-TTArm "$($a.properties.policyDefinitionId)?api-version=2023-04-01"
    $defName[$a.name] = $d.properties.displayName
}
$loc = $here | Where-Object { $defName[$_.name] -eq 'Allowed locations' } | Select-Object -First 1
$tag = $here | Where-Object { $defName[$_.name] -eq 'Require a tag on resources' } | Select-Object -First 1
$allowed = @($loc.properties.parameters.listOfAllowedLocations.value)

Test-TT "'Allowed locations' is assigned on the resource group" { $null -ne $loc } "Assign it with the resource group as the scope."
Test-TT "It allows exactly one region" { $allowed.Count -eq 1 } "Allowed: $($allowed -join ', ')"
Test-TT "It's enforced, not just reported" { $loc.properties.enforcementMode -ne 'DoNotEnforce' } "Set Policy enforcement back to Enabled."
Test-TT "'Require a tag on resources' is assigned for the Owner tag" { $tag -and $tag.properties.parameters.tagName.value -eq 'Owner' }
Test-TT "That one's enforced too" { $tag.properties.enforcementMode -ne 'DoNotEnforce' }

$resources = if ($rg) { @(Get-AzResource -ResourceGroupName $rgName) } else { @() }
$nsg = $resources | Where-Object { $_.Name -eq 'TT-lab02-nsg' -and $_.ResourceType -eq 'Microsoft.Network/networkSecurityGroups' }
Test-TT "TT-lab02-nsg exists, with an Owner tag" { $nsg -and $nsg.Tags -and $nsg.Tags.ContainsKey('Owner') }
Test-TT "Every resource in the group is in the allowed region" {
    @($resources | Where-Object { $_.Location -notin $allowed }).Count -eq 0
} "Out of region: $(($resources | Where-Object { $_.Location -notin $allowed }).Name -join ', ')"

$locks = if ($rg) { @(Get-AzResourceLock -ResourceGroupName $rgName -AtScope -ErrorAction SilentlyContinue) } else { @() }
$lock = $locks | Where-Object { $_.Name -eq 'TT-lab02-lock' } | Select-Object -First 1
Test-TT "Delete lock TT-lab02-lock is on the resource group" { $lock -and (($lock.Properties.level ?? $lock.Level) -eq 'CanNotDelete') } "Add a lock of type Delete (CanNotDelete)."

Complete-TT
