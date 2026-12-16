# Ship through a staging slot without pointing production at the staging database

| | |
| --- | --- |
| Exam | AZ-104: Deploy and manage Azure compute resources (create and configure Azure App Service: provision an App Service plan, configure deployment slots) |
| Time | about 30 minutes |
| Cost | Deployment slots need the Standard tier or above, so this uses a Standard S1 plan, billed by the hour for as long as the plan exists. Delete it the same day. The [pricing calculator](https://azure.microsoft.com/pricing/calculator/) shows the hourly rate for your region. |
| You need | An Azure subscription where you're Contributor or Owner. |

## Goal

A web app has a `staging` slot. Each slot must keep its own database setting through a swap, while the new feature flag should travel with the release into production. You'll set that up, swap, and check that production ends up with the new feature and the production database.

## Before you start

PowerShell 7.2 or later and the Az module, signed in to your lab subscription (see the first lab).

Web app names are global, so pick one nobody else has, for example `tt-lab04-` and your initials plus a number. The examples use `$app`:

```powershell
$app = 'tt-lab04-<your initials and a number>'
```

## Build it

### In the portal

1. Create a resource group called `TT-lab04-rg`.
2. Create a **Web App** in it: your unique name, **Publish** Code, any runtime stack, and a new App Service plan called `TT-lab04-plan` on **Standard S1**. Leave the rest as it is.
3. On the web app, open **Settings** > **Environment variables**. Add two app settings, then **Apply**:
   - `DB_NAME` = `shop-prod`, with **Deployment slot setting** ticked.
   - `FEATURE_NEWCHECKOUT` = `false`, with **Deployment slot setting** left unticked.
4. Open **Deployment** > **Deployment slots** > **Add**. Name it `staging` and choose to clone the configuration from the production app.
5. Open the `staging` slot's **Environment variables**. Change `DB_NAME` to `shop-staging` (still a slot setting) and `FEATURE_NEWCHECKOUT` to `true`. **Apply**.
6. Back on **Deployment slots**, select **Swap**: source `staging`, target production. Before you confirm, check the **Source slot changes** and **Target slot changes** tabs: they list the configuration that will change. `DB_NAME` shouldn't be in them. Select **Start swap**.

### Or with PowerShell

```powershell
New-AzResourceGroup -Name 'TT-lab04-rg' -Location 'uksouth'
New-AzAppServicePlan -ResourceGroupName 'TT-lab04-rg' -Name 'TT-lab04-plan' -Location 'uksouth' -Tier Standard -WorkerSize Small -NumberofWorkers 1
New-AzWebApp -ResourceGroupName 'TT-lab04-rg' -Name $app -Location 'uksouth' -AppServicePlan 'TT-lab04-plan'

Set-AzWebApp -ResourceGroupName 'TT-lab04-rg' -Name $app -AppSettings @{ DB_NAME = 'shop-prod'; FEATURE_NEWCHECKOUT = 'false' }
Set-AzWebAppSlotConfigName -ResourceGroupName 'TT-lab04-rg' -Name $app -AppSettingNames 'DB_NAME'

New-AzWebAppSlot -ResourceGroupName 'TT-lab04-rg' -Name $app -Slot 'staging'
Set-AzWebAppSlot -ResourceGroupName 'TT-lab04-rg' -Name $app -Slot 'staging' -AppSettings @{ DB_NAME = 'shop-staging'; FEATURE_NEWCHECKOUT = 'true' }

Switch-AzWebAppSlot -ResourceGroupName 'TT-lab04-rg' -Name $app -SourceSlotName 'staging' -DestinationSlotName 'production'
```

`Set-AzWebApp -AppSettings` and `Set-AzWebAppSlot -AppSettings` replace the whole list of app settings, so always pass every setting you want to keep.

## Check it

```powershell
./verify.ps1
```

After the swap, production should have `FEATURE_NEWCHECKOUT=true` and still `DB_NAME=shop-prod`.

## Break it

Untick **Deployment slot setting** on `DB_NAME` (or run `Set-AzWebAppSlotConfigName -ResourceGroupName 'TT-lab04-rg' -Name $app -RemoveAllAppSettingNames`), then swap again. Run `./verify.ps1`: one of the slots now has the other's database. In a real shop that's production writing orders into the staging database.

That's the simulator's AZ-104 incident "After last night's slot swap, the live shop is writing to the staging database". Its opposite, a feature flag wrongly marked as a slot setting so it never reaches production, is "New checkout shipped, but production still shows the old one".

## Seen in the wild

Got a slot-swap story? Open an issue.

## Clean up

```powershell
./cleanup.ps1
```

It deletes the resource group `TT-lab04-rg`, which removes the plan, the app and its slot. This is the step that stops the hourly charge.

## Learn more

- [Set up staging environments in Azure App Service](https://learn.microsoft.com/azure/app-service/deploy-staging-slots)
- [Configure an App Service app: app settings](https://learn.microsoft.com/azure/app-service/configure-common)
- [Azure App Service plan overview](https://learn.microsoft.com/azure/app-service/overview-hosting-plans)
