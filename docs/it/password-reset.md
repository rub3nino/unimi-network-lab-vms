# Reimpostare una password guest dimenticata

[English](../en/password-reset.md) | [Italiano](password-reset.md)

Le password del corso arrivano solo tramite **materiale ufficiale UniMi**. Questo repository non documenta mai la password predefinita.

Se hai perso la password di `labreti2019` o `maksim`, reimpostala da recovery mode (stessa idea su VirtualBox, KVM, Hyper-V e QEMU con boot BIOS legacy).

## Procedura (recovery Ubuntu / GRUB)

1. Avvia la VM ed entra nel menu **GRUB** (tieni premuto **Shift** o premi ripetutamente **Esc** all’avvio — i tempi variano).
2. Evidenzia la voce del kernel predefinito → premi **`e`** per modificare.
3. Trova la riga che inizia con `linux` e aggiungi in coda:
   - `single`
   - oppure `init=/bin/bash`
4. Avvia la voce modificata (**Ctrl-X** o **F10**).
5. Se ottieni una shell di root in sola lettura con `init=/bin/bash`:

   ```bash
   mount -o remount,rw /
   passwd labreti2019    # oppure: passwd maksim
   sync
   reboot -f
   ```

6. Se la recovery offre “root password for maintenance”, imposta la password con `passwd <utente>` e riavvia.

Dopo il reboot, accedi con l’utente in `vms.json` e la password appena impostata.

## Note

- Fai uno snapshot prima di modificare gli argomenti di boot GRUB.
- Non incollare password in issue, commit o pull request.
- Se il disco fosse cifrato (poco comune su queste immagini di lab), i passi cambiano: segui la documentazione Ubuntu per root cifrato.
