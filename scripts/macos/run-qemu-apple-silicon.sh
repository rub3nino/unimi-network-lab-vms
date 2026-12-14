#!/usr/bin/env bash
# Convert a UniMi course OVA and launch it with qemu-system-x86_64 (TCG) on Apple Silicon.
# Full x86_64 emulation — functional but slow. Prefer an Intel/AMD host when possible.
# Usage: run-qemu-apple-silicon.sh --ova PATH --vm-id ID [--ssh-port N] [--dry-run] [--convert-only]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

OVA_PATH=""
VM_ID=""
VM_NAME=""
WORKDIR=""
DRY_RUN=0
CONVERT_ONLY=0
SSH_HOST_PORT=2222
KEEP_EXTRACT=0

usage() {
  cat <<EOF
Usage: $(basename "$0") --ova PATH --vm-id ID [options]

Convert OVA → qcow2 and run with qemu-system-x86_64 using TCG (software) emulation.
Intended for Apple Silicon Macs where VirtualBox cannot run amd64 guests.

Required:
  --ova PATH          Local path to the .ova
  --vm-id ID          Profile id: labreti2019 | reti-e-cloud

Options:
  --name NAME         Base name for workdir/disk (default: profile display_name)
  --workdir DIR       Working directory (default: ./work/<name>)
  --ssh-port PORT     Host port forwarded to guest SSH 22 (default: 2222)
  --convert-only      Only extract + convert; do not start QEMU
  --keep-extract      Keep extracted OVA contents
  --dry-run           Print plan only
  -h, --help          Show this help

Install QEMU via Homebrew:  brew install qemu

Networking: user-mode (SLIRP) with SSH forward host:PORT → guest:22.
Graphics:   GTK or Cocoa display if available, else VNC on localhost:5900.
EOF
  usage_common_footer
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --ova) OVA_PATH="${2:-}"; shift 2 ;;
    --vm-id) VM_ID="${2:-}"; shift 2 ;;
    --name) VM_NAME="${2:-}"; shift 2 ;;
    --workdir) WORKDIR="${2:-}"; shift 2 ;;
    --ssh-port) SSH_HOST_PORT="${2:-}"; shift 2 ;;
    --convert-only) CONVERT_ONLY=1; shift ;;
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

info "VM profile: ${VM_ID} (${VM_GUEST_OS}, amd64)"
info "Emulation: QEMU TCG (no hardware accel for x86_64 on Apple Silicon)"
info "Resources: ${VM_VCPU} vCPU / ${VM_MEMORY_MB} MiB — expect slow boot and high CPU use"
info "Login user (no password in repo): ${VM_LOGIN_USER}"

if [[ "${DRY_RUN}" -eq 1 ]]; then
  cat <<EOF
DRY-RUN plan:
  1. tar -xf OVA → ${EXTRACT_DIR}
  2. Locate '${VM_DISK_VMDK}' (quote paths — spaces possible)
  3. qemu-img convert -p -f vmdk -O qcow2 <vmdk> ${QCOW2_PATH}
  4. qemu-system-x86_64 \\
       -machine q35,accel=tcg \\
       -cpu qemu64 \\
       -smp ${VM_VCPU} -m ${VM_MEMORY_MB} \\
       -drive file=${QCOW2_PATH},if=none,id=disk0,format=qcow2 \\
       -device ich9-ahci,id=ahci \\
       -device ide-hd,drive=disk0,bus=ahci.0 \\
       -netdev user,id=net0,hostfwd=tcp::${SSH_HOST_PORT}-:22 \\
       -device e1000,netdev=net0 \\
       -boot order=c \\
       -display default
  SSH after guest boots: ssh -p ${SSH_HOST_PORT} ${VM_LOGIN_USER}@127.0.0.1
EOF
  exit 0
fi

need_cmd tar
need_cmd qemu-img
if [[ "${CONVERT_ONLY}" -eq 0 ]]; then
  need_cmd qemu-system-x86_64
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

if [[ "${KEEP_EXTRACT}" -eq 0 ]]; then
  rm -rf "${EXTRACT_DIR}"
fi

if [[ "${CONVERT_ONLY}" -eq 1 ]]; then
  info "Convert-only done: ${QCOW2_PATH}"
  exit 0
fi

# Prefer AHCI/SATA-like attachment; SeaBIOS (default) = legacy BIOS, not UEFI.
QEMU_ARGS=(
  -name "${VM_NAME}"
  -machine "q35,accel=tcg"
  -cpu qemu64
  -smp "${VM_VCPU}"
  -m "${VM_MEMORY_MB}"
  -drive "file=${QCOW2_PATH},if=none,id=disk0,format=qcow2"
  -device "ich9-ahci,id=ahci"
  -device "ide-hd,drive=disk0,bus=ahci.0"
  -netdev "user,id=net0,hostfwd=tcp::${SSH_HOST_PORT}-:22"
  -device "e1000,netdev=net0"
  -boot order=c
)

# Display: let QEMU pick a default UI; fall back to VNC if needed by the user.
if qemu-system-x86_64 -display help 2>&1 | grep -qi cocoa; then
  QEMU_ARGS+=(-display cocoa)
elif qemu-system-x86_64 -display help 2>&1 | grep -qi gtk; then
  QEMU_ARGS+=(-display gtk)
else
  warn "No cocoa/gtk display detected; starting VNC on 127.0.0.1:5900"
  QEMU_ARGS+=(-display "vnc=127.0.0.1:0")
fi

info "Starting QEMU (TCG). First boot can take a long time on Apple Silicon."
info "SSH (once sshd is up in the guest): ssh -p ${SSH_HOST_PORT} ${VM_LOGIN_USER}@127.0.0.1"
info "Stop the VM from the QEMU monitor/window, or Ctrl-C in this terminal."

exec qemu-system-x86_64 "${QEMU_ARGS[@]}"
