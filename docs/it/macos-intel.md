# macOS (Intel) — VirtualBox

[English](../en/macos-intel.md) | [Italiano](macos-intel.md)

Sui Mac **Intel**, le appliance `.ova` UniMi si importano direttamente in VirtualBox.

Se hai un Mac **Apple Silicon**, vedi [macOS Apple Silicon](macos-apple-silicon.md): VirtualBox non può eseguire questi guest amd64 su quella piattaforma.

## Prerequisiti

- Mac con processore Intel
- [Oracle VirtualBox](https://www.virtualbox.org/) per host macOS
- File `.ova` locale dai canali ufficiali UniMi (Ariel / indicazioni del docente)
- Spazio libero basato sulla dimensione virtuale del disco (`qemu-img info` dopo l’estrazione)

## Importazione da interfaccia grafica

1. VirtualBox → **File** → **Importa appliance…**
2. Scegli il `.ova` → **Continua** → **Importa**
3. Se serve, regola CPU/RAM secondo `vms.json` (2/4096 o 4/4096)
4. Avvia e accedi con l’utente del corso; password solo dal materiale didattico

## CLI / script

```bash
./scripts/macos/import-virtualbox.sh --ova ~/Downloads/labreti2019.ova --vm-id labreti2019
```

Dry-run:

```bash
./scripts/macos/import-virtualbox.sh --ova ~/Downloads/labreti2019.ova --vm-id labreti2019 --dry-run
```

A mano:

```bash
VBoxManage import ~/Downloads/labreti2019.ova --vsys 0 --vmname labreti2019
VBoxManage modifyvm labreti2019 --cpus 2 --memory 4096
VBoxManage startvm labreti2019 --type gui
```

## Permessi

macOS può chiedere di concedere permessi a VirtualBox in **Impostazioni di Sistema → Privacy e sicurezza**. I prompt esatti dipendono dalla versione di macOS: segui le indicazioni a schermo.

## Passi successivi

- [Post-installazione](post-install.md)
- [Risoluzione problemi](troubleshooting.md)
