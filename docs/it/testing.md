# Stato dei test

[English](../en/testing.md) | [Italiano](testing.md)

Questa pagina registra ciò che i maintainer hanno davvero eseguito. I file `.ova` del corso non sono mai archiviati nel repository.

## Appliance sintetica

`tests/make-test-ova.sh` scarica l’immagine cloud pubblica [CirrOS](https://download.cirros-cloud.net/) amd64 (cache in `tests/cache/`), la converte in VMDK **streamOptimized** chiamato `RETI E CLOUD-disk002.vmdk` (spazi voluti), scrive un OVF minimo e crea `tests/out/ci-synthetic.ova`.

I profili per quell’appliance sono in `tests/fixtures/vms-ci.json`. Indirizza gli script così:

```bash
export UNIMI_VMS_JSON="$PWD/tests/fixtures/vms-ci.json"
```

## Comandi automatici / locali

```bash
# Job CI: estrazione + conversione qemu-img (libvirt non richiesto)
./tests/run-extract-convert.sh

# Import libvirt completo (usa qemu:///session e TCG se manca /dev/kvm)
./tests/run-e2e-kvm.sh

# Import VirtualBox via VBoxManage (avvio saltato senza /dev/vboxdrv)
./tests/run-e2e-virtualbox.sh
```

## Risultati (ambiente dell’autore, 2026-12-14)

| Test | Esito |
| --- | --- |
| `run-extract-convert.sh` | OK |
| `run-e2e-kvm.sh` (import + dominio `running` dopo `virsh start`) | OK (TCG, `qemu:///session`, `--network none`) |
| `run-e2e-virtualbox.sh` (`VBoxManage import`) | OK; avvio saltato (niente `vboxdrv` / header kernel allineati) |
| OVA ufficiali UniMi `labreti2019` / `reti-e-cloud` | Non disponibili in CI — **non testate qui** |
| Hyper-V Gen 1 / GUI UTM Emulate | **Non testato dall’autore** |
| Host macOS Intel / Apple Silicon | Solo script e docs — **non testato dall’autore** su hardware Mac |

## Miglioramenti agli script coperti da questi test

- Quoting dei percorsi disco con spazi
- Override `UNIMI_VMS_JSON` per profili alternativi
- In `import-kvm.sh`: auto-detect `qemu:///system` vs `qemu:///session`, `--virt-type qemu` senza KVM, fallback a `--network none` se la rete nominata manca
