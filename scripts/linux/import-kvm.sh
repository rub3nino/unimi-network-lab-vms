#!/usr/bin/env bash
# Import a UniMi networking-course OVA into KVM/libvirt (legacy BIOS, SATA, e1000).
# Usage: import-kvm.sh --ova /path/to/image.ova --vm-id labreti2019 [--name NAME] [--workdir DIR] [--dry-run] [--start]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

OVA_PATH=""
VM_ID=""
VM_NAME=""
WORKDIR=""
DRY_RUN=0
START_VM=0
KEEP_EXTRACT=0
NETWORK_BRIDGE="default"
GRAPHICS="vnc"
KEYMAP=""
CONNECT_URI=""
VIRT_TYPE=""

usage() {
  cat <<EOF
Usage: $(basename "$0") --ova PATH --vm-id ID [options]

Import a UniMi course VirtualBox OVA into libvirt/KVM.

Required:
  --ova PATH          Local path to the .ova (download from official course channels)
  --vm-id ID          Profile id from vms.json: labreti2019 | reti-e-cloud

Options:
  --name NAME         libvirt domain name (default: profile display_name)
  --workdir DIR       Working directory for extract/convert (default: ./work/<name>)
  --connect URI       libvirt URI (default: auto — qemu:///system then qemu:///session)
  --virt-type TYPE    kvm or qemu (default: kvm if /dev/kvm exists, else qemu/TCG)
  --network NET       libvirt network name, or 'none' (default: default)
  --graphics TYPE     vnc, spice, or none (default: vnc)
  --keymap LAYOUT     Optional keymap, e.g. it
  --start             Start the VM after define
  --keep-extract      Keep extracted OVA contents
  --dry-run           Print planned actions without changing the system
  -h, --help          Show this help

Verified settings used here: legacy BIOS (not UEFI), SATA disk bus, e1000 NIC.
Without /dev/kvm the script falls back to QEMU TCG (--virt-type qemu).
EOF
  usage_common_footer
}

detect_connect_uri() {
  if virsh -c qemu:///system list >/dev/null 2>&1; then
    printf '%s\n' 'qemu:///system'
    return 0
  fi
  if virsh -c qemu:///session list >/dev/null 2>&1; then
    printf '%s\n' 'qemu:///session'
    return 0
  fi
  return 1
}

detect_virt_type() {
  if [[ -e /dev/kvm ]]; then
    printf '%s\n' 'kvm'
  else
    printf '%s\n' 'qemu'
  fi
}

network_exists() {
  local uri="$1"
  local net="$2"
  [[ "${net}" == "none" ]] && return 0
  virsh -c "${uri}" net-info "${net}" >/dev/null 2>&1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --ova) OVA_PATH="${2:-}"; shift 2 ;;
    --vm-id) VM_ID="${2:-}"; shift 2 ;;
    --name) VM_NAME="${2:-}"; shift 2 ;;
    --workdir) WORKDIR="${2:-}"; shift 2 ;;
    --connect) CONNECT_URI="${2:-}"; shift 2 ;;
    --virt-type) VIRT_TYPE="${2:-}"; shift 2 ;;
    --network) NETWORK_BRIDGE="${2:-}"; shift 2 ;;
    --graphics) GRAPHICS="${2:-}"; shift 2 ;;
    --keymap) KEYMAP="${2:-}"; shift 2 ;;
    --start) START_VM=1; shift ;;
    --keep-extract) KEEP_EXTRACT=1; shift ;;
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

WORKDIR="${WORKDIR:-${REPO_ROOT}/work/${VM_NAME}}"
EXTRACT_DIR="${WORKDIR}/extract"
QCOW2_PATH="${WORKDIR}/${VM_NAME}.qcow2"

if [[ -z "${CONNECT_URI}" ]]; then
  CONNECT_URI="$(detect_connect_uri)" || true
fi
if [[ -z "${VIRT_TYPE}" ]]; then
  VIRT_TYPE="$(detect_virt_type)"
fi

info "VM profile: ${VM_ID} (${VM_GUEST_OS})"
info "libvirt name: ${VM_NAME}"
info "Resources: ${VM_VCPU} vCPU / ${VM_MEMORY_MB} MiB RAM"
info "Login user (no password in repo): ${VM_LOGIN_USER}"
info "Connect: ${CONNECT_URI:-'(auto — unresolved)'}; virt-type: ${VIRT_TYPE}"

if [[ "${DRY_RUN}" -eq 1 ]]; then
  cat <<EOF
