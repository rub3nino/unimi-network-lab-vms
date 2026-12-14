# Windows — Hyper-V

[English](windows-hyperv.md) | [Italiano](../it/windows-hyperv.md)

Run the UniMi course images under Microsoft Hyper-V by converting the VirtualBox disk to VHDX.

> **Honesty note:** Full end-to-end GUI validation of every Windows SKU/build was **not** completed by the author in this environment. Commands below follow Microsoft Hyper-V documentation and `qemu-img` usage. Marked **untested by the author** where the step depends on a local Hyper-V host.

## Why not WSL?

**WSL / WSL2 is not a replacement** for these course VMs:

- The labs ship as full Ubuntu desktop/server appliances with a specific toolchain (Open vSwitch, IMUNES, Wireshark GUI, Docker, etc.).
- WSL is a lightweight Linux environment integrated with Windows; it does not import `.ova` appliances and does not reproduce the same virtual network stack the course expects.
- Use VirtualBox or Hyper-V (or another hypervisor) for the official images.

## Prerequisites

- Windows edition with Hyper-V (Pro/Education/Enterprise on client, or Server)
- Hyper-V role/feature enabled; elevated PowerShell
- [`qemu-img`](https://qemu.weilnetz.de/w64/) available on `PATH` (Windows builds from the QEMU project or MSYS2/Chocolatey packages — install from a source you trust)
- Local `.ova` from official course channels

## Recommended VM settings

| Setting | Value |
| --- | --- |
| Generation | **1** (legacy BIOS) |
| vCPU / RAM | See `vms.json` (`labreti2019`: 2/4096; `reti-e-cloud`: 4/4096) |
| Disk | VHDX from converted VMDK |
| Firmware | BIOS — **not** UEFI (Gen 2) |

Selecting Generation 2 (UEFI) commonly causes boot failures / kernel panic for these images.

## Scripted import

```powershell
# Run as Administrator
cd path\to\unimi-network-lab-vms
.\scripts\windows\Import-HyperV.ps1 -OvaPath 'D:\course\reti.ova' -VmId reti-e-cloud -SwitchName 'Default Switch'
```

Dry-run:

```powershell
.\scripts\windows\Import-HyperV.ps1 -OvaPath 'D:\course\reti.ova' -VmId reti-e-cloud -DryRun
```

## Manual conversion and create

```powershell
# 1) Extract OVA (tar archive)
mkdir C:\vm\reti\extract
tar -xf 'D:\course\reti.ova' -C C:\vm\reti\extract

# 2) Convert — quote paths (disk name may contain spaces)
qemu-img info 'C:\vm\reti\extract\RETI E CLOUD-disk002.vmdk'
qemu-img convert -p -f vmdk -O vhdx 'C:\vm\reti\extract\RETI E CLOUD-disk002.vmdk' C:\vm\reti\reti-e-cloud.vhdx

# 3) Create Gen 1 VM
New-VM -Name 'reti-e-cloud' -Generation 1 -MemoryStartupBytes 4GB -VHDPath C:\vm\reti\reti-e-cloud.vhdx
Set-VMProcessor -VMName 'reti-e-cloud' -Count 4
Connect-VMNetworkAdapter -VMName 'reti-e-cloud' -SwitchName 'Default Switch'
Start-VM -Name 'reti-e-cloud'
```

## Network adapters: synthetic vs legacy

- **Synthetic** (default): better performance; modern Ubuntu kernels include Hyper-V (`hv_`) drivers. Prefer this first on Ubuntu 24.04 (`reti-e-cloud`).
- **Legacy**: emulated NIC; use if the guest has no network with a synthetic adapter (more likely on older guests). Pass `-UseLegacyNetworkAdapter` to the script.

## Checksums (optional)

```powershell
Get-FileHash -Algorithm SHA256 'D:\course\image.ova'
```

Compare with any hash your teacher published. This repo does not publish image hashes (images are not distributed here).

## Next steps

- [Post-install](post-install.md)
- [Troubleshooting](troubleshooting.md)
- Alternative: [VirtualBox on Windows](windows-virtualbox.md)
