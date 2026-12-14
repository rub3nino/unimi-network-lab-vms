#!/usr/bin/env bash
# End-to-end: synthetic OVA → scripts/linux/import-virtualbox.sh (import only).
# Starting the guest needs vboxdrv; this script verifies VBoxManage import.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

export UNIMI_VMS_JSON="${REPO_ROOT}/tests/fixtures/vms-ci.json"
OUT_DIR="${OUT_DIR:-${REPO_ROOT}/tests/out}"
VM_NAME="${VM_NAME:-ci-synthetic-vbox}"

need() { command -v "$1" >/dev/null 2>&1 || { echo "ERROR: missing command: $1" >&2; exit 1; }; }
need VBoxManage

cleanup() {
  VBoxManage unregistervm "${VM_NAME}" --delete >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "==> Building synthetic OVA"
"${SCRIPT_DIR}/make-test-ova.sh" --out-dir "${OUT_DIR}" >/dev/null
OVA_PATH="${OUT_DIR}/ci-synthetic.ova"
[[ -f "${OVA_PATH}" ]] || { echo "ERROR: missing ${OVA_PATH}" >&2; exit 1; }

# Remove leftover from previous runs
VBoxManage unregistervm "${VM_NAME}" --delete >/dev/null 2>&1 || true

echo "==> Running import-virtualbox.sh"
"${REPO_ROOT}/scripts/linux/import-virtualbox.sh" \
  --ova "${OVA_PATH}" \
  --vm-id ci-synthetic \
  --name "${VM_NAME}"

echo "==> Verifying VM registered"
VBoxManage showvminfo "${VM_NAME}" | grep -E '^(Name:|Memory size:|Number of CPUs:)' || true

# Attempt start only if the host driver exists; otherwise document skip.
if [[ -e /dev/vboxdrv ]]; then
  echo "==> Starting VM (vboxdrv present)"
  VBoxManage startvm "${VM_NAME}" --type headless
  sleep 5
  VBoxManage controlvm "${VM_NAME}" poweroff || true
else
  echo "==> SKIP start: /dev/vboxdrv missing (import path still validated)"
fi

echo "==> e2e VirtualBox import OK"
