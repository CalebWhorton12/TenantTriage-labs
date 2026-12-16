#Requires -Version 7.2
#Requires -Modules Microsoft.Graph.Authentication, Microsoft.Graph.Users, Microsoft.Graph.Groups, Microsoft.Graph.Identity.SignIns, Microsoft.Graph.Identity.Governance
# Checks the "break-glass and Conditional Access" lab. Read-only: it changes nothing.
. "$PSScriptRoot/../_common/TTLab.ps1"

$null = Assert-TTGraph -Scopes 'User.Read.All','Group.Read.All','RoleManagement.Read.Directory','Policy.Read.All'
$ga = '62e90394-69f5-4237-9190-012177145e10'   # Global Administrator role template ID

$bg = Get-MgUser -Filter "displayName eq 'TT-breakglass01'" -Property Id,UserPrincipalName,OnPremisesSyncEnabled,AccountEnabled | Select-Object -First 1
$grp = Get-MgGroup -Filter "displayName eq 'TT-lab-ca-exclusions'" | Select-Object -First 1
$pol = Get-MgIdentityConditionalAccessPolicy -All | Where-Object DisplayName -eq 'TT-Require MFA for admins' | Select-Object -First 1

Test-TT "Account TT-breakglass01 exists and is enabled" { $bg -and $bg.AccountEnabled }
Test-TT "It's cloud-only, on the onmicrosoft.com domain" { -not $bg.OnPremisesSyncEnabled -and $bg.UserPrincipalName -like '*.onmicrosoft.com' } "Use the tenant's *.onmicrosoft.com domain, not a custom or federated one."
Test-TT "It holds Global Administrator as an active assignment" {
    @(Get-MgRoleManagementDirectoryRoleAssignment -Filter "principalId eq '$($bg.Id)'" | Where-Object RoleDefinitionId -eq $ga).Count -gt 0
} "Assign Global Administrator directly (active, permanent), not as an eligible PIM assignment."
Test-TT "Group TT-lab-ca-exclusions exists" { $null -ne $grp }
Test-TT "The break-glass account is in it" { @(Get-MgGroupMember -GroupId $grp.Id -All | Where-Object Id -eq $bg.Id).Count -gt 0 }
Test-TT "Policy TT-Require MFA for admins exists" { $null -ne $pol }
Test-TT "It's in report-only mode" { $pol.State -eq 'enabledForReportingButNotEnforced' } "State is '$($pol.State)'. Keep it report-only for this lab."
Test-TT "It targets the Global Administrator role" { @($pol.Conditions.Users.IncludeRoles) -contains $ga }
Test-TT "It excludes TT-lab-ca-exclusions" { @($pol.Conditions.Users.ExcludeGroups) -contains $grp.Id } "Without the exclusion, the break-glass account is caught by the policy once it's on."
Test-TT "It covers all resources" { @($pol.Conditions.Applications.IncludeApplications) -contains 'All' }
Test-TT "It requires MFA" {
    @($pol.GrantControls.BuiltInControls) -contains 'mfa' -or $null -ne $pol.GrantControls.AuthenticationStrength.Id
}

Complete-TT
