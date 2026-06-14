# Installation Notes

This repository provisions a small private Talos cluster on IONOS Cloud using
Ubuntu as the bootstrap image for the bastion, control plane, and workers.

The intended baseline flow is:

1. create infrastructure with Terraform
2. log in to the bastion
3. generate Talos machine configs
4. transition nodes into Talos
5. bootstrap Kubernetes

## Bastion Networking

The bastion public NIC is the primary NIC inside the VM. The private NIC is
attached afterwards through a separate `ionoscloud_nic` resource, so a one-time
guest-side netplan adjustment may still be needed depending on provider
behavior.

## Recommended Worker Lifecycle

The practical worker lifecycle for repeated recovery is:

- use a generic Talos image for workers
- deliver node-specific machine config separately
- keep storage layout explicit

See [Direct Talos Workers](DIRECT_TALOS_WORKERS.md) for the NoCloud and PXE
options explored so far.
