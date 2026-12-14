#!/usr/bin/env bash
# Import a UniMi networking-course OVA into VirtualBox on Linux.
# Usage: import-virtualbox.sh --ova /path/to/image.ova --vm-id labreti2019 [--name NAME] [--dry-run]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

OVA_PATH=""
VM_ID=""
VM_NAME=""
DRY_RUN=0
START_VM=0

usage() {
  cat <<EOF
Usage: $(basename "$0") --ova PATH --vm-id ID [options]

Import a UniMi course VirtualBox OVA with VBoxManage.

Required:
  --ova PATH          Local path to the .ova
  --vm-id ID          Profile id: labreti2019 | reti-e-cloud

Options:
  --name NAME         VirtualBox VM name (default: profile display_name)
  --start             Start the VM after import
  --dry-run           Print planned VBoxManage commands only
  -h, --help          Show this help
EOF
  usage_common_footer
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --ova) OVA_PATH="${2:-}"; shift 2 ;;
    --vm-id) VM_ID="${2:-}"; shift 2 ;;
    --name) VM_NAME="${2:-}"; shift 2 ;;
    --start) START_VM=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown argument: $1 (try --help)" ;;
  esac
done

[[ -n "${OVA_PATH}" && -n "${VM_ID}" ]] || { usage >&2; die "Missing --ova and/or --vm-id"; }

load_vm_profile "${VM_ID}"
VM_NAME="${VM_NAME:-${VM_DISPLAY_NAME}}"
OVA_PATH="$(abs_path "${OVA_PATH}")"
require_ova "${OVA_PATH}"

info "VM profile: ${VM_ID} (${VM_GUEST_OS})"
info "Target VirtualBox name: ${VM_NAME}"
info "Suggested resources: ${VM_VCPU} vCPU / ${VM_MEMORY_MB} MiB"
info "Login user (no password in repo): ${VM_LOGIN_USER}"

if [[ "${DRY_RUN}" -eq 1 ]]; then
  cat <<EOF
DRY-RUN plan:
  VBoxManage import $(printf '%q' "${OVA_PATH}") --vsys 0 --vmname $(printf '%q' "${VM_NAME}")
  VBoxManage modifyvm $(printf '%q' "${VM_NAME}") --cpus ${VM_VCPU} --memory ${VM_MEMORY_MB}
  # Optional: ensure e1000 NIC / BIOS (OVA usually already set)
  VBoxManage showvminfo $(printf '%q' "${VM_NAME}")
EOF
  exit 0
fi

need_cmd VBoxManage

if VBoxManage showvminfo "${VM_NAME}" >/dev/null 2>&1; then
  die "A VirtualBox VM named '${VM_NAME}' already exists. Rename with --name or remove the old VM."
fi

info "Importing OVA (may take several minutes)…"
VBoxManage import "${OVA_PATH}" --vsys 0 --vmname "${VM_NAME}"

info "Applying recommended CPU/RAM from vms.json"
VBoxManage modifyvm "${VM_NAME}" --cpus "${VM_VCPU}" --memory "${VM_MEMORY_MB}"

info "Import complete. Summary:"
VBoxManage showvminfo "${VM_NAME}" | grep -E '^(Name:|Guest OS:|Memory size:|Number of CPUs:|Firmware:|NIC 1:|Storage Controller)' || true

if [[ "${START_VM}" -eq 1 ]]; then
  info "Starting VM…"
  VBoxManage startvm "${VM_NAME}" --type gui
else
  info "Start when ready: VBoxManage startvm $(printf '%q' "${VM_NAME}") --type gui"
fi

info "Login: ${VM_LOGIN_USER} (password from course material)"
