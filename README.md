# UniMi network lab VMs

[English](README.md) | [Italiano](README.it.md)

[![CI](https://github.com/rub3nino/unimi-network-lab-vms/actions/workflows/ci.yml/badge.svg)](https://github.com/rub3nino/unimi-network-lab-vms/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Unofficial guides and scripts to run the two official **Università degli Studi di Milano (UniMi)** networking-course virtual machines on Windows, macOS, and Linux.

> **Disclaimer:** This is a **community project**. It is **not affiliated with, endorsed by, or maintained by** Università degli Studi di Milano. Course images and credentials come only from official UniMi channels.

## The two VMs

Obtain the VirtualBox `.ova` files from **official course channels** (the course page on Ariel / instructions from your teacher). This repository does **not** host, mirror, or deep-link the images, and never includes FTP hosts, accounts, or passwords.

| Profile id | Role | Guest (as distributed) | Login user | Disk inside `.ova` |
| --- | --- | --- | --- | --- |
| `labreti2019` | Historical *Laboratorio di Reti* | Ubuntu 18.04.6 LTS (amd64); Open vSwitch, Docker CE, Wireshark, tcpdump | `labreti2019` | `LabReti2019-disk001.vmdk` |
| `reti-e-cloud` | *Reti e Cloud* | Ubuntu 24.04.5 LTS (amd64); IMUNES, docker.io, Wireshark, nftables, bpfcc tools | `maksim` | `RETI E CLOUD-disk002.vmdk` (spaces in the name — always quote paths) |

Passwords are in course material only. If forgotten, see [password reset](docs/en/password-reset.md).

Suggested resources (also in [`vms.json`](vms.json)): `labreti2019` → 2 vCPU / 4 GiB RAM; `reti-e-cloud` → 4 vCPU / 4 GiB RAM. Verified KVM import settings: legacy BIOS, SATA disk, e1000 NIC, VNC/SPICE.

## Quick-start matrix

| Host | Recommended path | Guide | Script |
| --- | --- | --- | --- |
| Windows | VirtualBox import | [docs/en/windows-virtualbox.md](docs/en/windows-virtualbox.md) | `scripts/windows/Import-VirtualBox.ps1` |
| Windows | Hyper-V Gen 1 (convert VMDK→VHDX) | [docs/en/windows-hyperv.md](docs/en/windows-hyperv.md) | `scripts/windows/Import-HyperV.ps1` |
| macOS Intel | VirtualBox | [docs/en/macos-intel.md](docs/en/macos-intel.md) | `scripts/macos/import-virtualbox.sh` |
| macOS Apple Silicon | UTM **Emulate** / QEMU TCG (slow) | [docs/en/macos-apple-silicon.md](docs/en/macos-apple-silicon.md) | `scripts/macos/run-qemu-apple-silicon.sh` |
| Linux | KVM/libvirt (preferred) or VirtualBox | [docs/en/linux-kvm.md](docs/en/linux-kvm.md), [docs/en/linux-virtualbox.md](docs/en/linux-virtualbox.md) | `scripts/linux/import-kvm.sh`, `import-virtualbox.sh` |

**Apple Silicon note:** these images are amd64. Oracle VirtualBox on Arm hosts supports Arm64 guests only (see Oracle VirtualBox 7.1 docs) — use full x86_64 emulation instead, or run on an x86 machine/lab PC.

**WSL is not a substitute** for these appliances — details in the Hyper-V guide.

## Prerequisites (high level)

- A local copy of the course `.ova`
- A hypervisor appropriate to your OS (VirtualBox, Hyper-V, KVM, or UTM/QEMU)
- Free disk space sized from `qemu-img info` on the VMDK (do not guess from the `.ova` size alone)
- Hardware virtualization enabled on x86 hosts

## Example

```bash
# Linux KVM — dry-run first
./scripts/linux/import-kvm.sh --ova ~/Downloads/labreti2019.ova --vm-id labreti2019 --dry-run
./scripts/linux/import-kvm.sh --ova ~/Downloads/labreti2019.ova --vm-id labreti2019
```

```powershell
# Windows VirtualBox
.\scripts\windows\Import-VirtualBox.ps1 -OvaPath 'D:\course\reti.ova' -VmId reti-e-cloud -DryRun
```

## Documentation index

- [Post-install](docs/en/post-install.md) — guest tools, networking modes, snapshots, EOL caution for Ubuntu 18.04
- [Troubleshooting](docs/en/troubleshooting.md)
- [Password reset](docs/en/password-reset.md)
- [Testing status](docs/en/testing.md)
- Italian docs: [`docs/it/`](docs/it/)

## What is tested

| Area | Status |
| --- | --- |
| Synthetic OVA build (public CirrOS) → extract → `qemu-img` convert (disk name with spaces) | Exercised in CI and locally |
| `scripts/linux/import-kvm.sh` on synthetic OVA (`qemu:///session`, TCG, `--network none`) + short boot | Exercised locally (no `/dev/kvm` in the author environment) |
| `scripts/linux/import-virtualbox.sh` on synthetic OVA (`VBoxManage import`) | Exercised locally; **guest start skipped** without `/dev/vboxdrv` |
| Real UniMi course `.ova` import / lab workload | **Not** run here (images are not redistributed) |
| Hyper-V / UTM GUI / Apple Silicon GUI | Documented; **untested by the author** end-to-end |
| Windows PowerShell scripts on Windows hosts | Syntax/analyzer only in CI |

See [docs/en/testing.md](docs/en/testing.md) and [CHANGELOG.md](CHANGELOG.md).

## Contributing / license

See [CONTRIBUTING.md](CONTRIBUTING.md). Code and documentation are under the [MIT License](LICENSE).

## Security / privacy

- Never commit `.ova` / disk images (see `.gitignore`)
- Never add passwords, FTP details, personal IPs, or private infrastructure to this repository
