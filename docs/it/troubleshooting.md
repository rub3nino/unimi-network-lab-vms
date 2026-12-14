# Risoluzione problemi

[English](../en/troubleshooting.md) | [Italiano](troubleshooting.md)

## Virtualizzazione disabilitata nel firmware

**Sintomi:** VirtualBox/Hyper-V/KVM non avviano; messaggi su VT-x / AMD-V / SVM non disponibili.

**Cosa fare:** Entra nel setup firmware (UEFI/BIOS) dell’**host**, abilita Intel VT-x / AMD-V / SVM / “Virtualization Technology”, salva e riavvia. Su portatili aziendali può essere bloccato da policy.

## Hyper-V in conflitto con VirtualBox (Windows)

**Sintomi:** `VERR_NEM_NOT_AVAILABLE`, VT-x non disponibile con funzioni Hyper-V attive.

**Opzioni:**

- Usa Hyper-V per queste VM ([guida](windows-hyperv.md)), oppure
- Disabilita Hyper-V / “Windows Hypervisor Platform” / Integrità della memoria, riavvia, poi usa VirtualBox

I nomi esatti delle funzioni Windows variano per versione: segui la documentazione Microsoft e VirtualBox aggiornata.

## Kernel panic / nessun boot con UEFI

Queste immagini sono verificate con **BIOS legacy**.

- libvirt: `--boot hd` (BIOS), non `--boot uefi`
- Hyper-V: **Generazione 1**, non Gen 2
- UTM/QEMU: SeaBIOS / non-UEFI

Se hai già creato una VM UEFI, ricreala in BIOS invece di combattere Secure Boot/NVRAM.

## Schermo nero / controller grafico sbagliato (VirtualBox)

Prova a cambiare **Schermo → Controller grafico**:

- `VMSVGA` (comune per guest Linux moderni)
- `VBoxSVGA` / `VBoxVGA` su guest più vecchi

Aumenta un poco la memoria video e disabilita l’accelerazione 3D se resta nero. Il controller ottimale può variare.

## Nomi file con spazi

Il disco di `reti-e-cloud` si chiama `RETI E CLOUD-disk002.vmdk`. **Metti sempre tra virgolette i percorsi:**

```bash
qemu-img convert -p -f vmdk -O qcow2 \
  "/percorso/extract/RETI E CLOUD-disk002.vmdk" \
  /percorso/reti-e-cloud.qcow2
```

In PowerShell: `-LiteralPath` / stringhe tra virgolette. Gli script forniti già quotano i percorsi.

## Spazio disco — misurare, non indovinare

Dopo aver estratto l’OVA:

```bash
qemu-img info "/percorso/disco.vmdk"
```

Usa la **virtual size** (e la size allocata) per pianificare lo spazio per qcow2/VHDX più un margine. Non basarti solo sulla dimensione del file `.ova`.

## Checksum

```bash
# Linux / macOS
sha256sum immagine-corso.ova

# Windows PowerShell
Get-FileHash -Algorithm SHA256 .\immagine-corso.ova
```

Confronta solo con hash pubblicati dal docente/pagina del corso. Questo progetto non distribuisce immagini né digest ufficiali.

## Lentezza su Apple Silicon o import VirtualBox fallito

Atteso: VirtualBox non esegue guest amd64 su host Arm. Usa UTM Emulate / `run-qemu-apple-silicon.sh`. La lentezza sotto TCG è normale — vedi [guida Apple Silicon](macos-apple-silicon.md).

## Permesso negato verso libvirt

Aggiungi l’utente al gruppo `libvirt` (e talvolta `kvm`), poi esci e rientra nella sessione. Oppure usa `sudo virsh` solo quando appropriato.

## Errori di prerequisiti negli script

Gli script escono con `ERROR: Required command not found: …`. Installa lo strumento mancante (`qemu-img`, `VBoxManage`, `virt-install`, `tar`) e rilancia. Usa `--dry-run` / `-DryRun` per stampare il piano senza modifiche.
