#!/usr/bin/env bash
# Import a UniMi networking-course OVA into VirtualBox on Intel macOS.
# Apple Silicon: VirtualBox only supports Arm64 guests — use UTM/QEMU instead.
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
FORCE_ARM=0

usage() {
  cat <<EOF
Usage: $(basename "$0") --ova PATH --vm-id ID [options]

Import a UniMi course VirtualBox OVA on Intel Macs.

Required:
  --ova PATH          Local path to the .ova
  --vm-id ID          Profile id: labreti2019 | reti-e-cloud

Options:
  --name NAME         VirtualBox VM name (default: profile display_name)
  --start             Start the VM after import
  --force-arm-host    Skip the Apple Silicon abort (for CI/testing only; import will not run amd64 guests)
  --dry-run           Print planned VBoxManage commands only
  -h, --help          Show this help

IMPORTANT — Apple Silicon (M-series):
  Per Oracle VirtualBox 7.1 documentation, Arm hosts only run Arm64 guests.
  These UniMi images are amd64 (x86_64). Use scripts/macos/run-qemu-apple-silicon.sh
  or UTM in Emulate mode instead. See docs/en/macos-apple-silicon.md.
EOF
  usage_common_footer
}

detect_apple_silicon() {
  local arch
  arch="$(uname -m)"
  [[ "${arch}" == "arm64" ]]
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --ova) OVA_PATH="${2:-}"; shift 2 ;;
    --vm-id) VM_ID="${2:-}"; shift 2 ;;
    --name) VM_NAME="${2:-}"; shift 2 ;;
    --start) START_VM=1; shift ;;
    --force-arm-host) FORCE_ARM=1; shift ;;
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

if detect_apple_silicon && [[ "${FORCE_ARM}" -eq 0 ]]; then
  cat >&2 <<'EOF'
ERROR: This host appears to be Apple Silicon (arm64).

Oracle VirtualBox on Arm hosts supports Arm64 guests only — not x86_64/amd64.
These UniMi lab images are amd64 and will not run under VirtualBox here.

Use instead:
  - UTM with virtualization type "Emulate" (QEMU TCG), or
  - scripts/macos/run-qemu-apple-silicon.sh

Expect full software emulation to be noticeably slower than native/x86 hosts.
EOF
  exit 1
fi

info "VM profile: ${VM_ID} (${VM_GUEST_OS})"
info "Target VirtualBox name: ${VM_NAME}"
info "Suggested resources: ${VM_VCPU} vCPU / ${VM_MEMORY_MB} MiB"
info "Login user (no password in repo): ${VM_LOGIN_USER}"

if [[ "${DRY_RUN}" -eq 1 ]]; then
  cat <<EOF
DRY-RUN plan (Intel Mac):
  VBoxManage import $(printf '%q' "${OVA_PATH}") --vsys 0 --vmname $(printf '%q' "${VM_NAME}")
  VBoxManage modifyvm $(printf '%q' "${VM_NAME}") --cpus ${VM_VCPU} --memory ${VM_MEMORY_MB}
EOF
  exit 0
fi

need_cmd VBoxManage

if VBoxManage showvminfo "${VM_NAME}" >/dev/null 2>&1; then
  die "A VirtualBox VM named '${VM_NAME}' already exists. Rename with --name or remove the old VM."
fi

info "Importing OVA…"
VBoxManage import "${OVA_PATH}" --vsys 0 --vmname "${VM_NAME}"
VBoxManage modifyvm "${VM_NAME}" --cpus "${VM_VCPU}" --memory "${VM_MEMORY_MB}"

info "Import complete."
VBoxManage showvminfo "${VM_NAME}" | grep -E '^(Name:|Guest OS:|Memory size:|Number of CPUs:|Firmware:|NIC 1:)' || true

if [[ "${START_VM}" -eq 1 ]]; then
  VBoxManage startvm "${VM_NAME}" --type gui
else
  info "Start when ready: VBoxManage startvm $(printf '%q' "${VM_NAME}") --type gui"
fi

info "Login: ${VM_LOGIN_USER} (password from course material)"
