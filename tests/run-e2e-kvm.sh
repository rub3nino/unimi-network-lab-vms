#!/usr/bin/env bash
# End-to-end: synthetic OVA → scripts/linux/import-kvm.sh (session/TCG friendly).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

export UNIMI_VMS_JSON="${REPO_ROOT}/tests/fixtures/vms-ci.json"
OUT_DIR="${OUT_DIR:-${REPO_ROOT}/tests/out}"
WORKDIR="${WORKDIR:-${OUT_DIR}/e2e-kvm-work}"
VM_NAME="${VM_NAME:-ci-synthetic-e2e}"
CONNECT_URI="${CONNECT_URI:-}"
KEEP="${KEEP:-0}"

need() { command -v "$1" >/dev/null 2>&1 || { echo "ERROR: missing command: $1" >&2; exit 1; }; }
need virt-install
need virsh
need qemu-img

echo "==> Building synthetic OVA"
"${SCRIPT_DIR}/make-test-ova.sh" --out-dir "${OUT_DIR}" >/dev/null
OVA_PATH="${OUT_DIR}/ci-synthetic.ova"
[[ -f "${OVA_PATH}" ]] || { echo "ERROR: missing ${OVA_PATH}" >&2; exit 1; }

cleanup() {
  if [[ "${KEEP}" != "1" ]]; then
    uri="${CONNECT_URI:-qemu:///session}"
    virsh -c "${uri}" destroy "${VM_NAME}" >/dev/null 2>&1 || true
    virsh -c "${uri}" undefine "${VM_NAME}" >/dev/null 2>&1 || true
    rm -rf "${WORKDIR}"
  fi
}
trap cleanup EXIT

# Prefer caller-supplied URI; otherwise let import-kvm auto-detect.
EXTRA_ARGS=()
if [[ -n "${CONNECT_URI}" ]]; then
  EXTRA_ARGS+=(--connect "${CONNECT_URI}")
fi

# Force TCG when no KVM (CI / nested VMs without /dev/kvm).
if [[ ! -e /dev/kvm ]]; then
  EXTRA_ARGS+=(--virt-type qemu)
fi

# Session URIs rarely have the default network; none is fine for import smoke.
EXTRA_ARGS+=(--network none --graphics none)

echo "==> Running import-kvm.sh"
"${REPO_ROOT}/scripts/linux/import-kvm.sh" \
  --ova "${OVA_PATH}" \
  --vm-id ci-synthetic \
  --name "${VM_NAME}" \
  --workdir "${WORKDIR}" \
  "${EXTRA_ARGS[@]}"

# Resolve URI the same way the importer would if unset.
if [[ -z "${CONNECT_URI}" ]]; then
  if virsh -c qemu:///system list >/dev/null 2>&1; then
    CONNECT_URI='qemu:///system'
  else
    CONNECT_URI='qemu:///session'
  fi
fi

echo "==> Verifying domain exists"
virsh -c "${CONNECT_URI}" dominfo "${VM_NAME}" >/dev/null
# Domain should be shut off unless --start was used (importer stops by default).
state="$(virsh -c "${CONNECT_URI}" domstate "${VM_NAME}")"
echo "==> Domain state: ${state}"

# Brief boot smoke with TCG: start, wait, confirm still running or crashed cleanly.
echo "==> Boot smoke (start → wait → destroy)"
virsh -c "${CONNECT_URI}" start "${VM_NAME}"
sleep 8
state="$(virsh -c "${CONNECT_URI}" domstate "${VM_NAME}")"
echo "==> Domain state after boot wait: ${state}"
[[ "${state}" == "running" ]] || { echo "ERROR: expected running, got ${state}" >&2; exit 1; }
virsh -c "${CONNECT_URI}" destroy "${VM_NAME}" >/dev/null
virsh -c "${CONNECT_URI}" undefine "${VM_NAME}" >/dev/null
# Prevent trap double-undefine noise
KEEP=1
rm -rf "${WORKDIR}"
echo "==> e2e KVM/libvirt import OK"
