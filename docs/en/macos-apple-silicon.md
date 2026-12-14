# macOS (Apple Silicon) — UTM / QEMU emulation

[English](macos-apple-silicon.md) | [Italiano](../it/macos-apple-silicon.md)

These UniMi images are **amd64 (x86_64)**. Apple Silicon (M1/M2/M3/…) is **arm64**. You must use **full CPU emulation** (QEMU TCG), not hardware virtualization of an Arm guest.

## Realistic expectations

- Emulation works but is **noticeably slow** (boot, apt, Docker, IMUNES).
- Prefer an **Intel/AMD PC**, a university lab machine, or a cloud x86 instance when you need decent performance.
- Nested labs (many containers/bridges) will feel heavier under TCG.

## VirtualBox on Apple Silicon

Per [Oracle VirtualBox 7.1 documentation](https://docs.oracle.com/en/virtualization/virtualbox/7.1/user/Introduction.html):

- VirtualBox on Arm hosts supports **Arm64 guests only**.
- **x86 / x86_64 guests are not supported** on Arm hosts.

Do **not** expect these course OVAs to run under VirtualBox on M-series Macs. Use UTM (Emulate) or Homebrew QEMU instead.

## Option A — UTM (GUI)

> **Untested by the author** as a full GUI walkthrough in this build environment. Steps follow UTM’s documented “Emulate” workflow and QEMU conversion practice.

1. Install [UTM](https://mac.getutm.app/) from the project site or Mac App Store.
2. Convert the disk locally (Terminal):

   ```bash
   mkdir -p ~/vms/reti/extract
   tar -xf ~/Downloads/reti.ova -C ~/vms/reti/extract
   # Quote paths — the reti-e-cloud disk name contains spaces:
   qemu-img convert -p -f vmdk -O qcow2 \
     ~/vms/reti/extract/"RETI E CLOUD-disk002.vmdk" \
     ~/vms/reti/reti-e-cloud.qcow2
   ```

   Install `qemu-img` via Homebrew if needed: `brew install qemu`.

3. In UTM: **Create a New Virtual Machine** → **Emulate** (not Virtualize) → **Other**.
4. Architecture: **x86_64**. Memory/CPU per `vms.json`.
5. Import/use the existing **qcow2** as the drive; prefer IDE/SATA-style attachment if offered.
6. Boot with **legacy BIOS** / SeaBIOS if the UI offers a firmware choice — **not UEFI**.
7. NIC: emulated **e1000** (or VirtIO if you already know the guest has drivers; e1000 matches verified KVM settings).
8. Start; log in with the course username (`maksim` / `labreti2019`). Password from course material only.

## Option B — Homebrew QEMU script

```bash
brew install qemu
./scripts/macos/run-qemu-apple-silicon.sh \
  --ova ~/Downloads/labreti2019.ova \
  --vm-id labreti2019
```

Useful flags:

```bash
# Plan only
./scripts/macos/run-qemu-apple-silicon.sh --ova ~/Downloads/x.ova --vm-id reti-e-cloud --dry-run

# Convert without launching
./scripts/macos/run-qemu-apple-silicon.sh --ova ~/Downloads/x.ova --vm-id reti-e-cloud --convert-only

# SSH port forward (user networking): host 2222 → guest 22
ssh -p 2222 maksim@127.0.0.1   # after guest sshd is up; user from profile
```

The script uses `accel=tcg`, `e1000`, AHCI disk, and SeaBIOS-style boot (no UEFI flash).

## Next steps

- [Post-install](post-install.md)
- [Troubleshooting](troubleshooting.md)
- Intel Macs: [macOS Intel / VirtualBox](macos-intel.md)
