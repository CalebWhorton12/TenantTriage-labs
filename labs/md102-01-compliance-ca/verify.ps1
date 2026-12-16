#Requires -Version 7.2
#Requires -Modules Microsoft.Graph.Authentication, Microsoft.Graph.Groups, Microsoft.Graph.Identity.SignIns
# Checks the "compliance and Conditional Access" lab. Read-only: it changes nothing.
. "$PSScriptRoot/../_common/TTLab.ps1"

$null = Assert-TTGraph -Scopes 'Group.Read.All','DeviceManagementConfiguration.Read.All','Policy.Read.All'

$grp = Get-MgGroup -Filter "displayName eq 'TT-lab-md102-pilot'" | Select-Object -First 1
$all = (Invoke-MgGraphRequest -Method GET -Uri 'v1.0/deviceManagement/deviceCompliancePolicies').value
$cp  = $all | Where-Object { $_.displayName -eq 'TT-Windows baseline' } | Select-Object -First 1
$assigned = if ($cp) { (Invoke-MgGraphRequest -Method GET -Uri "v1.0/deviceManagement/deviceCompliancePolicies/$($cp.id)/assignments").value } else { @() }
$ca = Get-MgIdentityConditionalAccessPolicy -All | Where-Object DisplayName -eq 'TT-Require compliant device for Office 365' | Select-Object -First 1

Test-TT "Group TT-lab-md102-pilot exists" { $null -ne $grp }
Test-TT "Compliance policy TT-Windows baseline exists for Windows" { $cp -and $cp.'@odata.type' -eq '#microsoft.graph.windows10CompliancePolicy' }
Test-TT "It requires BitLocker" { $cp.bitLockerEnabled -eq $true }
Test-TT "It requires Secure Boot" { $cp.secureBootEnabled -eq $true }
Test-TT "It requires code integrity" { $cp.codeIntegrityEnabled -eq $true }
Test-TT "It's assigned to the pilot group" {
    @($assigned | Where-Object { $_.target.groupId -eq $grp.Id -and $_.target.'@odata.type' -eq '#microsoft.graph.groupAssignmentTarget' }).Count -gt 0
} "Include TT-lab-md102-pilot under Assignments (an exclusion doesn't count)."
Test-TT "Conditional Access policy TT-Require compliant device for Office 365 exists" { $null -ne $ca }
Test-TT "It's in report-only mode" { $ca.State -eq 'enabledForReportingButNotEnforced' } "State is '$($ca.State)'. Keep it report-only for this lab."
Test-TT "It includes the pilot group" { @($ca.Conditions.Users.IncludeGroups) -contains $grp.Id }
Test-TT "It doesn't also exclude the pilot group" { @($ca.Conditions.Users.ExcludeGroups) -notcontains $grp.Id } "An exclusion beats an inclusion, so the policy applies to nobody in the pilot."
Test-TT "It targets Office 365" { @($ca.Conditions.Applications.IncludeApplications) -contains 'Office365' }
Test-TT "It requires a compliant device" { @($ca.GrantControls.BuiltInControls) -contains 'compliantDevice' }

Complete-TT
