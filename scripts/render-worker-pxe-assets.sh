#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
MODULE_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
source "${SCRIPT_DIR}/lib/worker-inventory.sh"

CONFIG_DIR="${CONFIG_DIR:-${MODULE_DIR}/.generated/talos-configs}"
OUTPUT_DIR="${OUTPUT_DIR:-${MODULE_DIR}/.generated/pxe}"
HTTP_ROOT="${HTTP_ROOT:-${OUTPUT_DIR}/http}"
DNSMASQ_ROOT="${DNSMASQ_ROOT:-${OUTPUT_DIR}/dnsmasq}"
TFTP_ROOT="${TFTP_ROOT:-/srv/tftp}"
HTTP_BASE_URL="${HTTP_BASE_URL:-http://10.20.0.5}"
PXE_HTTP_PATH="${PXE_HTTP_PATH:-/talos-pxe}"
CONFIG_HTTP_PATH="${CONFIG_HTTP_PATH:-/talos-configs/by-mac}"
PXE_INTERFACE="${PXE_INTERFACE:-ens8}"
PXE_GATEWAY="${PXE_GATEWAY:-10.20.0.5}"
PXE_DNS_SERVER="${PXE_DNS_SERVER:-10.20.0.5}"
PXE_DHCP_RANGE_START="${PXE_DHCP_RANGE_START:-10.20.0.200}"
PXE_DHCP_RANGE_END="${PXE_DHCP_RANGE_END:-10.20.0.230}"
PXE_DHCP_LEASE="${PXE_DHCP_LEASE:-1h}"
TALOS_ASSETS_DIR="${TALOS_ASSETS_DIR:-/root/talos/assets}"

mkdir -p "${HTTP_ROOT}/talos-pxe" "${HTTP_ROOT}/talos-configs/by-mac" "${DNSMASQ_ROOT}"

cp "${TALOS_ASSETS_DIR}/kernel-amd64" "${HTTP_ROOT}/talos-pxe/kernel-amd64"
cp "${TALOS_ASSETS_DIR}/initramfs-amd64.xz" "${HTTP_ROOT}/talos-pxe/initramfs-amd64.xz"

cat >"${HTTP_ROOT}/talos-pxe/boot.ipxe" <<EOF
#!ipxe
set base-url ${HTTP_BASE_URL}${PXE_HTTP_PATH}
set config-url ${HTTP_BASE_URL}${CONFIG_HTTP_PATH}/\${net0/mac}.yaml
kernel \${base-url}/kernel-amd64 talos.platform=metal slab_nomerge pti=on init_on_alloc=1 console=tty0 consoleblank=0 printk.devkmsg=on talos.config=\${config-url}
initrd \${base-url}/initramfs-amd64.xz
boot
EOF

cat >"${DNSMASQ_ROOT}/talos-pxe.conf" <<EOF
port=0
interface=${PXE_INTERFACE}
bind-interfaces
enable-tftp
tftp-root=${TFTP_ROOT}
log-dhcp
dhcp-range=${PXE_DHCP_RANGE_START},${PXE_DHCP_RANGE_END},255.255.255.0,${PXE_DHCP_LEASE}
dhcp-option=option:router,${PXE_GATEWAY}
dhcp-option=option:dns-server,${PXE_DNS_SERVER}
dhcp-userclass=set:ipxe,iPXE
dhcp-vendorclass=set:httpclient,HTTPClient
dhcp-match=set:efi_x86_64,option:client-arch,7
dhcp-match=set:efi_x86_64,option:client-arch,9
dhcp-boot=tag:ipxe,${HTTP_BASE_URL}${PXE_HTTP_PATH}/boot.ipxe
dhcp-boot=tag:httpclient,${HTTP_BASE_URL}${PXE_HTTP_PATH}/boot.ipxe
dhcp-boot=tag:!ipxe,tag:!httpclient,tag:efi_x86_64,ipxe.efi
dhcp-boot=tag:!ipxe,tag:!httpclient,tag:!efi_x86_64,undionly.kpxe
conf-file=${TFTP_ROOT}/dnsmasq-workers.conf
EOF

cat >"${DNSMASQ_ROOT}/dnsmasq-workers.conf" <<EOF
# Generated worker PXE inventory
EOF

while read -r worker_name worker_ip worker_mac worker_pxe_mac; do
  cp "${CONFIG_DIR}/${worker_name}.yaml" "${HTTP_ROOT}/talos-configs/by-mac/${worker_pxe_mac}.yaml"
  printf 'dhcp-host=%s,set:%s,%s,%s\n' "${worker_pxe_mac}" "${worker_name}" "${worker_name}" "${PXE_DHCP_LEASE}" >>"${DNSMASQ_ROOT}/dnsmasq-workers.conf"
done < <(worker_inventory_rows)

echo "Generated PXE assets in ${OUTPUT_DIR}"
