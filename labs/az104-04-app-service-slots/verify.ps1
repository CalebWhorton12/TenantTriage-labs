#Requires -Version 7.2
#Requires -Modules Az.Accounts, Az.Websites
# Checks the "deployment slots" lab. Read-only: it changes nothing.
. "$PSScriptRoot/../_common/TTLab.ps1"

$null = Assert-TTContext
$rgName = 'TT-lab04-rg'

$plan = Get-AzAppServicePlan -ResourceGroupName $rgName -Name 'TT-lab04-plan' -ErrorAction SilentlyContinue
$site = Get-AzWebApp -ResourceGroupName $rgName -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike '*/*' } | Select-Object -First 1
$prod = if ($site) { Get-AzWebApp -ResourceGroupName $rgName -Name $site.Name } else { $null }
$stg  = if ($site) { Get-AzWebAppSlot -ResourceGroupName $rgName -Name $site.Name -Slot 'staging' -ErrorAction SilentlyContinue } else { $null }
$sticky = if ($site) { (Get-AzWebAppSlotConfigName -ResourceGroupName $rgName -Name $site.Name).AppSettingNames } else { @() }

function Get-Setting($app, $name) { ($app.SiteConfig.AppSettings | Where-Object Name -eq $name).Value }

Test-TT "App Service plan TT-lab04-plan exists" { $null -ne $plan }
Test-TT "The plan's tier supports slots (Standard or above)" { $plan.Sku.Tier -match '^(Standard|Premium|PremiumV2|PremiumV3|PremiumV4|Isolated|IsolatedV2)$' } "Tier is $($plan.Sku.Tier). Free, Shared and Basic plans have no deployment slots."
Test-TT "A web app exists in $rgName" { $null -ne $prod }
Test-TT "It has a slot called staging" { $null -ne $stg }
Test-TT "DB_NAME is a deployment slot setting" { @($sticky) -contains 'DB_NAME' } "Tick Deployment slot setting on DB_NAME."
Test-TT "FEATURE_NEWCHECKOUT isn't a slot setting, so it moves with a swap" { @($sticky) -notcontains 'FEATURE_NEWCHECKOUT' }
Test-TT "Production uses the production database" { (Get-Setting $prod 'DB_NAME') -eq 'shop-prod' } "Production DB_NAME is '$(Get-Setting $prod 'DB_NAME')'."
Test-TT "Staging uses the staging database" { (Get-Setting $stg 'DB_NAME') -eq 'shop-staging' } "Staging DB_NAME is '$(Get-Setting $stg 'DB_NAME')'."
Test-TT "The swap brought the new checkout to production" { (Get-Setting $prod 'FEATURE_NEWCHECKOUT') -eq 'true' } "Swap staging into production."

Complete-TT
