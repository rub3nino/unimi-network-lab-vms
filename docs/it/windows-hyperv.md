# Windows — Hyper-V

[English](../en/windows-hyperv.md) | [Italiano](windows-hyperv.md)

Eseguire le immagini del corso UniMi con Microsoft Hyper-V convertendo il disco VirtualBox in VHDX.

> **Nota di trasparenza:** una validazione GUI end-to-end su ogni edizione/build di Windows **non** è stata completata dall’autore in questo ambiente. I comandi seguono la documentazione Microsoft Hyper-V e l’uso di `qemu-img`. Dove il passo dipende da un host Hyper-V locale è indicato come **non testato dall’autore**.

## Perché non WSL?

**WSL / WSL2 non sostituisce** queste VM di corso:

- I laboratori sono appliance Ubuntu complete con una toolchain specifica (Open vSwitch, IMUNES, Wireshark GUI, Docker, ecc.).
- WSL è un ambiente Linux leggero integrato in Windows: non importa appliance `.ova` e non riproduce lo stack di rete virtuale previsto dal corso.
- Usa VirtualBox o Hyper-V (o un altro hypervisor) per le immagini ufficiali.

## Prerequisiti

- Edizione Windows con Hyper-V (Pro/Education/Enterprise lato client, oppure Server)
- Ruolo/funzionalità Hyper-V attiva; PowerShell elevato
- [`qemu-img`](https://qemu.weilnetz.de/w64/) nel `PATH` (build Windows del progetto QEMU o pacchetti MSYS2/Chocolatey — installa da una fonte di cui ti fidi)
- File `.ova` locale dai canali ufficiali del corso

## Impostazioni consigliate

| Impostazione | Valore |
| --- | --- |
| Generazione | **1** (BIOS legacy) |
| vCPU / RAM | Vedi `vms.json` (`labreti2019`: 2/4096; `reti-e-cloud`: 4/4096) |
| Disco | VHDX convertito dal VMDK |
| Firmware | BIOS — **non** UEFI (Gen 2) |

La Generazione 2 (UEFI) causa spesso fallimenti di boot / kernel panic con queste immagini.

## Importazione con script

```powershell
# Esegui come Amministratore
cd percorso\unimi-network-lab-vms
.\scripts\windows\Import-HyperV.ps1 -OvaPath 'D:\corso\reti.ova' -VmId reti-e-cloud -SwitchName 'Default Switch'
```

Dry-run:

```powershell
.\scripts\windows\Import-HyperV.ps1 -OvaPath 'D:\corso\reti.ova' -VmId reti-e-cloud -DryRun
```

## Conversione e creazione manuali

```powershell
mkdir C:\vm\reti\extract
tar -xf 'D:\corso\reti.ova' -C C:\vm\reti\extract

# Metti tra virgolette i percorsi — il nome del disco può contenere spazi
qemu-img info 'C:\vm\reti\extract\RETI E CLOUD-disk002.vmdk'
qemu-img convert -p -f vmdk -O vhdx 'C:\vm\reti\extract\RETI E CLOUD-disk002.vmdk' C:\vm\reti\reti-e-cloud.vhdx

New-VM -Name 'reti-e-cloud' -Generation 1 -MemoryStartupBytes 4GB -VHDPath C:\vm\reti\reti-e-cloud.vhdx
Set-VMProcessor -VMName 'reti-e-cloud' -Count 4
Connect-VMNetworkAdapter -VMName 'reti-e-cloud' -SwitchName 'Default Switch'
Start-VM -Name 'reti-e-cloud'
```

## Schede di rete: sintetica vs legacy

- **Sintetica** (predefinita): prestazioni migliori; i kernel Ubuntu moderni includono i driver Hyper-V (`hv_`). Provala per prima su Ubuntu 24.04 (`reti-e-cloud`).
- **Legacy**: NIC emulata; usala se l’ospite non ha rete con l’adattatore sintetico (più frequente su guest più vecchi). Passa `-UseLegacyNetworkAdapter` allo script.

## Checksum (opzionale)

```powershell
Get-FileHash -Algorithm SHA256 'D:\corso\immagine.ova'
```

Confronta solo con eventuali hash pubblicati dal docente. Questo repo non pubblica digest delle immagini.

## Passi successivi

- [Post-installazione](post-install.md)
- [Risoluzione problemi](troubleshooting.md)
- Alternativa: [VirtualBox su Windows](windows-virtualbox.md)
