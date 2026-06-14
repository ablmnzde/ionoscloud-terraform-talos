#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
MODULE_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
source "${SCRIPT_DIR}/lib/worker-inventory.sh"

CONFIG_DIR="${CONFIG_DIR:-${MODULE_DIR}/.generated/talos-configs}"
OUTPUT_DIR="${OUTPUT_DIR:-${MODULE_DIR}/.generated/cidata}"
BUILD_ISO="${BUILD_ISO:-false}"
DNS1="${DNS1:-1.1.1.1}"
DNS2="${DNS2:-8.8.8.8}"
GATEWAY_IP="${GATEWAY_IP:-10.10.0.254}"
CD_LABEL="${CD_LABEL:-cidata}"

find_iso_builder() {
  if command -v xorriso >/dev/null 2>&1; then
    printf 'xorriso'
  elif command -v genisoimage >/dev/null 2>&1; then
    printf 'genisoimage'
  elif command -v mkisofs >/dev/null 2>&1; then
    printf 'mkisofs'
  fi
}

render_worker() {
  local worker_name="$1"
  local worker_ip="$2"
  local worker_dir="${OUTPUT_DIR}/${worker_name}"

  mkdir -p "${worker_dir}"
  cp "${CONFIG_DIR}/${worker_name}.yaml" "${worker_dir}/user-data"

  cat >"${worker_dir}/meta-data" <<EOF
instance-id: ${worker_name}
local-hostname: ${worker_name}
EOF

  cat >"${worker_dir}/network-config" <<EOF
version: 1
config:
  - type: physical
    name: ens6
    subnets:
      - type: static
        address: ${worker_ip}/24
        gateway: ${GATEWAY_IP}
        dns_nameservers:
          - ${DNS1}
          - ${DNS2}
EOF
}

build_iso() {
  local worker_name="$1"
  local worker_dir="${OUTPUT_DIR}/${worker_name}"
  local iso_path="${OUTPUT_DIR}/${worker_name}-cidata.iso"
  local builder="$2"

  case "${builder}" in
    xorriso)
      xorriso -as mkisofs -output "${iso_path}" -volid "${CD_LABEL}" -rock -joliet \
        "${worker_dir}/user-data" "${worker_dir}/meta-data" "${worker_dir}/network-config" >/dev/null 2>&1
      ;;
    genisoimage|mkisofs)
      "${builder}" -output "${iso_path}" -V "${CD_LABEL}" -r -J \
        "${worker_dir}/user-data" "${worker_dir}/meta-data" "${worker_dir}/network-config" >/dev/null 2>&1
      ;;
  esac
}

mkdir -p "${OUTPUT_DIR}"

while read -r worker_name worker_ip worker_mac worker_pxe_mac; do
  if [[ ! -f "${CONFIG_DIR}/${worker_name}.yaml" ]]; then
    echo "required file not found: ${CONFIG_DIR}/${worker_name}.yaml" >&2
    exit 1
  fi
  render_worker "${worker_name}" "${worker_ip}"
done < <(worker_inventory_rows)

if [[ "${BUILD_ISO}" == "true" ]]; then
  iso_builder="$(find_iso_builder)"
  if [[ -z "${iso_builder}" ]]; then
    echo "BUILD_ISO=true was requested but no ISO builder was found" >&2
    exit 1
  fi

  while read -r worker_name worker_ip worker_mac worker_pxe_mac; do
    build_iso "${worker_name}" "${iso_builder}"
  done < <(worker_inventory_rows)
fi

echo "Generated NoCloud cidata assets in ${OUTPUT_DIR}"
