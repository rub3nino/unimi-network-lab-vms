# Linux — VirtualBox

[English](linux-virtualbox.md) | [Italiano](../it/linux-virtualbox.md)

Import the UniMi `.ova` with VirtualBox on a Linux host (x86_64).

## Prerequisites

- VirtualBox installed from your distribution or Oracle’s packages
- Kernel modules loaded (`vboxdrv`); secure boot may require enrolling MOK keys — follow your distro’s VirtualBox docs
- Local `.ova` from official course channels

## GUI

**File → Import Appliance…** → select `.ova` → import → adjust CPU/RAM per `vms.json` → start.

## Script / CLI

```bash
./scripts/linux/import-virtualbox.sh --ova ~/Downloads/labreti2019.ova --vm-id labreti2019
```

```bash
./scripts/linux/import-virtualbox.sh --ova ~/Downloads/reti.ova --vm-id reti-e-cloud --dry-run
```

Manual:

```bash
VBoxManage import ~/Downloads/labreti2019.ova --vsys 0 --vmname labreti2019
VBoxManage modifyvm labreti2019 --cpus 2 --memory 4096
```

## KVM conflict

Running VirtualBox and KVM simultaneously can contend for the hardware virtualization interface. If VirtualBox fails to start VMs while `kvm` modules are loaded, unload KVM modules or prefer the [KVM/libvirt guide](linux-kvm.md) for these appliances.

## Next steps

- [KVM/libvirt](linux-kvm.md) (often smoother on Linux)
- [Post-install](post-install.md)
- [Troubleshooting](troubleshooting.md)
