# Linux — KVM / libvirt

[English](linux-kvm.md) | [Italiano](../it/linux-kvm.md)

Convert the VirtualBox `.ova` and define a libvirt domain. Verified working settings for these images:

| Setting | Value |
| --- | --- |
| Firmware | Legacy BIOS (not UEFI) |
| Disk bus | SATA |
| NIC | e1000 |
| Graphics | VNC or SPICE |
| Resources | See `vms.json` |

Conversion path that worked: `tar -xf X.ova` then `qemu-img convert -p -f vmdk -O qcow2 '<disk>.vmdk' name.qcow2`.

## Prerequisites

```bash
# Debian/Ubuntu example — package names vary by distro
sudo apt install qemu-kvm libvirt-daemon-system virtinst virt-manager qemu-utils
# Ensure your user can talk to libvirt (often the libvirt group), then re-login
```

Confirm KVM is available: `kvm-ok` or check `/dev/kvm`. Without `/dev/kvm`, `import-kvm.sh` falls back to `--virt-type qemu` (TCG). It also auto-selects `qemu:///system` or `qemu:///session`, and falls back to `--network none` if the named network is missing.

## Scripted import

```bash
./scripts/linux/import-kvm.sh \
  --ova ~/Downloads/labreti2019.ova \
  --vm-id labreti2019

./scripts/linux/import-kvm.sh \
  --ova ~/Downloads/"RETI E CLOUD.ova" \
  --vm-id reti-e-cloud \
  --graphics spice \
  --keymap it \
  --start
```

Dry-run:

```bash
./scripts/linux/import-kvm.sh --ova ~/Downloads/x.ova --vm-id labreti2019 --dry-run
```

Useful extras: `--connect qemu:///session`, `--virt-type qemu`, `--network none`, `--graphics none`.

The script:

1. Extracts the OVA
2. Locates the profile disk name (quotes paths; handles spaces in `RETI E CLOUD-disk002.vmdk`)
3. Converts to qcow2
4. Runs `virt-install --import` with `--boot hd` (BIOS), `bus=sata`, `model=e1000`, and `--osinfo` from `vms.json` with a fallback

## Manual commands

```bash
WORKDIR=~/vms/labreti2019
mkdir -p "$WORKDIR/extract"
tar -xf ~/Downloads/labreti2019.ova -C "$WORKDIR/extract"
qemu-img info "$WORKDIR/extract/LabReti2019-disk001.vmdk"
qemu-img convert -p -f vmdk -O qcow2 \
  "$WORKDIR/extract/LabReti2019-disk001.vmdk" \
  "$WORKDIR/labreti2019.qcow2"

virt-install \
  --name labreti2019 \
  --vcpus 2 --memory 4096 \
  --import \
  --boot hd \
  --disk "path=$WORKDIR/labreti2019.qcow2,format=qcow2,bus=sata" \
  --network network=default,model=e1000 \
  --graphics vnc \
  --osinfo ubuntu18.04 \
  --noautoconsole
```

If `--osinfo ubuntu18.04` / `ubuntu24.04` is unknown on older `osinfo-db`, try `--osinfo linux2022` or `--osinfo detect=on,require=off`.

## virt-manager / GNOME Boxes

- **virt-manager**: after the script defines the domain, open it in virt-manager for console, NICs, and snapshots. Prefer editing hardware to match SATA + e1000 + BIOS if you create the VM by hand.
- **GNOME Boxes**: convenient for simple VMs; importing raw OVAs / tuning BIOS vs UEFI and NIC models is more limited. Prefer virt-manager or `virt-install` for these course images. (**Untested by the author** as a full Boxes-only path.)

## Italian keyboard (optional)

```bash
./scripts/linux/import-kvm.sh ... --keymap it
# or in an existing guest session: setxkbmap it   /   localectl set-keymap it
```

## Next steps

- [Post-install](post-install.md) — spice-vdagent, networking, snapshots
- [Troubleshooting](troubleshooting.md)
