# Linux — KVM / libvirt

[English](../en/linux-kvm.md) | [Italiano](linux-kvm.md)

Convertire il `.ova` VirtualBox e definire un dominio libvirt. Impostazioni verificate per queste immagini:

| Impostazione | Valore |
| --- | --- |
| Firmware | BIOS legacy (non UEFI) |
| Bus disco | SATA |
| NIC | e1000 |
| Grafica | VNC o SPICE |
| Risorse | Vedi `vms.json` |

Conversione che ha funzionato: `tar -xf X.ova` poi `qemu-img convert -p -f vmdk -O qcow2 '<disco>.vmdk' nome.qcow2`.

## Prerequisiti

```bash
# Esempio Debian/Ubuntu — i nomi pacchetto variano per distro
sudo apt install qemu-kvm libvirt-daemon-system virtinst virt-manager qemu-utils
# Aggiungi l'utente al gruppo libvirt, poi rieffettua il login
```

Verifica KVM: `kvm-ok` oppure controlla `/dev/kvm`. Senza `/dev/kvm`, `import-kvm.sh` usa `--virt-type qemu` (TCG). Seleziona automaticamente `qemu:///system` o `qemu:///session`, e passa a `--network none` se la rete nominata non esiste.

## Importazione con script

```bash
./scripts/linux/import-kvm.sh \
  --ova ~/Downloads/labreti2019.ova \
  --vm-id labreti2019

./scripts/linux/import-kvm.sh \
  --ova ~/Downloads/"RETI E CLOUD.ova" \
  --vm-id reti-e-cloud \
  --graphics spice \
  --keymap it \
  --start
```

Dry-run:

```bash
./scripts/linux/import-kvm.sh --ova ~/Downloads/x.ova --vm-id labreti2019 --dry-run
```

Opzioni utili: `--connect qemu:///session`, `--virt-type qemu`, `--network none`, `--graphics none`.

Lo script: estrae l’OVA, trova il disco del profilo (percorsi tra virgolette; gestisce gli spazi in `RETI E CLOUD-disk002.vmdk`), converte in qcow2 ed esegue `virt-install --import` con `--boot hd` (BIOS), `bus=sata`, `model=e1000` e `--osinfo` da `vms.json` con fallback.

## Comandi manuali

```bash
WORKDIR=~/vms/labreti2019
mkdir -p "$WORKDIR/extract"
tar -xf ~/Downloads/labreti2019.ova -C "$WORKDIR/extract"
qemu-img info "$WORKDIR/extract/LabReti2019-disk001.vmdk"
qemu-img convert -p -f vmdk -O qcow2 \
  "$WORKDIR/extract/LabReti2019-disk001.vmdk" \
  "$WORKDIR/labreti2019.qcow2"

virt-install \
  --name labreti2019 \
  --vcpus 2 --memory 4096 \
  --import \
  --boot hd \
  --disk "path=$WORKDIR/labreti2019.qcow2,format=qcow2,bus=sata" \
  --network network=default,model=e1000 \
  --graphics vnc \
  --osinfo ubuntu18.04 \
  --noautoconsole
```

Se `--osinfo ubuntu18.04` / `ubuntu24.04` non è noto, prova `--osinfo linux2022` oppure `--osinfo detect=on,require=off`.

## virt-manager / GNOME Boxes

- **virt-manager**: dopo che lo script definisce il dominio, aprilo per console, NIC e snapshot. Se crei la VM a mano, allinea SATA + e1000 + BIOS.
- **GNOME Boxes**: comodo per VM semplici; import OVA e controllo fine di BIOS/UEFI e modello NIC sono più limitati. Preferisci virt-manager o `virt-install`. (**Percorso solo-Boxes non testato dall’autore**.)

## Tastiera italiana (opzionale)

```bash
./scripts/linux/import-kvm.sh ... --keymap it
# oppure nella sessione guest: setxkbmap it   /   localectl set-keymap it
```

## Passi successivi

- [Post-installazione](post-install.md)
- [Risoluzione problemi](troubleshooting.md)
