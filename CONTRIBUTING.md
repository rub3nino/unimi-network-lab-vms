# Contributing

Thanks for helping UniMi students run the networking lab VMs more easily.

## Rules of the road

1. **No course images or credentials** — never add `.ova`/disk files, download URLs that point at private UniMi storage, FTP hosts/users/passwords, or guest passwords.
2. **No private infrastructure** — no personal IPs, hostnames, Tailscale/tailnet names, or lab hardware keys.
3. **Keep EN and IT in sync** — if you change a guide under `docs/en/`, update `docs/it/` (and the READMEs) with equivalent meaning and natural Italian.
4. **Be honest** — mark steps you could not verify as *untested by the author*; do not invent versions, benchmarks, or official endorsements.
5. **Scripts stay safe** — accept local `.ova` paths as arguments; stay idempotent where practical; use `--dry-run` / `-DryRun`; fail with clear errors.

## Development tips

```bash
# ShellCheck (bash)
shellcheck -x scripts/lib/common.sh scripts/linux/*.sh scripts/macos/*.sh tests/*.sh

# PowerShell (where available)
pwsh -File scripts/windows/Invoke-ScriptAnalysis.ps1

# Help / dry-run smoke tests
./scripts/linux/import-kvm.sh --help
./scripts/linux/import-kvm.sh --ova /tmp/x.ova --vm-id labreti2019 --dry-run

# Synthetic OVA tests (public CirrOS — not UniMi images)
./tests/run-extract-convert.sh
./tests/run-e2e-kvm.sh          # needs virt-install / virsh
./tests/run-e2e-virtualbox.sh   # needs VBoxManage
```

Update [`vms.json`](vms.json) when CPU/RAM/disk naming guidance changes, and keep scripts reading from it. For CI-only profiles see `tests/fixtures/vms-ci.json` and `UNIMI_VMS_JSON`.

## Pull requests

- One logical change per PR when possible
- Link any related issue
- Describe what you tested and what remains untested

## Code of conduct (short)

Be respectful. This project exists to reduce friction for students — prefer clarity over cleverness.
