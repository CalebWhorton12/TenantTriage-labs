# Give a team just enough access with a custom role

| | |
| --- | --- |
| Exam | AZ-104: Manage Azure identities and governance (manage access to Azure resources: built-in roles, assign roles at different scopes, interpret access assignments) |
| Time | about 25 minutes |
| Cost | Free. Roles, role assignments, groups and empty resource groups cost nothing. |
| You need | An Azure subscription where you're Owner (or User Access Administrator plus Contributor), and permission to create a security group in Microsoft Entra ID. |

## Goal

An on-call team needs to start, restart and stop the VMs in one resource group, and nothing else: no creating, resizing or deleting, and no access to any other resource group. No built-in role is that narrow, so you'll make a custom role and assign it to a group at resource group scope.

## Before you start

- PowerShell 7.2 or later and the Az module, signed in to your lab subscription (see the first lab).
- If your tenant stops users creating groups, ask whoever runs it, or use an account that can.

## Build it

### In the portal

1. Create a resource group called `TT-lab01-rg`.
2. In the Microsoft Entra admin center, go to **Groups** > **All groups** > **New group**. Group type **Security**, name `TT-lab01-vm-operators`. Add yourself or a test user as a member, then **Create**.
3. Open your subscription > **Access control (IAM)** > **Add** > **Add custom role**.
4. Name it `TT-Lab VM Operator`. Leave **Start from scratch** selected.
5. On **Permissions**, select **Add permissions**, search for `Microsoft.Compute`, open **Virtual machines** and tick:
   - Read: Get Virtual Machine
   - Other: Start Virtual Machine
   - Other: Restart Virtual Machine
   - Other: Deallocate Virtual Machine
6. Add **Microsoft.Resources** > **Read: Get Resource Group** too, so the team can open the resource group.
7. On **Assignable scopes**, keep your subscription. Select **Review + create** > **Create**.
8. Open `TT-lab01-rg` (the resource group, not the subscription) > **Access control (IAM)** > **Add** > **Add role assignment**. Find `TT-Lab VM Operator` (custom roles are listed with the job function roles), select it, then on **Members** pick the group `TT-lab01-vm-operators`. Select **Review + assign**.
9. Still on the resource group's **Access control (IAM)**, select **Check access** and look up the group. You should see the custom role at this scope and nothing inherited from the subscription.

New roles and assignments can take a few minutes to show up everywhere.

### Or with PowerShell

```powershell
$sub = (Get-AzContext).Subscription.Id
$rg  = New-AzResourceGroup -Name 'TT-lab01-rg' -Location 'uksouth'

$group = New-AzADGroup -DisplayName 'TT-lab01-vm-operators' -MailNickname 'TT-lab01-vm-operators' -SecurityEnabled

$role = @{
  Name             = 'TT-Lab VM Operator'
  IsCustom         = $true
  Description      = 'Start, restart and deallocate VMs. Lab role from TenantTriage-labs.'
  Actions          = @(
    'Microsoft.Compute/virtualMachines/read',
    'Microsoft.Compute/virtualMachines/start/action',
    'Microsoft.Compute/virtualMachines/restart/action',
    'Microsoft.Compute/virtualMachines/deallocate/action',
    'Microsoft.Resources/subscriptions/resourceGroups/read'
  )
  NotActions       = @()
  AssignableScopes = @("/subscriptions/$sub")
}
$role | ConvertTo-Json | Set-Content ./tt-lab-vm-operator.json
New-AzRoleDefinition -InputFile ./tt-lab-vm-operator.json

New-AzRoleAssignment -ObjectId $group.Id -RoleDefinitionName 'TT-Lab VM Operator' -ResourceGroupName 'TT-lab01-rg'
```

If `New-AzRoleAssignment` says the role doesn't exist, wait a minute for the new role to replicate and run it again.

## Check it

```powershell
./verify.ps1
```

## Break it

Assign the same role to the same group on the subscription instead of the resource group, then run `./verify.ps1`. It still "works" for the on-call team, which is why it gets left that way, but now they can restart every VM in the subscription, including production ones in other resource groups. Remove that assignment again afterwards.

For a scope problem the other way round, try the simulator's AZ-104 incident "Nightly reports export fails with 403 after key access was disabled": a role that looks generous (Contributor) that still can't read blob data.

## Seen in the wild

Got a story about access granted one scope too high? Open an issue.

## Clean up

```powershell
./cleanup.ps1
```

It removes the role assignments for `TT-Lab VM Operator`, then the role, the group `TT-lab01-vm-operators` and the resource group `TT-lab01-rg`.

## Learn more

- [Azure custom roles](https://learn.microsoft.com/azure/role-based-access-control/custom-roles)
- [Understand scope for Azure RBAC](https://learn.microsoft.com/azure/role-based-access-control/scope-overview)
- [Assign Azure roles using the Azure portal](https://learn.microsoft.com/azure/role-based-access-control/role-assignments-portal)
- [Azure permissions for Compute](https://learn.microsoft.com/azure/role-based-access-control/permissions/compute)
