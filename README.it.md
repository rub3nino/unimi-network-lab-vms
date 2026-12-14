# VM di laboratorio reti UniMi

[English](README.md) | [Italiano](README.it.md)

[![CI](https://github.com/rub3nino/unimi-network-lab-vms/actions/workflows/ci.yml/badge.svg)](https://github.com/rub3nino/unimi-network-lab-vms/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Guide e script **non ufficiali** per eseguire le due macchine virtuali ufficiali dei corsi di reti dell’**Università degli Studi di Milano (UniMi)** su Windows, macOS e Linux.

> **Disclaimer:** Questo è un **progetto della community**. **Non è affiliato, patrocinato né mantenuto** dall’Università degli Studi di Milano. Immagini e credenziali del corso arrivano solo dai canali ufficiali UniMi.

## Le due VM

Ottieni i file VirtualBox `.ova` dai **canali ufficiali del corso** (pagina Ariel / indicazioni del docente). Questo repository **non** ospita, mirrorizza né collega direttamente le immagini, e non include mai host FTP, account o password.

| Id profilo | Ruolo | Guest (come distribuito) | Utente | Disco nell’`.ova` |
| --- | --- | --- | --- | --- |
| `labreti2019` | Storica *Laboratorio di Reti* | Ubuntu 18.04.6 LTS (amd64); Open vSwitch, Docker CE, Wireshark, tcpdump | `labreti2019` | `LabReti2019-disk001.vmdk` |
| `reti-e-cloud` | *Reti e Cloud* | Ubuntu 24.04.5 LTS (amd64); IMUNES, docker.io, Wireshark, nftables, bpfcc tools | `maksim` | `RETI E CLOUD-disk002.vmdk` (spazi nel nome — metti sempre i percorsi tra virgolette) |

Le password sono solo nel materiale del corso. Se le dimentichi: [reset password](docs/it/password-reset.md).

Risorse consigliate (anche in [`vms.json`](vms.json)): `labreti2019` → 2 vCPU / 4 GiB RAM; `reti-e-cloud` → 4 vCPU / 4 GiB RAM. Impostazioni KVM verificate: BIOS legacy, disco SATA, NIC e1000, VNC/SPICE.

## Matrice di avvio rapido

| Host | Percorso consigliato | Guida | Script |
| --- | --- | --- | --- |
| Windows | Import VirtualBox | [docs/it/windows-virtualbox.md](docs/it/windows-virtualbox.md) | `scripts/windows/Import-VirtualBox.ps1` |
| Windows | Hyper-V Gen 1 (VMDK→VHDX) | [docs/it/windows-hyperv.md](docs/it/windows-hyperv.md) | `scripts/windows/Import-HyperV.ps1` |
| macOS Intel | VirtualBox | [docs/it/macos-intel.md](docs/it/macos-intel.md) | `scripts/macos/import-virtualbox.sh` |
| macOS Apple Silicon | UTM **Emulate** / QEMU TCG (lento) | [docs/it/macos-apple-silicon.md](docs/it/macos-apple-silicon.md) | `scripts/macos/run-qemu-apple-silicon.sh` |
| Linux | KVM/libvirt (preferito) o VirtualBox | [docs/it/linux-kvm.md](docs/it/linux-kvm.md), [docs/it/linux-virtualbox.md](docs/it/linux-virtualbox.md) | `scripts/linux/import-kvm.sh`, `import-virtualbox.sh` |

**Nota Apple Silicon:** queste immagini sono amd64. VirtualBox su host Arm supporta solo guest Arm64 (documentazione Oracle VirtualBox 7.1) — usa emulazione x86_64 completa, oppure un PC x86 / macchina di laboratorio.

**WSL non sostituisce** queste appliance — dettagli nella guida Hyper-V.

## Prerequisiti (in sintesi)

- Copia locale del `.ova` del corso
- Hypervisor adatto al tuo OS (VirtualBox, Hyper-V, KVM oppure UTM/QEMU)
- Spazio disco calibrato con `qemu-img info` sul VMDK (non indovinare dalla sola size dell’`.ova`)
- Virtualizzazione hardware abilitata sugli host x86

## Esempio

```bash
# Linux KVM — prima dry-run
./scripts/linux/import-kvm.sh --ova ~/Downloads/labreti2019.ova --vm-id labreti2019 --dry-run
./scripts/linux/import-kvm.sh --ova ~/Downloads/labreti2019.ova --vm-id labreti2019
```

```powershell
# Windows VirtualBox
.\scripts\windows\Import-VirtualBox.ps1 -OvaPath 'D:\corso\reti.ova' -VmId reti-e-cloud -DryRun
```

## Indice della documentazione

- [Post-installazione](docs/it/post-install.md) — tool guest, modalità di rete, snapshot, cautela EOL Ubuntu 18.04
- [Risoluzione problemi](docs/it/troubleshooting.md)
- [Reset password](docs/it/password-reset.md)
- [Stato dei test](docs/it/testing.md)
- Documentazione inglese: [`docs/en/`](docs/en/)

## Cosa è stato testato

| Area | Stato |
| --- | --- |
| OVA sintetica (CirrOS pubblico) → estrazione → conversione `qemu-img` (nome disco con spazi) | Esercitata in CI e in locale |
| `scripts/linux/import-kvm.sh` su OVA sintetica (`qemu:///session`, TCG, `--network none`) + breve boot | Esercitata in locale (senza `/dev/kvm` nell’ambiente dell’autore) |
| `scripts/linux/import-virtualbox.sh` su OVA sintetica (`VBoxManage import`) | Esercitata in locale; **avvio guest saltato** senza `/dev/vboxdrv` |
| Import delle `.ova` ufficiali UniMi / carico da laboratorio | **Non** eseguito qui (le immagini non sono redistribuite) |
| Hyper-V / UTM GUI / Apple Silicon GUI | Documentato; **non testato dall’autore** end-to-end |
| Script PowerShell su host Windows | Solo analisi/sintassi in CI |

Vedi [docs/it/testing.md](docs/it/testing.md) e [CHANGELOG.md](CHANGELOG.md).

## Contribuire / licenza

Vedi [CONTRIBUTING.md](CONTRIBUTING.md). Codice e documentazione sotto [licenza MIT](LICENSE).

## Sicurezza / privacy

- Non committare mai `.ova` / immagini disco (vedi `.gitignore`)
- Non aggiungere password, dettagli FTP, IP personali o infrastruttura privata a questo repository
