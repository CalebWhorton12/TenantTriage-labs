# Keep a resource group in one region, make it tagged, and stop it being deleted

| | |
| --- | --- |
| Exam | AZ-104: Manage Azure identities and governance (implement and manage Azure Policy; configure resource locks; manage tags) |
| Time | about 30 minutes |
| Cost | Free. Policy assignments, locks and network security groups cost nothing. |
| You need | An Azure subscription where you're Owner, or Resource Policy Contributor plus Contributor. Creating and removing locks needs Owner or User Access Administrator. |

## Goal

The finance team's resource group must only hold resources in one region, every resource in it must carry an `Owner` tag, and nobody should be able to delete anything in it by accident. You'll do the first two with built-in Azure Policy definitions and the third with a resource lock, then prove each one by trying to break it.

## Before you start

PowerShell 7.2 or later and the Az module, signed in to your lab subscription (see the first lab). The examples use `uksouth`. Use your own region if you like, but use the same one throughout.

## Build it

### In the portal

1. Create a resource group called `TT-lab02-rg` in UK South.
2. Search for **Policy**, open **Assignments** and select **Assign policy**.
3. **Scope**: your subscription, then resource group `TT-lab02-rg`. **Policy definition**: search for and pick the built-in **Allowed locations**. **Assignment name**: `TT-lab02-allowed-locations`.
4. On **Parameters**, untick **Only show parameters that need input or review** if it hides them, and set **Allowed locations** to **UK South** only. Select **Review + create** > **Create**.
5. Assign a second policy the same way: built-in **Require a tag on resources**, scope `TT-lab02-rg`, name `TT-lab02-require-owner-tag`, **Tag Name** `Owner`.
6. Wait a few minutes for the assignments to apply, then test them. In `TT-lab02-rg`, create a **Network security group**:
   - Region **West Europe**, name `TT-lab02-nsg-wrong`: the create should fail validation, citing the locations policy.
   - Region **UK South**, name `TT-lab02-nsg`, no tags: it should fail, citing the tag policy.
   - Region **UK South**, name `TT-lab02-nsg`, tag `Owner` = your name: it should succeed.
7. On `TT-lab02-rg`, open **Settings** > **Locks** > **Add**. Name `TT-lab02-lock`, **Lock type** **Delete**. Select **OK**.
8. Try to delete `TT-lab02-nsg`. It should be refused because of the lock. Then try changing one of its rules: that still works, because a Delete lock only blocks deletion.

### Or with PowerShell

```powershell
$rg = New-AzResourceGroup -Name 'TT-lab02-rg' -Location 'uksouth'

$builtIn = Get-AzPolicyDefinition -Builtin
$locDef  = $builtIn | Where-Object { ($_.DisplayName ?? $_.Properties.DisplayName) -eq 'Allowed locations' }
$tagDef  = $builtIn | Where-Object { ($_.DisplayName ?? $_.Properties.DisplayName) -eq 'Require a tag on resources' }

New-AzPolicyAssignment -Name 'TT-lab02-allowed-locations' -PolicyDefinition $locDef -Scope $rg.ResourceId `
  -PolicyParameterObject @{ listOfAllowedLocations = @('uksouth') }
New-AzPolicyAssignment -Name 'TT-lab02-require-owner-tag' -PolicyDefinition $tagDef -Scope $rg.ResourceId `
  -PolicyParameterObject @{ tagName = 'Owner' }

# Give the assignments a few minutes, then:
New-AzNetworkSecurityGroup -Name 'TT-lab02-nsg-wrong' -ResourceGroupName 'TT-lab02-rg' -Location 'westeurope' -Tag @{ Owner = 'me' }   # denied: region
New-AzNetworkSecurityGroup -Name 'TT-lab02-nsg' -ResourceGroupName 'TT-lab02-rg' -Location 'uksouth'                                   # denied: no tag
New-AzNetworkSecurityGroup -Name 'TT-lab02-nsg' -ResourceGroupName 'TT-lab02-rg' -Location 'uksouth' -Tag @{ Owner = 'me' }            # allowed

New-AzResourceLock -LockName 'TT-lab02-lock' -LockLevel CanNotDelete -ResourceGroupName 'TT-lab02-rg' -LockNotes 'Lab lock' -Force
Remove-AzNetworkSecurityGroup -Name 'TT-lab02-nsg' -ResourceGroupName 'TT-lab02-rg' -Force   # refused: ScopeLocked
```

The portal calls the lock type **Delete**. PowerShell and the API call the same thing `CanNotDelete`.

## Check it

```powershell
./verify.ps1
```

## Break it

Edit `TT-lab02-allowed-locations` and set **Policy enforcement** to **Disabled**. Create `TT-lab02-nsg-wrong` in West Europe again (with an `Owner` tag): this time it works, and Azure Policy will only report it as non-compliant after its next evaluation. Run `./verify.ps1` and it flags both the switched-off enforcement and the resource in the wrong region.

Then try deleting the whole resource group. The lock stops that too, which is the point, and is also why the clean-up script removes `TT-` locks first.

## Seen in the wild

Got a story about a policy left in audit mode, or a lock that blocked a change window? Open an issue.

## Clean up

```powershell
./cleanup.ps1
```

It removes locks named `TT-...` on the resource group, the two `TT-lab02-...` policy assignments, and the resource group `TT-lab02-rg`.

## Learn more

- [What is Azure Policy?](https://learn.microsoft.com/azure/governance/policy/overview)
- [Quickstart: Create a policy assignment to identify non-compliant resources](https://learn.microsoft.com/azure/governance/policy/assign-policy-portal)
- [Azure Policy assignment structure: enforcement mode](https://learn.microsoft.com/azure/governance/policy/concepts/assignment-structure)
- [Lock your resources to protect your infrastructure](https://learn.microsoft.com/azure/azure-resource-manager/management/lock-resources)
