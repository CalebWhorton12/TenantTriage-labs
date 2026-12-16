# Deploy a VM into an availability zone with Bicep, then resize it and add a disk

| | |
| --- | --- |
| Exam | AZ-104: Deploy and manage Azure compute resources (automate deployment by using ARM templates or Bicep files; create and configure virtual machines: sizes, disks, availability zones) |
| Time | about 40 minutes |
| Cost | A small B-series Linux VM and two small Standard SSD disks. For a few hours that's normally pennies, but check the [pricing calculator](https://azure.microsoft.com/pricing/calculator/) for your region. Compute stops costing when the VM is deallocated. The disks cost until you delete them. |
| You need | An Azure subscription where you're Contributor or Owner. |

## Goal

Deploy a VM from a Bicep file into availability zone 1, with no public IP. Then do the day-two jobs: resize it, attach a data disk, and set it to shut down every evening so it can't run all night by mistake.

## Before you start

- PowerShell 7.2 or later and the Az module, signed in to your lab subscription (see the first lab).
- The Bicep CLI, which Az PowerShell uses to deploy `.bicep` files: [Install Bicep](https://learn.microsoft.com/azure/azure-resource-manager/bicep/install).
- An SSH key pair. If you don't have one: `ssh-keygen -t rsa -b 4096 -f ~/.ssh/tt-lab03`. The VM has no public IP, so you won't SSH in during this lab. The key just means there's no password to leak.
- Check the size is offered in a zone in your region:

```powershell
Get-AzComputeResourceSku -Location 'uksouth' | Where-Object { $_.ResourceType -eq 'virtualMachines' -and $_.Name -eq 'Standard_B1s' } |
  Select-Object Name, @{ n = 'Zones'; e = { $_.LocationInfo.Zones } }, @{ n = 'Restrictions'; e = { $_.Restrictions.ReasonCode } }
```

If it shows a restriction, pick another small size and pass it as `-vmSize` below.

## Build it

### 1. Deploy the Bicep file

Read [main.bicep](main.bicep) first. Notice `zones: [ zone ]` on the VM, the `deleteOption` on the OS disk and NIC, and that there's no public IP resource.

```powershell
New-AzResourceGroup -Name 'TT-lab03-rg' -Location 'uksouth'
New-AzResourceGroupDeployment -ResourceGroupName 'TT-lab03-rg' -TemplateFile ./main.bicep `
  -sshPublicKey (Get-Content ~/.ssh/tt-lab03.pub -Raw)
```

In the portal, open **TT-lab03-rg** > **Settings** > **Deployments** to see the deployment and its inputs.

### 2. Resize it

Not every size can be reached without moving the VM to other hardware. List the sizes this VM can be resized to where it is now:

```powershell
Get-AzVMSize -ResourceGroupName 'TT-lab03-rg' -VMName 'TT-lab03-vm' | Sort-Object NumberOfCores, MemoryInMB | Select-Object -First 10
```

Pick one, for example `Standard_B2s`, then:

```powershell
$vm = Get-AzVM -ResourceGroupName 'TT-lab03-rg' -Name 'TT-lab03-vm'
$vm.HardwareProfile.VmSize = 'Standard_B2s'
Update-AzVM -VM $vm -ResourceGroupName 'TT-lab03-rg'
```

In the portal it's the VM's **Availability + scale** > **Size**. Changing the size of a running VM restarts it, and if the size you want isn't listed, stopping (deallocating) the VM may show more.

### 3. Attach a data disk

A zonal VM can only use a disk in the same zone.

```powershell
$cfg  = New-AzDiskConfig -Location 'uksouth' -Zone '1' -CreateOption Empty -DiskSizeGB 4 -SkuName StandardSSD_LRS
$disk = New-AzDisk -ResourceGroupName 'TT-lab03-rg' -DiskName 'TT-lab03-data' -Disk $cfg

$vm = Get-AzVM -ResourceGroupName 'TT-lab03-rg' -Name 'TT-lab03-vm'
$vm = Add-AzVMDataDisk -VM $vm -Name 'TT-lab03-data' -CreateOption Attach -ManagedDiskId $disk.Id -Lun 0
Update-AzVM -VM $vm -ResourceGroupName 'TT-lab03-rg'
```

In the portal: the VM's **Settings** > **Disks** > **Create and attach a new disk**.

### 4. Turn on auto-shutdown

In the portal, open the VM > **Operations** > **Auto-shutdown**. Turn it **On**, set a time such as 19:00, and set the **Time zone** to yours (it defaults to UTC). Optionally have it email you before it shuts down. Select **Save**.

## Check it

```powershell
./verify.ps1
```

## Break it

Shut the VM down from inside the operating system instead of from Azure. On the VM, open **Operations** > **Run command** > **RunShellScript**, run `sudo shutdown -h now`, and wait a minute.

The portal now shows the VM as **Stopped**, not **Stopped (deallocated)**. It's still holding its hardware, so you're still paying for compute. Run `./verify.ps1` to see it flagged, then fix it by selecting **Stop** in the portal (or `Stop-AzVM -ResourceGroupName 'TT-lab03-rg' -Name 'TT-lab03-vm' -Force`), which deallocates it.

## Seen in the wild

Got a story about a VM someone thought was off? Open an issue.

## Clean up

```powershell
./cleanup.ps1
```

It deletes the resource group `TT-lab03-rg`, which removes the VM, its disks, the NIC, the network and the auto-shutdown schedule.

## Learn more

- [Quickstart: Create an Ubuntu Linux VM using a Bicep file](https://learn.microsoft.com/azure/virtual-machines/linux/quick-create-bicep)
- [Availability zones overview](https://learn.microsoft.com/azure/reliability/availability-zones-overview)
- [Change the size of a virtual machine](https://learn.microsoft.com/azure/virtual-machines/sizes/resize-vm)
- [Attach a data disk with PowerShell](https://learn.microsoft.com/azure/virtual-machines/windows/attach-disk-ps) (written for Windows, but the zonal disk cmdlets are the same for Linux)
- [Auto-shutdown a VM](https://learn.microsoft.com/azure/virtual-machines/auto-shutdown-vm)
- [States and billing status of Azure Virtual Machines](https://learn.microsoft.com/azure/virtual-machines/states-billing)
