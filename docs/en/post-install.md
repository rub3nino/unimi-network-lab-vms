# Post-install

[English](post-install.md) | [Italiano](../it/post-install.md)

After the guest boots, tune integration features carefully. Course labs may expect a mostly stock networking setup — change modes only when you understand the exercise.

## Login

| VM | Username | Password |
| --- | --- | --- |
| labreti2019 | `labreti2019` | From official course material only |
| reti-e-cloud | `maksim` | From official course material only |

This repository never stores guest passwords. If you forgot yours, see [password reset](password-reset.md).

## Guest tools

### VirtualBox Guest Additions

Improves shared clipboard, seamless mouse, and shared folders.

1. In the running VM: **Devices → Insert Guest Additions CD image**
2. Inside the guest, mount the CD and run the installer (requires build tools / kernel headers matching the guest kernel)
3. Reboot the guest

On Ubuntu 18.04 (`labreti2019`), matching headers can be awkward because the release is past standard support — prefer ISO Guest Additions that match your VirtualBox host version, and keep the guest offline when possible.

### SPICE vdagent (KVM / virt-manager)

On SPICE graphics, install in the guest for clipboard and resolution:

```bash
sudo apt update
sudo apt install spice-vdagent
sudo systemctl enable --now spice-vdagent 2>/dev/null || true
```

(`apt update` on Ubuntu 18.04 without ESM may fail or warn — see EOL note below.)

## Shared folders

- **VirtualBox**: Settings → Shared Folders; mount with Guest Additions (`vboxsf` group).
- **libvirt/virtio-fs or 9p**: advanced; not required for most UniMi networking labs. Prefer SCP/`virtio` only if you already use them.

## Networking modes

| Mode | Typical use |
| --- | --- |
| **NAT** | Default outbound Internet for apt; host reaches guest via port forwards |
| **Bridged** | Guest appears on the LAN (useful for some multi-machine labs; needs permission on shared networks) |
| **Host-only / isolated** | Host↔guest without LAN exposure; good for risky experiments |

Many VirtualBox OVAs ship with NAT. Bridged mode can break on Wi‑Fi or locked-down campus networks. Prefer snapshots before changing NIC modes. Lab exercises that build overlays inside the guest (OVS, IMUNES, Docker networks) often work fine behind NAT.

## Snapshots

Take a snapshot **before** destructive experiments:

```bash
# VirtualBox
VBoxManage snapshot labreti2019 take 'clean-before-lab'

# libvirt
virsh snapshot-create-as labreti2019 clean-before-lab
```

## Resize disk

1. Shut down the guest.
2. Grow the image (`VBoxManage modifymedium`, or `qemu-img resize file.qcow2 +20G`).
3. Boot and grow the partition/filesystem inside the guest (`growpart`/`resize2fs` or `lvextend` as applicable).

Always snapshot first. Exact partition layout differs per image — inspect with `lsblk` before resizing.

## Italian keyboard

```bash
# Console / X11 examples
sudo localectl set-keymap it
setxkbmap it
```

Hypervisor-side keymap (libvirt `--keymap it`, VirtualBox keyboard settings) can also help before login.

## Updates and Ubuntu 18.04 EOL

**Ubuntu 18.04 LTS** reached [end of standard support on 31 May 2023](https://ubuntu.com/18-04). The `labreti2019` guest should be treated as an **isolated lab appliance**:

- Do not use it as a daily driver or expose it to untrusted networks.
- Avoid blind `apt full-upgrade` that may break course tools.
- Prefer course-provided instructions for packages.

**Ubuntu 24.04** (`reti-e-cloud`) is within standard support at the time of writing, but still snapshot before large upgrades so IMUNES/Docker lab setups remain reproducible.
