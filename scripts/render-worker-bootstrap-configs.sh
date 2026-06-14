#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
MODULE_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
source "${SCRIPT_DIR}/lib/worker-inventory.sh"

BASE_CONFIG_DIR="${BASE_CONFIG_DIR:-/root/talos}"
OUTPUT_DIR="${OUTPUT_DIR:-${MODULE_DIR}/.generated/talos-configs}"

mkdir -p "${OUTPUT_DIR}"

while read -r worker_name worker_ip worker_mac worker_pxe_mac; do
  if [[ ! -f "${BASE_CONFIG_DIR}/${worker_name}.yaml" ]]; then
    echo "required file not found: ${BASE_CONFIG_DIR}/${worker_name}.yaml" >&2
    exit 1
  fi

  cp "${BASE_CONFIG_DIR}/${worker_name}.yaml" "${OUTPUT_DIR}/${worker_name}.yaml"
done < <(worker_inventory_rows)

echo "Rendered worker machine configs into ${OUTPUT_DIR}"