DRY-RUN plan:
  1. Check commands: tar, qemu-img, virt-install, virsh
  2. Extract OVA → ${EXTRACT_DIR}
  3. Locate disk '${VM_DISK_VMDK}' (quoted; may contain spaces)
  4. qemu-img convert -p -f vmdk -O qcow2 <vmdk> ${QCOW2_PATH}
  5. virt-install --connect ${CONNECT_URI:-qemu:///system|session} --virt-type ${VIRT_TYPE}
       --import --name ${VM_NAME} --vcpus ${VM_VCPU} --memory ${VM_MEMORY_MB}
       --boot hd --disk path=${QCOW2_PATH},bus=${VM_DISK_BUS},format=qcow2
       --network network=${NETWORK_BRIDGE},model=${VM_NIC_MODEL}  (or none)
       --graphics ${GRAPHICS} --osinfo ${VM_OSINFO} (fallback ${VM_OSINFO_FALLBACK})
       --noautoconsole
  Note: --boot uses legacy BIOS (not UEFI). Do not select UEFI for these images.
EOF
  exit 0
fi

need_cmd tar
need_cmd qemu-img
need_cmd virt-install
need_cmd virsh

[[ -n "${CONNECT_URI}" ]] || die "No usable libvirt URI (tried qemu:///system and qemu:///session). Is libvirt running?"

if ! network_exists "${CONNECT_URI}" "${NETWORK_BRIDGE}"; then
  warn "libvirt network '${NETWORK_BRIDGE}' not found on ${CONNECT_URI}; falling back to --network none"
  NETWORK_BRIDGE="none"
fi

if virsh -c "${CONNECT_URI}" dominfo "${VM_NAME}" >/dev/null 2>&1; then
  die "A libvirt domain named '${VM_NAME}' already exists. Choose --name or undefine the old one."
fi

mkdir -p "${WORKDIR}"
if [[ ! -d "${EXTRACT_DIR}" ]] || [[ -z "$(find "${EXTRACT_DIR}" -type f -iname '*.vmdk' 2>/dev/null | head -n 1 || true)" ]]; then
  rm -rf "${EXTRACT_DIR}"
  extract_ova "${OVA_PATH}" "${EXTRACT_DIR}"
else
  info "Reusing previous extract: ${EXTRACT_DIR}"
fi

VMDK_PATH="$(find_vmdk "${EXTRACT_DIR}" "${VM_DISK_VMDK}")"
print_disk_space_hint "${VMDK_PATH}"
convert_vmdk_to_qcow2 "${VMDK_PATH}" "${QCOW2_PATH}"

# Resolve osinfo: prefer profile value, fall back if osinfo-query is available and missing.
OSINFO_ARG="${VM_OSINFO}"
if command -v osinfo-query >/dev/null 2>&1; then
  if ! osinfo-query os short-id="${VM_OSINFO}" >/dev/null 2>&1; then
    warn "osinfo '${VM_OSINFO}' not found locally; trying fallback '${VM_OSINFO_FALLBACK}'"
    OSINFO_ARG="${VM_OSINFO_FALLBACK}"
  fi
fi

if [[ "${NETWORK_BRIDGE}" == "none" ]]; then
  NETWORK_ARG="none"
else
  NETWORK_ARG="network=${NETWORK_BRIDGE},model=${VM_NIC_MODEL}"
fi

VIRT_INSTALL_ARGS=(
  --connect "${CONNECT_URI}"
  --virt-type "${VIRT_TYPE}"
  --name "${VM_NAME}"
  --vcpus "${VM_VCPU}"
  --memory "${VM_MEMORY_MB}"
  --import
  --boot hd
  --disk "path=${QCOW2_PATH},format=qcow2,bus=${VM_DISK_BUS}"
  --network "${NETWORK_ARG}"
  --graphics "${GRAPHICS}"
  --osinfo "${OSINFO_ARG}"
  --noautoconsole
)

if [[ -n "${KEYMAP}" ]]; then
  VIRT_INSTALL_ARGS+=(--keymap "${KEYMAP}")
fi

info "Defining VM with virt-install (legacy BIOS boot)"
run_virt_install() {
  virt-install "$@"
}

if ! run_virt_install "${VIRT_INSTALL_ARGS[@]}"; then
  warn "virt-install failed with --osinfo ${OSINFO_ARG}; retrying with --osinfo detect=on,require=off"
  VIRT_INSTALL_ARGS_FALLBACK=()
  skip_next=0
  for a in "${VIRT_INSTALL_ARGS[@]}"; do
    if [[ "${skip_next}" -eq 1 ]]; then
      skip_next=0
      continue
    fi
    if [[ "${a}" == "--osinfo" ]]; then
      skip_next=1
      continue
    fi
    VIRT_INSTALL_ARGS_FALLBACK+=("${a}")
  done
  VIRT_INSTALL_ARGS_FALLBACK+=(--osinfo "detect=on,require=off")
  run_virt_install "${VIRT_INSTALL_ARGS_FALLBACK[@]}"
fi

# virt-install --import typically starts the domain; stop unless --start requested.
if [[ "${START_VM}" -eq 0 ]]; then
  if virsh -c "${CONNECT_URI}" domstate "${VM_NAME}" 2>/dev/null | grep -qi running; then
    info "Stopping domain (omit auto-start; pass --start to keep it running)"
    virsh -c "${CONNECT_URI}" destroy "${VM_NAME}" >/dev/null || true
  fi
fi

if [[ "${KEEP_EXTRACT}" -eq 0 ]]; then
  info "Removing extract directory (qcow2 kept). Use --keep-extract to retain."
  rm -rf "${EXTRACT_DIR}"
fi

info "Done. Domain: ${VM_NAME}"
info "Start:   virsh -c ${CONNECT_URI} start ${VM_NAME}"
info "Console: virt-viewer --connect ${CONNECT_URI} ${VM_NAME}   # or virt-manager"
info "Login:   ${VM_LOGIN_USER} (password from course material)"
info "Disk:    ${QCOW2_PATH}"
