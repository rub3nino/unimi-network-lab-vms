# Linux — VirtualBox

[English](../en/linux-virtualbox.md) | [Italiano](linux-virtualbox.md)

Importare il `.ova` UniMi con VirtualBox su host Linux (x86_64).

## Prerequisiti

- VirtualBox installato dai pacchetti della distribuzione o da Oracle
- Moduli kernel caricati (`vboxdrv`); con Secure Boot può servire registrare chiavi MOK — segui la documentazione VirtualBox della tua distro
- File `.ova` locale dai canali ufficiali del corso

## Interfaccia grafica

**File → Importa appliance…** → seleziona `.ova` → importa → regola CPU/RAM secondo `vms.json` → avvia.

## Script / CLI

```bash
./scripts/linux/import-virtualbox.sh --ova ~/Downloads/labreti2019.ova --vm-id labreti2019
```

```bash
./scripts/linux/import-virtualbox.sh --ova ~/Downloads/reti.ova --vm-id reti-e-cloud --dry-run
```

A mano:

```bash
VBoxManage import ~/Downloads/labreti2019.ova --vsys 0 --vmname labreti2019
VBoxManage modifyvm labreti2019 --cpus 2 --memory 4096
```

## Conflitto con KVM

VirtualBox e KVM possono contendere l’interfaccia di virtualizzazione hardware. Se VirtualBox non avvia le VM mentre i moduli `kvm` sono caricati, scarica i moduli KVM oppure preferisci la [guida KVM/libvirt](linux-kvm.md).

## Passi successivi

- [KVM/libvirt](linux-kvm.md) (spesso più comodo su Linux)
- [Post-installazione](post-install.md)
- [Risoluzione problemi](troubleshooting.md)
