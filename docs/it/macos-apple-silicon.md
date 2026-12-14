# macOS (Apple Silicon) — emulazione UTM / QEMU

[English](../en/macos-apple-silicon.md) | [Italiano](macos-apple-silicon.md)

Le immagini UniMi sono **amd64 (x86_64)**. Apple Silicon (M1/M2/M3/…) è **arm64**. Serve **emulazione CPU completa** (QEMU TCG), non la virtualizzazione hardware di un guest Arm.

## Aspettative realistiche

- L’emulazione funziona ma è **sensibilmente lenta** (boot, apt, Docker, IMUNES).
- Preferisci un PC **Intel/AMD**, un PC del laboratorio universitario o un’istanza cloud x86 quando ti serve prestazioni decenti.
- Laboratori annidati (tanti container/bridge) risultano ancora più pesanti sotto TCG.

## VirtualBox su Apple Silicon

Secondo la [documentazione Oracle VirtualBox 7.1](https://docs.oracle.com/en/virtualization/virtualbox/7.1/user/Introduction.html):

- Su host Arm, VirtualBox supporta **solo guest Arm64**.
- I guest **x86 / x86_64 non sono supportati** su host Arm.

**Non** aspettarti che queste OVA del corso partano sotto VirtualBox sui Mac M-series. Usa UTM (Emulate) oppure QEMU da Homebrew.

## Opzione A — UTM (GUI)

> **Non testato dall’autore** come procedura GUI completa in questo ambiente di build. I passi seguono il flusso documentato “Emulate” di UTM e la pratica di conversione QEMU.

1. Installa [UTM](https://mac.getutm.app/) dal sito del progetto o dal Mac App Store.
2. Converti il disco in locale (Terminale):

   ```bash
   mkdir -p ~/vms/reti/extract
   tar -xf ~/Downloads/reti.ova -C ~/vms/reti/extract
   # Metti tra virgolette i percorsi — il disco reti-e-cloud ha spazi nel nome:
   qemu-img convert -p -f vmdk -O qcow2 \
     ~/vms/reti/extract/"RETI E CLOUD-disk002.vmdk" \
     ~/vms/reti/reti-e-cloud.qcow2
   ```

   Se serve: `brew install qemu`.

3. In UTM: **Create a New Virtual Machine** → **Emulate** (non Virtualize) → **Other**.
4. Architettura: **x86_64**. Memoria/CPU secondo `vms.json`.
5. Usa il **qcow2** esistente come disco; preferisci IDE/SATA se proposto.
6. Avvia con **BIOS legacy** / SeaBIOS se l’interfaccia lo consente — **non UEFI**.
7. NIC: **e1000** emulata (allineata alle impostazioni KVM verificate).
8. Accedi con l’utente del corso (`maksim` / `labreti2019`). Password solo dal materiale didattico.

## Opzione B — script QEMU (Homebrew)

```bash
brew install qemu
./scripts/macos/run-qemu-apple-silicon.sh \
  --ova ~/Downloads/labreti2019.ova \
  --vm-id labreti2019
```

Flag utili:

```bash
./scripts/macos/run-qemu-apple-silicon.sh --ova ~/Downloads/x.ova --vm-id reti-e-cloud --dry-run
./scripts/macos/run-qemu-apple-silicon.sh --ova ~/Downloads/x.ova --vm-id reti-e-cloud --convert-only

# Port-forward SSH (rete user): host 2222 → guest 22
ssh -p 2222 maksim@127.0.0.1   # quando sshd è attivo; utente dal profilo
```

Lo script usa `accel=tcg`, `e1000`, disco AHCI e boot tipo SeaBIOS (niente UEFI).

## Passi successivi

- [Post-installazione](post-install.md)
- [Risoluzione problemi](troubleshooting.md)
- Mac Intel: [macOS Intel / VirtualBox](macos-intel.md)
