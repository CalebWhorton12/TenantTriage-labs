#Requires -Version 7.2
#Requires -Modules Microsoft.Graph.Authentication, Microsoft.Graph.Users, Microsoft.Graph.Groups, Microsoft.Graph.Identity.SignIns, Microsoft.Graph.Identity.Governance
# Deletes what the "break-glass and Conditional Access" lab created. Only touches objects named TT-.
. "$PSScriptRoot/../_common/TTLab.ps1"

$null = Assert-TTGraph -Scopes 'User.ReadWrite.All','Group.ReadWrite.All','RoleManagement.ReadWrite.Directory','Policy.ReadWrite.ConditionalAccess','Policy.Read.All'
$ga = '62e90394-69f5-4237-9190-012177145e10'

Get-MgIdentityConditionalAccessPolicy -All | Where-Object DisplayName -eq 'TT-Require MFA for admins' | ForEach-Object {
    Confirm-TTName $_.DisplayName
    Remove-MgIdentityConditionalAccessPolicy -ConditionalAccessPolicyId $_.Id
    Write-Host "Deleted policy $($_.DisplayName)"
}
Get-MgUser -Filter "displayName eq 'TT-breakglass01'" | ForEach-Object {
    Confirm-TTName $_.DisplayName
    Get-MgRoleManagementDirectoryRoleAssignment -Filter "principalId eq '$($_.Id)'" | Where-Object RoleDefinitionId -eq $ga | ForEach-Object {
        Remove-MgRoleManagementDirectoryRoleAssignment -UnifiedRoleAssignmentId $_.Id
        Write-Host "Removed Global Administrator from TT-breakglass01"
    }
    Remove-MgUser -UserId $_.Id
    Write-Host "Deleted user $($_.UserPrincipalName) (restorable for 30 days)"
}
Get-MgGroup -Filter "displayName eq 'TT-lab-ca-exclusions'" | ForEach-Object {
    Confirm-TTName $_.DisplayName
    Remove-MgGroup -GroupId $_.Id
    Write-Host "Deleted group $($_.DisplayName)"
}
