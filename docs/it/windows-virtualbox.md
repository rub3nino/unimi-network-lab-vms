# Windows — VirtualBox

[English](../en/windows-virtualbox.md) | [Italiano](windows-virtualbox.md)

Importare il file `.ova` del corso UniMi in Oracle VirtualBox su Windows (x86_64).

## Prerequisiti

- Windows 10 o 11 (64 bit)
- [Oracle VirtualBox](https://www.virtualbox.org/) (consigliata la serie 7.x aggiornata)
- Spazio disco sufficiente (misurare con `qemu-img info` dopo l’estrazione — vedi [risoluzione problemi](troubleshooting.md))
- Virtualizzazione hardware abilitata (Intel VT-x / AMD-V) nel firmware

Scarica il `.ova` **solo dai canali ufficiali del corso** (pagina Ariel / indicazioni del docente). Questo repository non ospita né collega le immagini.

## Importazione da interfaccia grafica

1. Apri VirtualBox → **File** → **Importa appliance…**
2. Seleziona il `.ova` locale
3. Controlla le impostazioni → **Fine**
4. Dopo l’importazione, in **Impostazioni** della VM:
   - **Sistema → Processore**: `2` CPU per `labreti2019`, `4` per `reti-e-cloud` (vedi `vms.json`)
   - **Sistema → Scheda madre → Memoria di base**: `4096` MB per entrambi i profili
   - Preferisci **BIOS legacy** / non forzare EFI se l’appliance usa BIOS
5. Avvia la VM e accedi con l’utente del corso (`labreti2019` o `maksim`). La password è solo nel materiale didattico — mai in questo repo.

## Importazione da riga di comando (`VBoxManage`)

Da PowerShell (adatta i percorsi):

```powershell
cd percorso\unimi-network-lab-vms
.\scripts\windows\Import-VirtualBox.ps1 -OvaPath 'D:\corso\labreti2019.ova' -VmId labreti2019
```

Oppure a mano:

```powershell
VBoxManage import 'D:\corso\labreti2019.ova' --vsys 0 --vmname labreti2019
VBoxManage modifyvm labreti2019 --cpus 2 --memory 4096
VBoxManage startvm labreti2019 --type gui
```

Dry-run:

```powershell
.\scripts\windows\Import-VirtualBox.ps1 -OvaPath 'D:\corso\file.ova' -VmId reti-e-cloud -DryRun
```

## Conflitto con Hyper-V

Su molte installazioni Windows, **Hyper-V**, **Windows Hypervisor Platform** o **Isolamento core → Integrità della memoria** impediscono a VirtualBox di usare VT-x. Sintomi: “VT-x non disponibile”, avvio interrotto, o VM che non partono.

Opzioni:

- Usa la [guida Hyper-V](windows-hyperv.md) se vuoi tenere Hyper-V attivo
- Oppure disattiva temporaneamente le funzioni hypervisor in conflitto e riavvia (vedi [risoluzione problemi](troubleshooting.md))

## Passi successivi

- [Post-installazione](post-install.md) — Guest Additions, reti, snapshot
- [Reset password](password-reset.md)
- [Risoluzione problemi](troubleshooting.md)
