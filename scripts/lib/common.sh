#!/usr/bin/env bash
# Shared helpers for UniMi network-lab VM import scripts.
# shellcheck disable=SC2034

# Resolve repository root from this file's location.
SCRIPT_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_LIB_DIR}/../.." && pwd)"
# Default profile file; load_vm_profile re-resolves UNIMI_VMS_JSON at call time.
VMS_JSON="${REPO_ROOT}/vms.json"

resolve_vms_json() {
  VMS_JSON="${UNIMI_VMS_JSON:-${REPO_ROOT}/vms.json}"
}

die() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

info() {
  printf '==> %s\n' "$*"
}

warn() {
  printf 'WARNING: %s\n' "$*" >&2
}

need_cmd() {
  local cmd="$1"
  command -v "${cmd}" >/dev/null 2>&1 || die "Required command not found: ${cmd}"
}

abs_path() {
  # Portable absolute path for an existing file or directory.
  local target="$1"
  if [[ -d "${target}" ]]; then
    (cd "${target}" && pwd)
  else
    local dir base
    dir="$(cd "$(dirname "${target}")" && pwd)"
    base="$(basename "${target}")"
    printf '%s/%s\n' "${dir}" "${base}"
  fi
}

usage_common_footer() {
  cat <<'EOF'

VM profiles are defined in vms.json at the repository root.
Download the .ova only from official UniMi course channels (Ariel / teacher instructions).
This project never ships images, FTP details, or passwords.
EOF
}

list_known_vm_ids() {
  need_cmd python3
  resolve_vms_json
  python3 - "${VMS_JSON}" <<'PY'
import json, sys
path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    data = json.load(f)
print(" ".join(sorted(data["vms"].keys())))
PY
}

# Load a VM profile into shell variables prefixed with VM_
# Sets: VM_ID VM_DISPLAY_NAME VM_DISK_VMDK VM_VCPU VM_MEMORY_MB VM_FIRMWARE
#        VM_DISK_BUS VM_NIC_MODEL VM_OSINFO VM_OSINFO_FALLBACK VM_LOGIN_USER VM_GUEST_OS
load_vm_profile() {
  local vm_id="$1"
  need_cmd python3
  resolve_vms_json
  [[ -f "${VMS_JSON}" ]] || die "Missing profile file: ${VMS_JSON}"

  # Export key=value lines; values are shell-safe (no newlines).
  local env_block
  env_block="$(
    python3 - "${VMS_JSON}" "${vm_id}" <<'PY'
import json, shlex, sys
path, vm_id = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8") as f:
    data = json.load(f)
vm = data["vms"].get(vm_id)
if vm is None:
    known = ", ".join(sorted(data["vms"]))
    sys.stderr.write(f"Unknown VM id {vm_id!r}. Known: {known}\n")
    sys.exit(2)
mapping = {
    "VM_ID": vm["id"],
    "VM_DISPLAY_NAME": vm["display_name"],
    "VM_DISK_VMDK": vm["disk_vmdk_name"],
    "VM_VCPU": str(vm["vcpu"]),
    "VM_MEMORY_MB": str(vm["memory_mb"]),
    "VM_FIRMWARE": vm["firmware"],
    "VM_DISK_BUS": vm["disk_bus"],
    "VM_NIC_MODEL": vm["nic_model"],
    "VM_OSINFO": vm["osinfo"],
    "VM_OSINFO_FALLBACK": vm["osinfo_fallback"],
    "VM_LOGIN_USER": vm["login_user"],
    "VM_GUEST_OS": vm["guest_os"],
}
for k, v in mapping.items():
    print(f"{k}={shlex.quote(v)}")
PY
  )" || die "Failed to load profile for VM id: ${vm_id}"

  # shellcheck disable=SC1090
  eval "${env_block}"
}

require_ova() {
  local ova_path="$1"
  [[ -n "${ova_path}" ]] || die "Missing path to .ova file"
  [[ -f "${ova_path}" ]] || die "OVA not found: ${ova_path}"
  case "${ova_path}" in
    *.ova|*.OVA) ;;
    *) warn "File does not end with .ova — continuing anyway: ${ova_path}" ;;
  esac
}

extract_ova() {
  # Extract OVA (tar archive) into workdir. Prints nothing; caller uses workdir.
  local ova_path="$1"
  local workdir="$2"
  need_cmd tar
  mkdir -p "${workdir}"
  info "Extracting OVA into ${workdir}"
  # OVA is a tar archive of OVF + VMDK (+ optional MF).
  tar -xf "${ova_path}" -C "${workdir}"
}

find_vmdk() {
  # Prefer the profile disk name; fall back to the first .vmdk found.
  local workdir="$1"
  local expected_name="$2"
  local candidate="${workdir}/${expected_name}"
  if [[ -f "${candidate}" ]]; then
    printf '%s\n' "${candidate}"
    return 0
  fi
  # Case-insensitive / find by basename walk (handles nested extract paths).
  local found
  found="$(find "${workdir}" -type f -name "${expected_name}" 2>/dev/null | head -n 1 || true)"
  if [[ -n "${found}" ]]; then
    printf '%s\n' "${found}"
    return 0
  fi
  found="$(find "${workdir}" -type f -iname '*.vmdk' 2>/dev/null | head -n 1 || true)"
  if [[ -n "${found}" ]]; then
    warn "Expected disk '${expected_name}' not found; using: ${found}"
    printf '%s\n' "${found}"
    return 0
  fi
  die "No VMDK disk found under ${workdir} (expected '${expected_name}')"
}

convert_vmdk_to_qcow2() {
  local vmdk_path="$1"
  local qcow2_path="$2"
  need_cmd qemu-img
  if [[ -f "${qcow2_path}" ]]; then
    info "qcow2 already exists, skipping convert: ${qcow2_path}"
    return 0
  fi
  info "Converting VMDK → qcow2 (this can take several minutes)"
  info "Source: ${vmdk_path}"
  qemu-img info "${vmdk_path}" || true
  qemu-img convert -p -f vmdk -O qcow2 "${vmdk_path}" "${qcow2_path}"
  info "Conversion done: ${qcow2_path}"
  qemu-img info "${qcow2_path}" || true
}

print_disk_space_hint() {
  local path="$1"
  if command -v qemu-img >/dev/null 2>&1 && [[ -f "${path}" ]]; then
    info "Disk image info (virtual size matters for free space planning):"
    qemu-img info "${path}" || true
  else
    warn "Install qemu-img to measure virtual disk size: qemu-img info <disk>"
  fi
}
