#!/usr/bin/env bash
# CI-friendly: build synthetic OVA, extract, convert VMDK→qcow2 (spaces in path).
# Does not require libvirt or VirtualBox.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
# shellcheck disable=SC1091
source "${REPO_ROOT}/scripts/lib/common.sh"

export UNIMI_VMS_JSON="${REPO_ROOT}/tests/fixtures/vms-ci.json"
OUT_DIR="${OUT_DIR:-${REPO_ROOT}/tests/out}"
WORKDIR="${WORKDIR:-${OUT_DIR}/extract-convert-work}"

echo "==> Building synthetic OVA"
"${SCRIPT_DIR}/make-test-ova.sh" --out-dir "${OUT_DIR}" >/dev/null
OVA_PATH="${OUT_DIR}/ci-synthetic.ova"
[[ -f "${OVA_PATH}" ]] || die "OVA not found after build: ${OVA_PATH}"

load_vm_profile ci-synthetic
rm -rf "${WORKDIR}"
mkdir -p "${WORKDIR}/extract"
extract_ova "${OVA_PATH}" "${WORKDIR}/extract"
VMDK_PATH="$(find_vmdk "${WORKDIR}/extract" "${VM_DISK_VMDK}")"
[[ "${VMDK_PATH}" == *" "* ]] || die "Expected spaces in VMDK path for quoting regression: ${VMDK_PATH}"
QCOW2_PATH="${WORKDIR}/ci-synthetic.qcow2"
rm -f "${QCOW2_PATH}"
convert_vmdk_to_qcow2 "${VMDK_PATH}" "${QCOW2_PATH}"
[[ -f "${QCOW2_PATH}" ]] || die "qcow2 missing after convert"
qemu-img info "${QCOW2_PATH}" >/dev/null
info "extract+convert OK: ${QCOW2_PATH}"
