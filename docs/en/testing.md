# Testing status

[English](testing.md) | [Italiano](../it/testing.md)

This page records what maintainers actually ran. Course `.ova` files are never stored in the repository.

## Synthetic appliance

`tests/make-test-ova.sh` downloads the public [CirrOS](https://download.cirros-cloud.net/) amd64 cloud image (cached under `tests/cache/`), converts it to a **streamOptimized** VMDK named `RETI E CLOUD-disk002.vmdk` (spaces on purpose), writes a minimal OVF, and packs `tests/out/ci-synthetic.ova`.

Profiles for that appliance live in `tests/fixtures/vms-ci.json`. Point scripts at it with:

```bash
export UNIMI_VMS_JSON="$PWD/tests/fixtures/vms-ci.json"
```

## Automated / local commands

```bash
# CI job: extract + qemu-img convert (no libvirt required)
./tests/run-extract-convert.sh

# Full libvirt import (uses qemu:///session and TCG when /dev/kvm is missing)
./tests/run-e2e-kvm.sh

# VirtualBox import via VBoxManage (start skipped without /dev/vboxdrv)
./tests/run-e2e-virtualbox.sh
```

## Results (author environment, 2026-12-14)

| Test | Result |
| --- | --- |
| `run-extract-convert.sh` | Pass |
| `run-e2e-kvm.sh` (import + domain running after `virsh start`) | Pass (TCG, `qemu:///session`, `--network none`) |
| `run-e2e-virtualbox.sh` (`VBoxManage import`) | Pass; start skipped (no `vboxdrv` / matching kernel headers) |
| Real UniMi `labreti2019` / `reti-e-cloud` OVA | Not available in CI — **untested here** |
| Hyper-V Gen 1 / UTM Emulate GUI | **Untested by the author** |
| macOS Intel / Apple Silicon hosts | Scripts and docs only — **untested by the author** on Mac hardware |

## Import script improvements covered by these tests

- Quoting disk paths that contain spaces
- `UNIMI_VMS_JSON` override for alternate profiles
- `import-kvm.sh` auto-detect of `qemu:///system` vs `qemu:///session`, `--virt-type qemu` without KVM, and fallback to `--network none` when the named network is missing
