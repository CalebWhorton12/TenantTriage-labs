# Block email on devices that aren't compliant, starting with a pilot group

| | |
| --- | --- |
| Exam | MD-102: Protect devices (create, assign and monitor compliance policies; implement Conditional Access policies for devices) |
| Time | about 40 minutes, plus time for a device to check in if you test with one |
| Cost | Free with a trial. You need Microsoft Intune and Microsoft Entra ID P1, both in a Microsoft 365 E3 or E5 trial or an Enterprise Mobility + Security E3 trial. |
| You need | A test tenant (never your work one) where you're Intune Administrator and Conditional Access Administrator, or Global Administrator. A Windows device enrolled in Intune is optional, for seeing the result on a real machine. |

## Goal

A Windows compliance policy that requires BitLocker, Secure Boot and code integrity, assigned to a pilot group, and a Conditional Access policy that only lets that group into Office 365 from compliant devices. The Conditional Access policy stays in report-only, so you can see who it would block before anyone is blocked.

## Before you start

- PowerShell 7.2 or later and the Microsoft Graph PowerShell SDK: `Install-Module Microsoft.Graph -Scope CurrentUser`.
- Sign in to the test tenant and check the tenant ID:

```powershell
Connect-MgGraph -Scopes 'Group.ReadWrite.All','DeviceManagementConfiguration.ReadWrite.All','Policy.ReadWrite.ConditionalAccess','Policy.Read.All','Application.Read.All'
(Get-MgContext).TenantId
```

- If you did the SC-300 break-glass lab, keep its `TT-lab-ca-exclusions` group. This lab excludes it.

## Build it

### 1. Pilot group

Microsoft Entra admin center > **Entra ID** > **Groups** > **New group**: type **Security**, name `TT-lab-md102-pilot`, add one test user.

### 2. Compliance policy

Microsoft Intune admin center > **Devices** > **Manage devices** > **Compliance** > **Create policy**. Platform **Windows 10 and later**.

1. Name `TT-Windows baseline`.
2. **Device Health**: **Require BitLocker**, **Require Secure Boot to be enabled on the device** and **Require code integrity** all set to **Require**.
3. **Actions for noncompliance**: leave the default action, **Mark device noncompliant**, as it is.
4. **Assignments**: include `TT-lab-md102-pilot`. **Create**.

Intune only measures BitLocker at boot, so a device that has just finished encrypting needs a restart before it shows as compliant.

### 3. Conditional Access policy, in report-only

Microsoft Entra admin center > **Entra ID** > **Conditional Access** > **Policies** > **New policy**:

1. Name `TT-Require compliant device for Office 365`.
2. **Users or workload identities**: include `TT-lab-md102-pilot`. Exclude `TT-lab-ca-exclusions` if you have it.
3. **Target resources** > **Resources** > **Select resources**: **Office 365**.
4. **Grant**: **Grant access**, tick **Require device to be marked as compliant**, then **Select**.
5. **Enable policy**: **Report-only**. **Create**.

### 4. Look at the result

If you have a test device enrolled for the pilot user, open it in Intune (**Devices** > **All devices**) and check **Device compliance**. Then have the user open Outlook on the web, and look at the sign-in in **Entra ID** > **Monitoring & health** > **Sign-in logs** > **Report-only** tab, which shows whether this policy would have blocked them.

### Or with PowerShell

The portal is the safer route for the compliance policy. This is the same thing through Microsoft Graph:

```powershell
$grp = New-MgGroup -DisplayName 'TT-lab-md102-pilot' -MailEnabled:$false -MailNickname 'TT-lab-md102-pilot' -SecurityEnabled

$policy = Invoke-MgGraphRequest -Method POST -Uri 'v1.0/deviceManagement/deviceCompliancePolicies' -Body @{
  '@odata.type'         = '#microsoft.graph.windows10CompliancePolicy'
  displayName           = 'TT-Windows baseline'
  bitLockerEnabled      = $true
  secureBootEnabled     = $true
  codeIntegrityEnabled  = $true
  scheduledActionsForRule = @(@{
    ruleName = 'PasswordRequired'
    scheduledActionConfigurations = @(@{ actionType = 'block'; gracePeriodHours = 0; notificationTemplateId = ''; notificationMessageCCList = @() })
  })
}
Invoke-MgGraphRequest -Method POST -Uri "v1.0/deviceManagement/deviceCompliancePolicies/$($policy.id)/assign" -Body @{
  assignments = @(@{ target = @{ '@odata.type' = '#microsoft.graph.groupAssignmentTarget'; groupId = $grp.Id } })
}

$excl = Get-MgGroup -Filter "displayName eq 'TT-lab-ca-exclusions'" | Select-Object -First 1
New-MgIdentityConditionalAccessPolicy -BodyParameter @{
  displayName = 'TT-Require compliant device for Office 365'
  state       = 'enabledForReportingButNotEnforced'
  conditions  = @{
    users          = @{ includeGroups = @($grp.Id); excludeGroups = @($excl.Id | Where-Object { $_ }) }
    applications   = @{ includeApplications = @('Office365') }
    clientAppTypes = @('all')
  }
  grantControls = @{ operator = 'OR'; builtInControls = @('compliantDevice') }
}
```

`scheduledActionsForRule` is the "mark device noncompliant" action that the portal adds for you. Graph calls need it spelled out.

## Check it

```powershell
./verify.ps1
```

## Break it

Edit the Conditional Access policy and, under **Users**, exclude `TT-lab-md102-pilot` "just for now" while someone sorts out their laptop. Run `./verify.ps1`: the policy is still listed and still in report-only, but it now applies to nobody. Exclusions that never get removed are one of the most common reasons a device policy quietly stops working.

That's the simulator's MD-102 incident "Every new Autopilot laptop is blocked from email" turned around: there, an exclusion was left on the wrong side. Put the group back afterwards.

## Seen in the wild

Got a story about a compliance rollout? Open an issue.

## Clean up

```powershell
./cleanup.ps1
```

It deletes the Conditional Access policy, the compliance policy `TT-Windows baseline` and the group `TT-lab-md102-pilot`. It leaves `TT-lab-ca-exclusions` alone, because the SC-300 lab owns it.

## Learn more

- [Create a compliance policy in Microsoft Intune](https://learn.microsoft.com/intune/intune-service/protect/create-compliance-policy)
- [Windows compliance settings](https://learn.microsoft.com/intune/intune-service/protect/compliance-policy-create-windows)
- [Require a compliant device with Conditional Access](https://learn.microsoft.com/entra/identity/conditional-access/policy-all-users-device-compliance)
- [Report-only mode](https://learn.microsoft.com/entra/identity/conditional-access/concept-conditional-access-report-only)
