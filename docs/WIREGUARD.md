# WireGuard Notes

WireGuard on the bastion is useful when the operator wants direct laptop access
to the private Talos network without tunneling everything through SSH.

This repository does not treat WireGuard as part of the default infrastructure
path, but the pattern can be layered on top of the bastion host cleanly.
