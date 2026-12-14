# macOS (Intel) — VirtualBox

[English](macos-intel.md) | [Italiano](../it/macos-intel.md)

On **Intel** Macs, the UniMi `.ova` appliances import directly into VirtualBox.

If you have **Apple Silicon**, see [macOS Apple Silicon](macos-apple-silicon.md) instead — VirtualBox cannot run these amd64 guests there.

## Prerequisites

- Intel-based Mac
- [Oracle VirtualBox](https://www.virtualbox.org/) for macOS hosts
- Local `.ova` from official UniMi course channels (Ariel / teacher instructions)
- Free disk space sized from the disk’s virtual size (`qemu-img info` after extract)

## GUI import

1. VirtualBox → **File** → **Import Appliance…**
2. Choose the `.ova` → **Continue** → **Import**
3. Adjust CPU/RAM per `vms.json` if needed (2/4096 or 4/4096)
4. Start and log in with the course username; password from course material only

## CLI / script

```bash
./scripts/macos/import-virtualbox.sh --ova ~/Downloads/labreti2019.ova --vm-id labreti2019
```

Dry-run:

```bash
./scripts/macos/import-virtualbox.sh --ova ~/Downloads/labreti2019.ova --vm-id labreti2019 --dry-run
```

Manual:

```bash
VBoxManage import ~/Downloads/labreti2019.ova --vsys 0 --vmname labreti2019
VBoxManage modifyvm labreti2019 --cpus 2 --memory 4096
VBoxManage startvm labreti2019 --type gui
```

## Permissions

macOS may require granting VirtualBox permissions under **System Settings → Privacy & Security** (Accessibility, Input Monitoring, Full Disk Access depending on version). Exact prompts vary by macOS release — follow on-screen guidance.

## Next steps

- [Post-install](post-install.md)
- [Troubleshooting](troubleshooting.md)
