#Requires -Version 7.2
#Requires -Modules Microsoft.Graph.Authentication, Microsoft.Graph.Groups, Microsoft.Graph.Identity.SignIns
# Deletes what the "compliance and Conditional Access" lab created. Only touches objects named TT-.
. "$PSScriptRoot/../_common/TTLab.ps1"

$null = Assert-TTGraph -Scopes 'Group.ReadWrite.All','DeviceManagementConfiguration.ReadWrite.All','Policy.ReadWrite.ConditionalAccess','Policy.Read.All'

Get-MgIdentityConditionalAccessPolicy -All | Where-Object DisplayName -eq 'TT-Require compliant device for Office 365' | ForEach-Object {
    Confirm-TTName $_.DisplayName
    Remove-MgIdentityConditionalAccessPolicy -ConditionalAccessPolicyId $_.Id
    Write-Host "Deleted policy $($_.DisplayName)"
}
(Invoke-MgGraphRequest -Method GET -Uri 'v1.0/deviceManagement/deviceCompliancePolicies').value |
  Where-Object { $_.displayName -eq 'TT-Windows baseline' } | ForEach-Object {
    Confirm-TTName $_.displayName
    Invoke-MgGraphRequest -Method DELETE -Uri "v1.0/deviceManagement/deviceCompliancePolicies/$($_.id)" | Out-Null
    Write-Host "Deleted compliance policy $($_.displayName)"
}
Get-MgGroup -Filter "displayName eq 'TT-lab-md102-pilot'" | ForEach-Object {
    Confirm-TTName $_.DisplayName
    Remove-MgGroup -GroupId $_.Id
    Write-Host "Deleted group $($_.DisplayName)"
}
