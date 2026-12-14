#!/usr/bin/env bash
# Build a tiny VirtualBox-style .ova for CI / local script testing.
# Uses the public CirrOS cloud image (not UniMi course material).
# Disk href deliberately contains spaces to exercise quoting paths.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

OUT_DIR="${OUT_DIR:-${REPO_ROOT}/tests/out}"
CACHE_DIR="${CACHE_DIR:-${REPO_ROOT}/tests/cache}"
CIRROS_VERSION="${CIRROS_VERSION:-0.6.2}"
CIRROS_URL="${CIRROS_URL:-https://download.cirros-cloud.net/${CIRROS_VERSION}/cirros-${CIRROS_VERSION}-x86_64-disk.img}"
DISK_NAME='RETI E CLOUD-disk002.vmdk'
OVA_NAME="${OVA_NAME:-ci-synthetic.ova}"
OVF_NAME="ci-synthetic.ovf"

usage() {
  cat <<EOF
Usage: $(basename "$0") [--out-dir DIR] [--cache-dir DIR]

Downloads the public CirrOS ${CIRROS_VERSION} amd64 disk (cached), converts it to a
streamOptimized VMDK named '${DISK_NAME}', writes a minimal OVF, and packs a .ova.

Environment overrides: OUT_DIR, CACHE_DIR, CIRROS_VERSION, CIRROS_URL, OVA_NAME
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --out-dir) OUT_DIR="${2:-}"; shift 2 ;;
    --cache-dir) CACHE_DIR="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage >&2; exit 1 ;;
  esac
done

need() { command -v "$1" >/dev/null 2>&1 || { echo "ERROR: missing command: $1" >&2; exit 1; }; }
need curl
need qemu-img
need tar
need python3

mkdir -p "${CACHE_DIR}" "${OUT_DIR}"
STAGING="$(mktemp -d "${OUT_DIR}/staging.XXXXXX")"
cleanup() { rm -rf "${STAGING}"; }
trap cleanup EXIT

CIRROS_IMG="${CACHE_DIR}/cirros-${CIRROS_VERSION}-x86_64-disk.img"
if [[ ! -f "${CIRROS_IMG}" ]]; then
  echo "==> Downloading CirrOS ${CIRROS_VERSION} → ${CIRROS_IMG}" >&2
  curl -fL --retry 3 -o "${CIRROS_IMG}.partial" "${CIRROS_URL}" >&2
  mv "${CIRROS_IMG}.partial" "${CIRROS_IMG}"
else
  echo "==> Using cached CirrOS image: ${CIRROS_IMG}" >&2
fi

VMDK_PATH="${STAGING}/${DISK_NAME}"
echo "==> Converting to streamOptimized VMDK (quoted path with spaces)" >&2
# Progress meter belongs on stderr so wrappers can capture the OVA path from stdout.
qemu-img convert -p -f qcow2 -O vmdk -o subformat=streamOptimized \
  "${CIRROS_IMG}" "${VMDK_PATH}" 1>&2

CAPACITY_BYTES="$(qemu-img info --output=json "${VMDK_PATH}" | python3 -c 'import json,sys; print(json.load(sys.stdin)["virtual-size"])')"
FILE_SIZE="$(wc -c < "${VMDK_PATH}" | tr -d ' ')"

