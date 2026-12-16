# Set up a break-glass account, then require MFA for admins without locking yourself out

| | |
| --- | --- |
| Exam | SC-300: Implement authentication and access management (plan, implement and test Conditional Access policies; emergency access accounts) |
| Time | about 40 minutes |
| Cost | Free with a trial. Conditional Access needs Microsoft Entra ID P1 or P2, which comes with a Microsoft 365 E3 or E5 trial or an Entra ID P2 trial. |
| You need | A test tenant (never your work one) where you're Global Administrator, with Entra ID P1 or P2. |

## Goal

Microsoft's guidance is to keep at least two cloud-only emergency access ("break-glass") accounts with permanent Global Administrator, and to exclude them from Conditional Access policies that could block sign-in. You'll create one, put it in an exclusion group, build a policy that requires MFA for admin roles in **report-only** mode, and use the What If tool to prove the policy would catch your admins but not the break-glass account, before anyone turns it on.

The policy stays in report-only for the whole lab, so nothing here can lock you out.

## Before you start

- PowerShell 7.2 or later and the Microsoft Graph PowerShell SDK: `Install-Module Microsoft.Graph -Scope CurrentUser`.
- If your test tenant still has **security defaults** on, Conditional Access policies can't be turned on alongside them. For this lab you only need report-only, which you can create either way. Don't turn security defaults off in a tenant you care about without other MFA policies ready.
- Sign in to the test tenant:

```powershell
Connect-MgGraph -Scopes 'User.ReadWrite.All','Group.ReadWrite.All','RoleManagement.ReadWrite.Directory','Policy.ReadWrite.ConditionalAccess','Policy.Read.All','Application.Read.All'
(Get-MgContext).TenantId
```

Check the tenant ID is your test tenant before you go on.

## Build it

### 1. The break-glass account

In the Microsoft Entra admin center, go to **Entra ID** > **Users** > **New user** > **Create new user**:

- User principal name `TT-breakglass01` on your `*.onmicrosoft.com` domain (not a custom domain, which could break if DNS or federation does).
- Display name `TT-breakglass01`. Let it generate a long password and store it somewhere offline and safe.

Then **Entra ID** > **Roles & admins** > **Global Administrator** > **Add assignments**, add `TT-breakglass01`. If you have Privileged Identity Management, make the assignment **Active** and **Permanent**, not eligible.

Microsoft recommends a passkey (FIDO2 security key) or certificate-based authentication for emergency accounts, because admin portals now require MFA for everyone, break-glass accounts included. Registering a passkey is worth doing in a real tenant. It isn't checked here.

### 2. The exclusion group

**Entra ID** > **Groups** > **New group**: type **Security**, name `TT-lab-ca-exclusions`, add `TT-breakglass01` as a member.

### 3. The policy, in report-only

**Entra ID** > **Conditional Access** > **Policies** > **New policy**:

1. Name: `TT-Require MFA for admins`.
2. Under **Assignments**, select **Users or workload identities**. Under **Include**, select **Directory roles** and tick **Global Administrator** (in a real tenant you'd add the other admin roles too).
3. Under **Exclude**, select **Users and groups** and pick `TT-lab-ca-exclusions`.
4. **Target resources** > **Resources** > **Include**: **All resources** (formerly All cloud apps).
5. **Access controls** > **Grant**: **Grant access**, tick **Require multifactor authentication**, then **Select**.
6. **Enable policy**: **Report-only**. **Create**.

### 4. Test it with What If

**Entra ID** > **Conditional Access** > **Policies** > **What If**:

- Pick your own admin account and run it. `TT-Require MFA for admins` should be in the list of policies that apply.
- Pick `TT-breakglass01` and run it. The policy should be in the list that doesn't apply, with the exclusion as the reason.

### Or with PowerShell

```powershell
$domain = (Get-MgDomain | Where-Object { $_.Id -like '*.onmicrosoft.com' -and $_.Id -notlike '*.mail.onmicrosoft.com' } | Select-Object -First 1).Id
$pw = Read-Host 'Long random password for TT-breakglass01' -AsSecureString | ConvertFrom-SecureString -AsPlainText
$bg = New-MgUser -DisplayName 'TT-breakglass01' -UserPrincipalName "TT-breakglass01@$domain" -MailNickname 'TT-breakglass01' `
  -AccountEnabled -PasswordProfile @{ Password = $pw; ForceChangePasswordNextSignIn = $false }

$ga = '62e90394-69f5-4237-9190-012177145e10'   # Global Administrator role template ID
New-MgRoleManagementDirectoryRoleAssignment -BodyParameter @{ principalId = $bg.Id; roleDefinitionId = $ga; directoryScopeId = '/' }

$grp = New-MgGroup -DisplayName 'TT-lab-ca-exclusions' -MailEnabled:$false -MailNickname 'TT-lab-ca-exclusions' -SecurityEnabled
New-MgGroupMember -GroupId $grp.Id -DirectoryObjectId $bg.Id

New-MgIdentityConditionalAccessPolicy -BodyParameter @{
  displayName = 'TT-Require MFA for admins'
  state       = 'enabledForReportingButNotEnforced'
  conditions  = @{
    users          = @{ includeRoles = @($ga); excludeGroups = @($grp.Id) }
    applications   = @{ includeApplications = @('All') }
    clientAppTypes = @('all')
  }
  grantControls = @{ operator = 'OR'; builtInControls = @('mfa') }
}
```

Use a long random password from your password manager, and store it offline as well.

## Check it

```powershell
./verify.ps1
```

## Break it

Edit the policy and remove `TT-lab-ca-exclusions` from **Exclude**, then run What If for `TT-breakglass01` again: the policy now applies to it. Run `./verify.ps1` to see it flagged. If the policy were on and the break-glass account had no MFA method that still works, that's how a tenant ends up with no way in.

That's the simulator's SC-300 incident "Emergency access accounts locked out by blanket MFA". Put the exclusion back afterwards.

## Seen in the wild

Got a story about a break-glass account that didn't work when it was needed? Open an issue.

## Clean up

```powershell
./cleanup.ps1
```

It deletes the policy `TT-Require MFA for admins`, removes the Global Administrator assignment from `TT-breakglass01`, and deletes the account and the group `TT-lab-ca-exclusions`. Deleted users and groups stay in **Deleted users** / **Deleted groups** for 30 days.

If you're keeping the tenant, keep a real break-glass account. Just give it a name that isn't `TT-`.

## Learn more

- [Manage emergency access admin accounts](https://learn.microsoft.com/entra/identity/role-based-access-control/security-emergency-access)
- [Conditional Access: require MFA for administrators](https://learn.microsoft.com/entra/identity/conditional-access/policy-old-require-mfa-admin)
- [Report-only mode](https://learn.microsoft.com/entra/identity/conditional-access/concept-conditional-access-report-only)
- [The Conditional Access What If tool](https://learn.microsoft.com/entra/identity/conditional-access/what-if-tool)
