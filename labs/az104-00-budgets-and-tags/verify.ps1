#Requires -Version 7.2
#Requires -Modules Az.Accounts, Az.Resources
# Checks the "budgets and tags" lab. Read-only: it changes nothing.
. "$PSScriptRoot/../_common/TTLab.ps1"

$ctx = Assert-TTContext
$sub = $ctx.Subscription.Id
$rgName = 'TT-lab00-rg'
$rg = Get-AzResourceGroup -Name $rgName -ErrorAction SilentlyContinue

Test-TT "Resource group $rgName exists" { $null -ne $rg } "Create it first (step 1)."
Test-TT "It's tagged CostCentre and Environment" { $rg.Tags.ContainsKey('CostCentre') -and $rg.Tags['Environment'] -eq 'Lab' } "Add CostCentre (any value) and Environment = Lab."

$budget = if ($rg) { Get-TTArm "/subscriptions/$sub/resourceGroups/$rgName/providers/Microsoft.Consumption/budgets/TT-lab00-budget?api-version=2026-06-01" }
Test-TT "Budget TT-lab00-budget exists on the resource group" { $null -ne $budget } "Create it under the resource group's Budgets, not the subscription's."
Test-TT "It resets monthly and has an amount" { $budget.properties.timeGrain -eq 'Monthly' -and $budget.properties.amount -gt 0 }

$alerts = if ($budget.properties.notifications) { $budget.properties.notifications.PSObject.Properties.Value } else { @() }
$hasRecipient = { param($n) (@($n.contactEmails) + @($n.contactGroups) + @($n.contactRoles) | Where-Object { $_ }).Count -gt 0 }

Test-TT "An actual-spend alert at or below 100% is on" {
    @($alerts | Where-Object { $_.enabled -and $_.thresholdType -ne 'Forecasted' -and $_.threshold -le 100 }).Count -gt 0
} "Add an Actual alert, for example at 80%."
Test-TT "A forecast alert is on" {
    @($alerts | Where-Object { $_.enabled -and $_.thresholdType -eq 'Forecasted' }).Count -gt 0
} "Add a Forecasted alert, for example at 100%."
Test-TT "Every alert that's on reaches someone" {
    $on = @($alerts | Where-Object { $_.enabled })
    $on.Count -gt 0 -and @($on | Where-Object { -not (& $hasRecipient $_) }).Count -eq 0
} "An alert with no email address, action group or role tells nobody."

Complete-TT
