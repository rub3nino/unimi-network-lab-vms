# Post-installazione

[English](../en/post-install.md) | [Italiano](post-install.md)

Dopo il boot del guest, regola le funzioni di integrazione con cautela. I laboratori del corso possono richiedere una rete quasi “di fabbrica”: cambia modalità solo se capisci l’esercizio.

## Accesso

| VM | Utente | Password |
| --- | --- | --- |
| labreti2019 | `labreti2019` | Solo dal materiale ufficiale del corso |
| reti-e-cloud | `maksim` | Solo dal materiale ufficiale del corso |

Questo repository non memorizza mai le password dei guest. Se l’hai dimenticata, vedi [reset password](password-reset.md).

## Strumenti guest

### VirtualBox Guest Additions

Migliorano clipboard, mouse e cartelle condivise.

1. Nella VM avviata: **Dispositivi → Inserisci immagine CD delle Guest Additions**
2. Nel guest, monta il CD ed esegui l’installer (servono strumenti di build / header del kernel allineati)
3. Riavvia il guest

Su Ubuntu 18.04 (`labreti2019`) gli header possono essere scomodi perché il rilascio è fuori dal supporto standard: preferisci le Guest Additions allineate alla versione di VirtualBox sull’host e tieni il guest isolato quando possibile.

### SPICE vdagent (KVM / virt-manager)

Con grafica SPICE, nel guest:

```bash
sudo apt update
sudo apt install spice-vdagent
sudo systemctl enable --now spice-vdagent 2>/dev/null || true
```

(`apt update` su Ubuntu 18.04 senza ESM può fallire o avvisare — vedi nota EOL sotto.)

## Cartelle condivise

- **VirtualBox**: Impostazioni → Cartelle condivise; montaggio con Guest Additions (gruppo `vboxsf`).
- **libvirt/virtio-fs o 9p**: avanzato; di solito non necessario per i laboratori UniMi di reti.

## Modalità di rete

| Modalità | Uso tipico |
| --- | --- |
| **NAT** | Uscita Internet predefinita per apt; l’host raggiunge il guest con port-forward |
| **Bridged** | Il guest compare sulla LAN (utile in alcuni lab multi-macchina; attenzione alle reti condivise) |
| **Host-only / isolata** | Comunicazione host↔guest senza esposizione LAN; utile per esperimenti rischiosi |

Molte OVA VirtualBox partono in NAT. Il bridged può fallire su Wi‑Fi o reti di ateneo bloccate. Fai uno snapshot prima di cambiare NIC. Esercizi che costruiscono overlay *dentro* il guest (OVS, IMUNES, reti Docker) spesso funzionano bene dietro NAT.

## Snapshot

Prima di esperimenti distruttivi:

```bash
# VirtualBox
VBoxManage snapshot labreti2019 take 'pulita-prima-del-lab'

# libvirt
virsh snapshot-create-as labreti2019 pulita-prima-del-lab
```

## Ridimensionare il disco

1. Spegnere il guest.
2. Allargare l’immagine (`VBoxManage modifymedium`, oppure `qemu-img resize file.qcow2 +20G`).
3. Avviare e far crescere partizione/filesystem nel guest (`growpart`/`resize2fs` o `lvextend` a seconda del layout).

Fai sempre uno snapshot prima. Il layout partizioni varia: controlla con `lsblk`.

## Tastiera italiana

```bash
sudo localectl set-keymap it
setxkbmap it
```

Anche la keymap lato hypervisor (libvirt `--keymap it`, impostazioni tastiera VirtualBox) aiuta prima del login.

## Aggiornamenti e fine supporto di Ubuntu 18.04

**Ubuntu 18.04 LTS** ha raggiunto la [fine del supporto standard il 31 maggio 2023](https://ubuntu.com/18-04). Tratta `labreti2019` come **appliance di laboratorio isolata**:

- Non usarla come sistema quotidiano né esporla a reti non fidate.
- Evita `apt full-upgrade` alla cieca che può rompere gli strumenti del corso.
- Preferisci le istruzioni del corso per i pacchetti.

**Ubuntu 24.04** (`reti-e-cloud`) è nel supporto standard al momento della stesura, ma fai comunque uno snapshot prima di aggiornamenti importanti così IMUNES/Docker restano riproducibili.
