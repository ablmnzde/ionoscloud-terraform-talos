#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
MODULE_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"

SSH_BIN="${SSH_BIN:-ssh}"
SCP_BIN="${SCP_BIN:-scp}"
BASTION_HOST="${BASTION_HOST:-root@127.0.0.1}"
BASTION_PORT="${BASTION_PORT:-2222}"
REMOTE_HTTP_ROOT="${REMOTE_HTTP_ROOT:-/var/www/html}"
REMOTE_TFTP_ROOT="${REMOTE_TFTP_ROOT:-/srv/tftp}"
REMOTE_DNSMASQ_CONF_DIR="${REMOTE_DNSMASQ_CONF_DIR:-/etc/dnsmasq.d}"
REMOTE_NGINX_CONF_DIR="${REMOTE_NGINX_CONF_DIR:-/etc/nginx/conf.d}"
LOCAL_PXE_DIR="${LOCAL_PXE_DIR:-${MODULE_DIR}/.generated/pxe}"

"${SSH_BIN}" -p "${BASTION_PORT}" "${BASTION_HOST}" '
  set -euo pipefail
  export DEBIAN_FRONTEND=noninteractive
  apt-get update
  apt-get install -y dnsmasq ipxe nginx
  mkdir -p "'"${REMOTE_HTTP_ROOT}"'/talos-pxe" "'"${REMOTE_HTTP_ROOT}"'/talos-configs/by-mac" "'"${REMOTE_TFTP_ROOT}"'"
  cp /usr/lib/ipxe/undionly.kpxe "'"${REMOTE_TFTP_ROOT}"'/"
  cp /usr/lib/ipxe/ipxe.efi "'"${REMOTE_TFTP_ROOT}"'/"
'

"${SCP_BIN}" -P "${BASTION_PORT}" \
  "${LOCAL_PXE_DIR}/http/talos-pxe/kernel-amd64" \
  "${LOCAL_PXE_DIR}/http/talos-pxe/initramfs-amd64.xz" \
  "${LOCAL_PXE_DIR}/http/talos-pxe/boot.ipxe" \
  "${BASTION_HOST}:${REMOTE_HTTP_ROOT}/talos-pxe/"

"${SCP_BIN}" -P "${BASTION_PORT}" "${LOCAL_PXE_DIR}/http/talos-configs/by-mac/"*.yaml "${BASTION_HOST}:${REMOTE_HTTP_ROOT}/talos-configs/by-mac/"
"${SCP_BIN}" -P "${BASTION_PORT}" "${LOCAL_PXE_DIR}/dnsmasq/talos-pxe.conf" "${BASTION_HOST}:${REMOTE_DNSMASQ_CONF_DIR}/talos-pxe.conf"
"${SCP_BIN}" -P "${BASTION_PORT}" "${LOCAL_PXE_DIR}/dnsmasq/dnsmasq-workers.conf" "${BASTION_HOST}:${REMOTE_TFTP_ROOT}/dnsmasq-workers.conf"

"${SSH_BIN}" -p "${BASTION_PORT}" "${BASTION_HOST}" '
  set -euo pipefail
  cat >"'"${REMOTE_NGINX_CONF_DIR}"'/talos-pxe.conf" <<'\''EOF'\''
server {
  listen 80 default_server;
  listen [::]:80 default_server;
  server_name _;
  root '"${REMOTE_HTTP_ROOT}"';

  location /talos-pxe/ {
    allow 127.0.0.1/32;
    allow 10.10.0.0/24;
    allow 10.20.0.0/24;
    deny all;
    try_files $uri =404;
  }

  location /talos-configs/ {
    allow 127.0.0.1/32;
    allow 10.10.0.0/24;
    allow 10.20.0.0/24;
    deny all;
    try_files $uri =404;
  }

  location / {
    return 403;
  }
}
EOF
  rm -f /etc/nginx/sites-enabled/default
  chmod 644 "'"${REMOTE_HTTP_ROOT}"'/talos-pxe/"*
  chown root:root "'"${REMOTE_HTTP_ROOT}"'/talos-pxe/"*
  nginx -t
  systemctl enable dnsmasq
  systemctl restart dnsmasq
  systemctl reload nginx || systemctl restart nginx
'

echo "Prepared bastion PXE services on ${BASTION_HOST}:${BASTION_PORT}"
