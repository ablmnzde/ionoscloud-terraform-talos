# Longhorn Notes

Longhorn worked cleanly once the node image contract was treated explicitly.

Key lessons:

- Talos host extensions are part of the node image contract
- dedicated worker disks are preferable to root-backed storage paths
- worker recovery is incomplete until both config and image capabilities match

This repository does not install Longhorn automatically, but it keeps the
infrastructure and helper patterns needed to support a Longhorn-backed worker
layout.
