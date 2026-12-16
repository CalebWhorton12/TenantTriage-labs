# TenantTriage labs

Hands-on labs for Microsoft 365 and Azure exams, done in your own test subscription. Build it, check it with a script, break it on purpose, then clean up.

These go with [TenantTriage](https://tenanttriage.pages.dev), a free browser simulator where you fix broken tenants and get graded on the fix and on what you broke. The simulator is the safe place to practise. These labs are the real portal, with real costs, so each one says up front what it costs and what you need.

## AZ-104 labs

| Lab | You'll practise | Cost |
| --- | --- | --- |
| [00 Budgets and tags](labs/az104-00-budgets-and-tags) | A budget with actual and forecast alerts, tags on a resource group | Free |
| [01 Custom role](labs/az104-01-rbac-custom-role) | A least-privilege custom role, assigned to a group at resource group scope | Free |
| [02 Policy and locks](labs/az104-02-policy-and-locks) | Allowed locations, a required tag, a delete lock, and proving each one works | Free |
| [03 VM with Bicep](labs/az104-03-vm-bicep-zones) | Deploy into an availability zone, resize, add a disk, auto-shutdown | Pennies per hour while it runs |
| [04 Deployment slots](labs/az104-04-app-service-slots) | Slot settings that stay put, settings that move, and a swap | Standard plan, billed hourly |
| [05 Monitoring and alerts](labs/az104-05-monitor-alerts) | Activity log to Log Analytics, a KQL query, a metric alert and an action group | Close to nothing |

Do lab 00 first. It sets a budget, so you hear about it if anything is left running.

## Microsoft 365 labs

These need a test tenant with trial licences. Use a fresh trial tenant, never a work one.

| Lab | You'll practise | Licence |
| --- | --- | --- |
| [SC-300 01 Break-glass and Conditional Access](labs/sc300-01-breakglass-ca) | An emergency access account, an exclusion group, an MFA-for-admins policy in report-only, and the What If tool | Entra ID P1 or P2 |
| [MD-102 01 Compliance and Conditional Access](labs/md102-01-compliance-ca) | A Windows compliance policy for a pilot group, and a report-only policy that requires a compliant device for Office 365 | Intune and Entra ID P1 |

The Microsoft 365 labs use the Microsoft Graph PowerShell SDK (`Install-Module Microsoft.Graph -Scope CurrentUser`) and sign in with `Connect-MgGraph`. Each README lists the scopes it needs.

More are planned: Autopilot and the Enrollment Status Page, Win32 apps, Remediations, authentication methods and passkeys, and Privileged Identity Management. [Ask for a lab](../../issues/new?template=request-a-lab.yml) if there's one you want sooner.

## How each lab works

Every lab folder has the same parts:

- **README.md**: the goal, what it costs, what you need, and the steps in the portal and in PowerShell.
- **verify.ps1**: read-only checks that print PASS or FAIL for each part, so you know when you're done.
- **Break it**: one realistic mistake to make on purpose, and the matching incident in the TenantTriage simulator.
- **cleanup.ps1**: deletes what the lab made. It only ever deletes things whose names start with `TT-`.

You need PowerShell 7.2 or later and the Az module (`Install-Module Az -Scope CurrentUser`). Run the scripts from inside the lab's folder:

```powershell
Connect-AzAccount
Set-AzContext -Subscription '<your lab subscription>'
cd labs/az104-00-budgets-and-tags
./verify.ps1
```

## Stay safe

- Use a subscription or tenant that's only for learning, never a work one. Every script prints the subscription it's about to use.
- Read a script before you run it. They're short on purpose.
- Clean up the same day. Lab 00's budget is your safety net, not a guarantee: Azure evaluates budgets about once a day.

## The releases on this repo

The [releases](../../releases) are signed lab packs that the TenantTriage app downloads to get new and corrected scenarios without a site update. You don't need to download them yourself.

## Help and support

- [Request a lab](../../issues/new?template=request-a-lab.yml).
- [Report a step that doesn't match the real portal](../../issues/new?template=portal-mismatch.yml). Microsoft moves things around, and screenshots help.
- If the labs helped you pass, you can [buy me a coffee](https://buymeacoffee.com/calebwhorton).

The labs are written with help from AI and checked against Microsoft Learn. Each one links the Learn pages it's based on. If something's wrong, an issue is the fastest way to get it fixed.

## Licence

The labs, scripts and templates are open source under the [MIT licence](LICENSE). You can use, copy, change and share them, including for training at work, as long as you keep the copyright notice.

## Legal

TenantTriage is an independent training project. It is not affiliated with or endorsed by Microsoft. Labs are original and contain no exam questions. You're responsible for any charges in your own subscription. Microsoft, Azure, Entra and Intune are trademarks of Microsoft.
