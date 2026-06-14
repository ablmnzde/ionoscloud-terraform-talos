# Direct Talos Workers

This repository includes helper paths for moving beyond the original
`Ubuntu -> kexec -> apply-config` worker flow.

## Recommended Path

The current recommended reproducible path is:

- generic Talos worker image
- node-specific NoCloud `cidata` payload

Relevant helpers:

- `scripts/render-worker-bootstrap-configs.sh`
- `scripts/render-worker-cidata.sh`

## Experimental PXE Path

The repository also includes a PXE experiment:

- `scripts/render-worker-pxe-assets.sh`
- `scripts/prepare-bastion-pxe.sh`

The transport path was proven workable:

- DHCP/TFTP delivery
- iPXE chainloading
- Talos kernel/initramfs served over HTTP

But a fully unattended zero-touch path remains `TBD` because iPXE runtime
handoff on IONOS/virtio-net was not yet clean enough to trust as the default
worker lifecycle.
