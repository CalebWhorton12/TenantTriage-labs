#Requires -Version 7.2
#Requires -Modules Az.Accounts, Az.Resources, Az.OperationalInsights
# Checks the "monitor and alerts" lab. Read-only: it changes nothing.
. "$PSScriptRoot/../_common/TTLab.ps1"

$ctx = Assert-TTContext
$sub = $ctx.Subscription.Id
$rgName = 'TT-lab05-rg'
$rgPath = "/subscriptions/$sub/resourceGroups/$rgName"

$law = Get-AzOperationalInsightsWorkspace -ResourceGroupName $rgName -Name 'TT-lab05-law' -ErrorAction SilentlyContinue
$st  = Get-AzResource -ResourceGroupName $rgName -ResourceType 'Microsoft.Storage/storageAccounts' -ErrorAction SilentlyContinue | Select-Object -First 1
$diag  = Get-TTArm "/subscriptions/$sub/providers/Microsoft.Insights/diagnosticSettings/TT-lab05-activity?api-version=2021-05-01-preview"
$ag    = Get-TTArm "$rgPath/providers/Microsoft.Insights/actionGroups/TT-lab05-ag?api-version=2021-09-01"
$alert = Get-TTArm "$rgPath/providers/Microsoft.Insights/metricAlerts/TT-lab05-transactions?api-version=2018-03-01"

Test-TT "Log Analytics workspace TT-lab05-law exists" { $null -ne $law }
Test-TT "A storage account exists in $rgName" { $null -ne $st }
Test-TT "Diagnostic setting TT-lab05-activity sends the activity log to the workspace" {
    $diag -and $diag.properties.workspaceId -eq $law.ResourceId
} "Monitor > Activity log > Export Activity Logs, destination TT-lab05-law."
Test-TT "It includes the Administrative category" {
    @($diag.properties.logs | Where-Object { $_.category -eq 'Administrative' -and $_.enabled }).Count -gt 0
}
Test-TT "Action group TT-lab05-ag exists and is enabled" { $ag -and $ag.properties.enabled } "An action group that's switched off sends nothing."
Test-TT "It emails someone" { @($ag.properties.emailReceivers).Count -gt 0 }
Test-TT "Alert rule TT-lab05-transactions exists and is enabled" { $alert -and $alert.properties.enabled }
Test-TT "It watches the storage account" { $st -and @($alert.properties.scopes) -contains $st.ResourceId }
Test-TT "It uses the action group, so someone is told when it fires" {
    $ids = @($alert.properties.actions | ForEach-Object { $_.actionGroupId })
    @($ids | Where-Object { $_ -ieq $ag.id }).Count -gt 0
} "Add TT-lab05-ag under the rule's Actions."
Test-TT "The KQL query finds this lab's activity in the workspace" {
    $q = "AzureActivity | where ResourceGroup =~ '$rgName' | summarize n = count()"
    $r = Invoke-AzOperationalInsightsQuery -WorkspaceId $law.CustomerId -Query $q -Timespan (New-TimeSpan -Days 1)
    [int](@($r.Results)[0].n) -gt 0
} "No rows yet. The activity log can take a few minutes to arrive."

Complete-TT
