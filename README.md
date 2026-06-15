# ionoscloud-terraform-talos

Terraform module and helper scripts for running a small private Talos
Kubernetes cluster on IONOS Cloud.

This repository is prepared as a neutral export of the Talos PoC work:

- one bastion host with public SSH access
- one Talos control plane node
- multiple private Talos worker nodes
- optional Managed NAT Gateway
- optional public ingress Network Load Balancer
- optional worker storage disks for Longhorn
- helper scripts for NoCloud and PXE experiments

## Repository Layout

Infrastructure roles with stable interfaces are extracted into dedicated Terraform modules:

- `modules/ionoscloud-bastion`
- `modules/ionoscloud-nat-gateway`
- `modules/ionoscloud-network-load-balancer`
- `modules/ionoscloud-talos-node`

Additional repository structure:

- `main.tf`, `variables.tf`, `locals.tf`, `outputs.tf`, `data.tf`, `versions.tf`: root Terraform module
- `cloud-init.yaml.tftpl`: Ubuntu bootstrap cloud-init template
- `examples/basic`: minimal example using the root module
- `docs`: operator-oriented notes and experiment outcomes
- `scripts`: helper scripts for worker config rendering and bootstrap experiments

## Quick Start

See [`examples/basic`](examples/basic/README.md) for the simplest module usage.

Typical workflow:

```bash
terraform init
terraform plan
terraform apply
```

## Tooling

- `pre-commit`
- `terraform fmt`
- `terraform validate`
- `terraform-docs`
- `tflint`

Install hooks:

```bash
pre-commit install
tflint --init
```

## Notes

- This repository intentionally keeps the root module generic.
- Operator playbooks and experimental paths live under [`docs`](docs/README.md).
- PXE is documented as an experiment, not as the default recommended worker
  lifecycle.
