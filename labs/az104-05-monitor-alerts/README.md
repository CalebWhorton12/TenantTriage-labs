# Collect the activity log, query it with KQL, and alert someone who'll actually see it

| | |
| --- | --- |
| Exam | AZ-104: Monitor and maintain Azure resources (monitor resources in Azure Monitor: metrics, log settings, queries, alert rules, action groups) |
| Time | about 35 minutes |
| Cost | Close to nothing for a short lab. Activity log data has no ingestion charge in Log Analytics, the storage account stays empty, and a handful of alert emails costs next to nothing. A metric alert rule has a small monthly charge, so delete it when you're done. |
| You need | An Azure subscription where you're Owner, or Contributor plus Monitoring Contributor. |

## Goal

Send your subscription's activity log to a Log Analytics workspace, find out with a KQL query who did what in a resource group, and set up a metric alert that emails you through an action group. Then make the classic mistake, an alert that fires and tells nobody, and catch it.

## Before you start

PowerShell 7.2 or later and the Az module, signed in to your lab subscription (see the first lab). Storage account names are global and can only use lowercase letters and numbers, so the examples use `$sa`:

```powershell
$sa = 'ttlab05<your initials and a number>'
$me = '<your email address>'
```

## Build it

### 1. Workspace and storage account

```powershell
New-AzResourceGroup -Name 'TT-lab05-rg' -Location 'uksouth'
$law = New-AzOperationalInsightsWorkspace -ResourceGroupName 'TT-lab05-rg' -Name 'TT-lab05-law' -Location 'uksouth' -Sku PerGB2018
$st  = New-AzStorageAccount -ResourceGroupName 'TT-lab05-rg' -Name $sa -Location 'uksouth' -SkuName Standard_LRS -Kind StorageV2
```

Or create both in the portal: **Log Analytics workspaces** > **Create**, and **Storage accounts** > **Create** (Standard, LRS).

### 2. Send the activity log to the workspace

In the portal, open **Monitor** > **Activity log** > **Export Activity Logs** > **Add diagnostic setting**. Name it `TT-lab05-activity`, tick the **Administrative** category, choose **Send to Log Analytics workspace**, pick `TT-lab05-law`, and **Save**.

This is a subscription-level setting, so it collects activity from every resource group, not just this lab's.

### 3. Action group

In the portal: **Monitor** > **Alerts** > **Action groups** > **Create**. Resource group `TT-lab05-rg`, name `TT-lab05-ag`, display name `ttlab05`. On **Notifications**, add an email notification with your address. **Review + create**.

Or:

```powershell
$email = New-AzActionGroupEmailReceiverObject -Name 'me' -EmailAddress $me
$ag = New-AzActionGroup -Name 'TT-lab05-ag' -ResourceGroupName 'TT-lab05-rg' -Location 'Global' -GroupShortName 'ttlab05' -EmailReceiver $email -Enabled
```

Without `-Enabled`, the cmdlet creates the action group switched off.

### 4. Metric alert rule

In the portal, open the storage account > **Monitoring** > **Alerts** > **Create** > **Alert rule**. Signal **Transactions**, aggregation **Total**, operator **Greater than**, threshold `100`, check every 5 minutes over the last 5 minutes. On **Actions**, select `TT-lab05-ag`. Name the rule `TT-lab05-transactions`, severity 3, and create it.

Or:

```powershell
$crit = New-AzMetricAlertRuleV2Criteria -MetricName 'Transactions' -TimeAggregation Total -Operator GreaterThan -Threshold 100
Add-AzMetricAlertRuleV2 -Name 'TT-lab05-transactions' -ResourceGroupName 'TT-lab05-rg' -WindowSize 0:5 -Frequency 0:5 `
  -TargetResourceId $st.Id -Condition $crit -ActionGroupId $ag.Id -Severity 3
```

### 5. Query the activity log with KQL

Activity takes a few minutes to arrive. Then open `TT-lab05-law` > **Logs**, switch to KQL mode if it opens in simple mode, and run:

```kusto
AzureActivity
| where ResourceGroup =~ "TT-lab05-rg"
| summarize Operations = count() by OperationNameValue, Caller
| order by Operations desc
```

You should see yourself creating the storage account, the action group and the alert rule.

## Check it

```powershell
./verify.ps1
```

If only the query check fails, wait ten minutes for the activity log to arrive and try again.

## Break it

Edit `TT-lab05-transactions` and remove the action group from **Actions**. The rule still evaluates and still fires, and the portal still lists it as enabled, but nobody is told. Run `./verify.ps1` to see it caught.

That's the simulator's AZ-104 incident "vm-web01 maxed out its CPU for hours and on-call was never paged". Put the action group back afterwards.

## Seen in the wild

Got a story about an alert nobody received? Open an issue.

## Clean up

```powershell
./cleanup.ps1
```

It deletes the subscription diagnostic setting `TT-lab05-activity` and the resource group `TT-lab05-rg` (workspace, storage account, action group and alert rule).

## Learn more

- [Azure Monitor activity log](https://learn.microsoft.com/azure/azure-monitor/platform/activity-log)
- [Create a metric alert rule](https://learn.microsoft.com/azure/azure-monitor/alerts/alerts-create-metric-alert-rule)
- [Action groups](https://learn.microsoft.com/azure/azure-monitor/alerts/action-groups)
- [Log queries in Azure Monitor](https://learn.microsoft.com/azure/azure-monitor/logs/log-query-overview)
