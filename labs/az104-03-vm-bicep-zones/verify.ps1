#Requires -Version 7.2
#Requires -Modules Az.Accounts, Az.Resources, Az.Compute, Az.Network
# Checks the "VM with Bicep" lab. Read-only: it changes nothing.
. "$PSScriptRoot/../_common/TTLab.ps1"

$null = Assert-TTContext
$rgName = 'TT-lab03-rg'
$vm = Get-AzVM -ResourceGroupName $rgName -Name 'TT-lab03-vm' -ErrorAction SilentlyContinue
$status = if ($vm) { Get-AzVM -ResourceGroupName $rgName -Name 'TT-lab03-vm' -Status } else { $null }

Test-TT "VM TT-lab03-vm exists" { $null -ne $vm } "Deploy main.bicep into TT-lab03-rg."
Test-TT "It's in an availability zone" { @($vm.Zones).Count -eq 1 } "Zones: none. The template sets zones: [ zone ]."
Test-TT "It has no public IP" {
    $nicIds = $vm.NetworkProfile.NetworkInterfaces.Id
    $pips = foreach ($id in $nicIds) { (Get-AzNetworkInterface -ResourceId $id).IpConfigurations.PublicIpAddress }
    @($pips | Where-Object { $_ }).Count -eq 0
}
Test-TT "It has been resized from the size it was deployed at" {
    $vm.Tags['DeployedSize'] -and $vm.HardwareProfile.VmSize -ne $vm.Tags['DeployedSize']
} "Deployed at $($vm.Tags['DeployedSize']), now $($vm.HardwareProfile.VmSize)."

$data = $vm.StorageProfile.DataDisks | Where-Object { $_.Lun -eq 0 } | Select-Object -First 1
Test-TT "A data disk is attached at LUN 0" { $null -ne $data }
Test-TT "The data disk is in the VM's zone" {
    $d = Get-AzDisk -ResourceGroupName $rgName -DiskName $data.Name
    @($d.Zones)[0] -eq @($vm.Zones)[0]
}

$schedules = @(Get-AzResource -ResourceGroupName $rgName -ResourceType 'Microsoft.DevTestLab/schedules' -ExpandProperties -ErrorAction SilentlyContinue)
Test-TT "Auto-shutdown is on for this VM" {
    @($schedules | Where-Object { $_.Properties.targetResourceId -eq $vm.Id -and $_.Properties.status -eq 'Enabled' }).Count -gt 0
} "Set it under the VM's Operations > Auto-shutdown."

$power = ($status.Statuses | Where-Object { $_.Code -like 'PowerState/*' }).Code
Test-TT "It isn't stopped-but-still-allocated (still billing for compute)" { $power -ne 'PowerState/stopped' } "Power state is $power. Stop it from Azure to deallocate it."

Complete-TT
