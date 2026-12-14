# Reset a forgotten guest password

[English](password-reset.md) | [Italiano](../it/password-reset.md)

Course passwords are distributed only via **official UniMi material**. This repository never documents the default password.

If you lost the password for `labreti2019` or `maksim`, reset it from recovery mode (works the same idea on VirtualBox, KVM, Hyper-V, and QEMU when using legacy BIOS boot).

## Outline (Ubuntu recovery / GRUB)

1. Start the VM and enter the **GRUB** menu (hold **Shift** or spam **Esc** during early boot — timing varies).
2. Highlight the default kernel entry → press **`e`** to edit.
3. Find the line starting with `linux`, and append one of:
   - `single`
   - or `init=/bin/bash`
4. Boot the edited entry (**Ctrl-X** or **F10**).
5. If you land in a read-only root shell with `init=/bin/bash`:

   ```bash
   mount -o remount,rw /
   passwd labreti2019    # or: passwd maksim
   sync
   reboot -f
   ```

6. If recovery mode offers “root password for maintenance”, set the password with `passwd <username>` and reboot.

After reboot, log in with the username from `vms.json` and the password you just set.

## Notes

- Prefer taking a snapshot before editing GRUB boot args.
- Do not paste passwords into issues, commits, or pull requests.
- If disk encryption were enabled (uncommon for these lab images), recovery steps differ — follow Ubuntu encrypted-root docs in that case.
