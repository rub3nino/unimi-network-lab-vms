# Windows — VirtualBox

[English](windows-virtualbox.md) | [Italiano](../it/windows-virtualbox.md)

Import the UniMi course `.ova` into Oracle VirtualBox on Windows (x86_64).

## Prerequisites

- Windows 10 or 11 (64-bit)
- [Oracle VirtualBox](https://www.virtualbox.org/) (current 7.x recommended)
- Enough free disk space for the extracted disk (check with `qemu-img info` after extract — see [troubleshooting](troubleshooting.md))
- Hardware virtualization enabled (Intel VT-x / AMD-V) in firmware

Download the `.ova` only from **official UniMi course channels** (Ariel / teacher instructions). This repository does not host or link to the images.

## GUI import

1. Open VirtualBox → **File** → **Import Appliance…**
2. Select your local `.ova`
3. Review the appliance settings → **Finish**
4. After import, open **Settings** for the VM and set:
   - **System → Processor**: `2` CPUs for `labreti2019`, `4` for `reti-e-cloud` (see `vms.json`)
   - **System → Motherboard → Base Memory**: `4096` MB for both profiles
   - Prefer **legacy BIOS** / do not force EFI if the imported appliance uses BIOS
5. Start the VM and log in with the course username (`labreti2019` or `maksim`). Password comes from course material — never from this repo.

## CLI import (`VBoxManage`)

From PowerShell (adjust paths):

```powershell
cd path\to\unimi-network-lab-vms
.\scripts\windows\Import-VirtualBox.ps1 -OvaPath 'D:\course\labreti2019.ova' -VmId labreti2019
```

Or manually:

```powershell
VBoxManage import 'D:\course\labreti2019.ova' --vsys 0 --vmname labreti2019
VBoxManage modifyvm labreti2019 --cpus 2 --memory 4096
VBoxManage startvm labreti2019 --type gui
```

Dry-run:

```powershell
.\scripts\windows\Import-VirtualBox.ps1 -OvaPath 'D:\course\file.ova' -VmId reti-e-cloud -DryRun
```

## Hyper-V conflict

On many Windows installs, **Hyper-V**, **Windows Hypervisor Platform**, or **Core Isolation → Memory Integrity** can block VirtualBox from using VT-x. Symptoms: “VT-x is not available”, immediate abort, or very slow/failed starts.

Options (choose based on what you need):

- Prefer the [Hyper-V guide](windows-hyperv.md) if you want to keep Hyper-V enabled
- Or temporarily disable conflicting Windows hypervisor features and reboot (see [troubleshooting](troubleshooting.md))

## Next steps

- [Post-install](post-install.md) — Guest Additions, networking modes, snapshots
- [Password reset](password-reset.md) — if you forgot the guest password
- [Troubleshooting](troubleshooting.md)
