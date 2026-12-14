# Troubleshooting

[English](troubleshooting.md) | [Italiano](../it/troubleshooting.md)

## Virtualization disabled in firmware

**Symptoms:** VirtualBox/Hyper-V/KVM refuse to start; messages about VT-x / AMD-V / SVM unavailable.

**Fix:** Enter firmware setup (UEFI/BIOS) on the **host**, enable Intel VT-x / AMD-V / SVM / “Virtualization Technology”, save, reboot. On corporate laptops this may be locked by policy.

## Hyper-V conflicting with VirtualBox (Windows)

**Symptoms:** `VERR_NEM_NOT_AVAILABLE`, VT-x unavailable while Hyper-V features are on.

**Fix options:**

- Use Hyper-V for these VMs ([guide](windows-hyperv.md)), or
- Disable Hyper-V / “Windows Hypervisor Platform” / turn off Memory Integrity, reboot, then use VirtualBox

Exact Windows feature names vary by version. Microsoft documents Hyper-V requirements and VirtualBox documents hypervisor conflicts — follow current vendor docs for your build.

## Kernel panic / no boot when UEFI is selected

These images are verified with **legacy BIOS**.

- libvirt: use `--boot hd` (BIOS), not `--boot uefi`
- Hyper-V: **Generation 1**, not Gen 2
- UTM/QEMU: SeaBIOS / non-UEFI

If you already created a UEFI VM, recreate with BIOS rather than fighting Secure Boot/NVRAM mismatches.

## Black screen / wrong graphics controller (VirtualBox)

Try switching **Display → Graphics Controller**:

- `VMSVGA` (common for modern Linux guests)
- `VBoxSVGA` / `VBoxVGA` on older guests

Also try increasing video RAM slightly and disabling 3D acceleration if the display stays black. Exact best controller can vary by VirtualBox and guest version.

## Filenames with spaces

The `reti-e-cloud` disk is named `RETI E CLOUD-disk002.vmdk`. **Always quote paths:**

```bash
qemu-img convert -p -f vmdk -O qcow2 \
  "/path/extract/RETI E CLOUD-disk002.vmdk" \
  /path/reti-e-cloud.qcow2
```

PowerShell: use `-LiteralPath` / quoted strings. The provided scripts already quote paths.

## Disk space — measure, don’t guess

After extracting the OVA:

```bash
qemu-img info "/path/to/disk.vmdk"
```

Use the reported **virtual size** (and allocated size) to plan free space for qcow2/VHDX plus headroom. Do not rely on the `.ova` file size alone.

## Checksums

```bash
# Linux / macOS
sha256sum course-image.ova

# Windows PowerShell
Get-FileHash -Algorithm SHA256 .\course-image.ova
```

Compare only with hashes published by your teacher/course page. This project does not distribute images or official digests.

## Apple Silicon slowness or failed VirtualBox import

Expected: VirtualBox does not run amd64 guests on Arm hosts. Use UTM Emulate / `run-qemu-apple-silicon.sh`. Slow performance under TCG is normal — see [Apple Silicon guide](macos-apple-silicon.md).

## Permission denied talking to libvirt

Add your user to the `libvirt` (and sometimes `kvm`) group, then log out/in. Or use `sudo virsh` only when appropriate.

## Script prerequisite errors

Scripts exit with a clear `ERROR: Required command not found: …`. Install the missing tool (`qemu-img`, `VBoxManage`, `virt-install`, `tar`) and re-run. Use `--dry-run` / `-DryRun` to print the plan without changes.
