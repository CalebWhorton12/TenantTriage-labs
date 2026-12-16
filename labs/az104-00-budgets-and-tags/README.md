# Set a budget and cost alerts before you build anything

| | |
| --- | --- |
| Exam | AZ-104: Manage Azure identities and governance (manage costs by using alerts, budgets and Azure Advisor recommendations; manage tags) |
| Time | about 15 minutes |
| Cost | Free. Budgets and tags cost nothing, and this lab creates no billable resources. |
| You need | An Azure subscription where you're Owner, or Contributor plus Cost Management Contributor. A brand-new subscription can take up to 48 hours before budgets are available. |

## Goal

Every other lab in this repo spends real money, so this one comes first. By the end, the resource group your labs use has a monthly budget that emails you when actual spend passes 80% and when Azure forecasts you'll pass 100%, and it's tagged so you can find it in cost reports.

A budget only warns you. It never stops or deletes anything.

## Before you start

- PowerShell 7.2 or later, and the Az module: `Install-Module Az -Scope CurrentUser`.
- Sign in and point at your lab subscription:

```powershell
Connect-AzAccount
Set-AzContext -Subscription '<your lab subscription name or ID>'
```

## Build it

### In the portal

1. Create a resource group called `TT-lab00-rg` in the region you'll use for the labs.
2. On the resource group, open **Tags** and add `CostCentre` = `Labs` and `Environment` = `Lab`. Select **Apply**.
3. Still on the resource group, open **Budgets** (under **Cost Management**) and select **Add**.
4. Name it `TT-lab00-budget`. Leave **Reset period** as **Monthly** and the start date as the first day of this month. Set **Amount** to a figure you'd be unhappy to go past in a month, such as 10.
5. Select **Next** to set alert conditions:
   - Type **Actual**, **% of budget** `80`.
   - Type **Forecasted**, **% of budget** `100`.
6. Under **Alert recipients (email)**, enter your own email address. Select **Create**.

### Or with PowerShell

Microsoft's budget tutorial notes that budgets created with the `New-AzConsumptionBudget` cmdlet don't send notifications, and recommends the REST API instead. So this uses the REST API through `Invoke-AzRestMethod`:

```powershell
$rg  = 'TT-lab00-rg'
$me  = '<your email address>'
$sub = (Get-AzContext).Subscription.Id

New-AzResourceGroup -Name $rg -Location 'uksouth' -Tag @{ CostCentre = 'Labs'; Environment = 'Lab' }

$start = (Get-Date).ToString('yyyy-MM-01T00:00:00Z')   # budgets must start on the 1st
$body = @{
  properties = @{
    category   = 'Cost'
    amount     = 10
    timeGrain  = 'Monthly'
    timePeriod = @{ startDate = $start }
    notifications = @{
      Actual_80     = @{ enabled = $true; operator = 'GreaterThan'; threshold = 80;  thresholdType = 'Actual';     contactEmails = @($me) }
      Forecast_100  = @{ enabled = $true; operator = 'GreaterThan'; threshold = 100; thresholdType = 'Forecasted'; contactEmails = @($me) }
    }
  }
} | ConvertTo-Json -Depth 10

Invoke-AzRestMethod -Method PUT -Payload $body `
  -Path "/subscriptions/$sub/resourceGroups/$rg/providers/Microsoft.Consumption/budgets/TT-lab00-budget?api-version=2026-06-01"
```

Change `uksouth` to your region if you're not in the UK.

## Check it

```powershell
./verify.ps1
```

Every line should say PASS. If the budget check fails straight after creating it in the portal, wait a minute and run it again.

## Break it

Edit the budget, open the alert conditions, and remove your email address from the recipients (or untick the alert). Run `./verify.ps1` again: the budget still exists, but nobody hears when it's breached. That's the most common way a budget fails quietly.

In the TenantTriage simulator, the AZ-104 incident "Out-of-hours disk alert reached nobody" is the same mistake on an alert rule.

Put your email back before you move on.

## Seen in the wild

Got a story about a budget nobody was watching? Open an issue and it may end up here.

## Clean up

```powershell
./cleanup.ps1
```

It deletes the budget `TT-lab00-budget` and the resource group `TT-lab00-rg`.

If you'd rather keep a safety net while you do the other labs, skip the clean-up and add the same kind of budget at subscription level instead (subscription, then **Budgets**). Each later lab makes its own `TT-` resource group so it can be deleted in one go.

## Learn more

- [Tutorial: Create and manage budgets](https://learn.microsoft.com/azure/cost-management-billing/costs/tutorial-acm-create-budgets)
- [Use tags to organize your Azure resources](https://learn.microsoft.com/azure/azure-resource-manager/management/tag-resources)
- [Budgets REST API](https://learn.microsoft.com/rest/api/consumption/budgets)
