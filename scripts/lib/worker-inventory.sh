#!/usr/bin/env bash

set -euo pipefail

if [[ -z "${MODULE_DIR:-}" ]]; then
  WORKER_INVENTORY_SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
  MODULE_DIR="$(cd -- "${WORKER_INVENTORY_SCRIPT_DIR}/../.." && pwd)"
fi

WORKER_INVENTORY_PYTHON_BIN="${WORKER_INVENTORY_PYTHON_BIN:-python3}"
WORKER_INVENTORY_FILE="${WORKER_INVENTORY_FILE:-${MODULE_DIR}/variables.tf}"

worker_inventory_rows() {
  "${WORKER_INVENTORY_PYTHON_BIN}" - "${WORKER_INVENTORY_FILE}" <<'PY'
import pathlib
import re
import sys

path = pathlib.Path(sys.argv[1])
text = path.read_text()

match = re.search(
    r'variable\s+"worker_servers"\s*{.*?default\s*=\s*\[(.*?)\n\s*\]',
    text,
    re.S,
)
if not match:
    raise SystemExit("failed to parse worker_servers from variables.tf")

block = match.group(1)
entries = re.findall(r'{(.*?)}', block, re.S)

for entry in entries:
    name_match = re.search(r'name\s*=\s*"([^"]+)"', entry)
    ip_match = re.search(r'ip\s*=\s*"([^"]+)"', entry)
    mac_match = re.search(r'mac\s*=\s*"([^"]+)"', entry)
    pxe_mac_match = re.search(r'pxe_mac\s*=\s*"([^"]+)"', entry)
    if name_match and ip_match and mac_match:
        pxe_mac = pxe_mac_match.group(1) if pxe_mac_match else ""
        print(f"{name_match.group(1)} {ip_match.group(1)} {mac_match.group(1)} {pxe_mac}")
PY
}