OVF_PATH="${STAGING}/${OVF_NAME}"
python3 - "${OVF_PATH}" "${DISK_NAME}" "${CAPACITY_BYTES}" <<'PY'
import sys
ovf_path, disk_name, capacity = sys.argv[1], sys.argv[2], sys.argv[3]
# Minimal OVF 1.0 envelope accepted by VBoxManage import and by our extract path.
xml = f'''<?xml version="1.0"?>
<Envelope ovf:version="1.0" xml:lang="en-US"
  xmlns="http://schemas.dmtf.org/ovf/envelope/1"
  xmlns:ovf="http://schemas.dmtf.org/ovf/envelope/1"
  xmlns:rasd="http://schemas.dmtf.org/wbem/wscim/1/cim-schema/2/CIM_ResourceAllocationSettingData"
  xmlns:vssd="http://schemas.dmtf.org/wbem/wscim/1/cim-schema/2/CIM_VirtualSystemSettingData"
  xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
  <References>
    <File ovf:id="file1" ovf:href="{disk_name}"/>
  </References>
  <DiskSection>
    <Info>List of the virtual disks used in the package</Info>
    <Disk ovf:capacity="{capacity}" ovf:diskId="vmdisk1" ovf:fileRef="file1"
      ovf:format="http://www.vmware.com/interfaces/specifications/vmdk.html#streamOptimized"/>
  </DiskSection>
  <NetworkSection>
    <Info>Logical networks used in the package</Info>
    <Network ovf:name="NAT">
      <Description>Logical network used by this appliance.</Description>
    </Network>
  </NetworkSection>
  <VirtualSystem ovf:id="ci-synthetic">
    <Info>Synthetic test appliance (CirrOS)</Info>
    <OperatingSystemSection ovf:id="100">
      <Info>The kind of installed guest operating system</Info>
      <Description>Linux</Description>
    </OperatingSystemSection>
    <VirtualHardwareSection>
      <Info>Virtual hardware requirements for a virtual machine</Info>
      <System>
        <vssd:ElementName>Virtual Hardware Family</vssd:ElementName>
        <vssd:InstanceID>0</vssd:InstanceID>
        <vssd:VirtualSystemIdentifier>ci-synthetic</vssd:VirtualSystemIdentifier>
        <vssd:VirtualSystemType>virtualbox-2.2</vssd:VirtualSystemType>
      </System>
      <Item>
        <rasd:Caption>1 virtual CPU</rasd:Caption>
        <rasd:Description>Number of virtual CPUs</rasd:Description>
        <rasd:ElementName>1 virtual CPU</rasd:ElementName>
        <rasd:InstanceID>1</rasd:InstanceID>
        <rasd:ResourceType>3</rasd:ResourceType>
        <rasd:VirtualQuantity>1</rasd:VirtualQuantity>
      </Item>
      <Item>
        <rasd:AllocationUnits>MegaBytes</rasd:AllocationUnits>
        <rasd:Caption>256 MB of memory</rasd:Caption>
        <rasd:Description>Memory Size</rasd:Description>
        <rasd:ElementName>256 MB of memory</rasd:ElementName>
        <rasd:InstanceID>2</rasd:InstanceID>
        <rasd:ResourceType>4</rasd:ResourceType>
        <rasd:VirtualQuantity>256</rasd:VirtualQuantity>
      </Item>
      <Item>
        <rasd:Address>0</rasd:Address>
        <rasd:Caption>sataController0</rasd:Caption>
        <rasd:Description>SATA Controller</rasd:Description>
        <rasd:ElementName>sataController0</rasd:ElementName>
        <rasd:InstanceID>3</rasd:InstanceID>
        <rasd:ResourceSubType>AHCI</rasd:ResourceSubType>
        <rasd:ResourceType>20</rasd:ResourceType>
      </Item>
      <Item>
        <rasd:AddressOnParent>0</rasd:AddressOnParent>
        <rasd:Caption>disk1</rasd:Caption>
        <rasd:Description>Disk Image</rasd:Description>
        <rasd:ElementName>disk1</rasd:ElementName>
        <rasd:HostResource>/disk/vmdisk1</rasd:HostResource>
        <rasd:InstanceID>4</rasd:InstanceID>
        <rasd:Parent>3</rasd:Parent>
        <rasd:ResourceType>17</rasd:ResourceType>
      </Item>
      <Item>
        <rasd:AutomaticAllocation>true</rasd:AutomaticAllocation>
        <rasd:Caption>Ethernet adapter on 'NAT'</rasd:Caption>
        <rasd:Connection>NAT</rasd:Connection>
        <rasd:ElementName>Ethernet adapter on 'NAT'</rasd:ElementName>
        <rasd:InstanceID>5</rasd:InstanceID>
        <rasd:ResourceSubType>E1000</rasd:ResourceSubType>
        <rasd:ResourceType>10</rasd:ResourceType>
      </Item>
    </VirtualHardwareSection>
  </VirtualSystem>
</Envelope>
'''
with open(ovf_path, 'w', encoding='utf-8') as f:
    f.write(xml)
PY

OVA_PATH="${OUT_DIR}/${OVA_NAME}"
rm -f "${OVA_PATH}"
# OVA = tar of OVF + VMDK (ustar). Quote the VMDK member name carefully via -C.
(
  cd "${STAGING}"
  tar -cf "${OVA_PATH}" "${OVF_NAME}" "${DISK_NAME}"
)

echo "==> Wrote ${OVA_PATH} ($(du -h "${OVA_PATH}" | awk '{print $1}'), vmdk bytes=${FILE_SIZE})" >&2
tar -tf "${OVA_PATH}" >&2
qemu-img info "${VMDK_PATH}" 2>&1 | head -8 >&2 || true
# Final stdout line is the OVA path (for wrappers that capture it).
printf '%s\n' "${OVA_PATH}"
