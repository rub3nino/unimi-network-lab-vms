# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-14

### Added

- Bilingual (English / Italian) guides for importing the UniMi networking-course OVAs on Windows, macOS, and Linux.
- Shared VM profiles in `vms.json` (`labreti2019`, `reti-e-cloud`).
- Import scripts:
  - Linux: `import-kvm.sh` (libvirt; auto `qemu:///system|session`, KVM or TCG), `import-virtualbox.sh`
  - macOS: Intel VirtualBox import; Apple Silicon QEMU TCG launcher
  - Windows: `Import-VirtualBox.ps1`, `Import-HyperV.ps1`
- Post-install, troubleshooting, and guest password-reset docs (no passwords in-repo).
- CI: ShellCheck, PSScriptAnalyzer, offline markdown link check, synthetic OVA extract→qcow2 job.
- Synthetic test appliance builder (`tests/make-test-ova.sh`) based on public CirrOS; local e2e helpers for libvirt and VirtualBox import.
- MIT license, contributing guide, bug-report issue template.

### Security

- Repository never ships course `.ova` files, FTP details, or guest passwords.
- `.gitignore` excludes common disk image extensions.

[1.0.0]: https://github.com/rub3nino/unimi-network-lab-vms/releases/tag/v1.0.0
