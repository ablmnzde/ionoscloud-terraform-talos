# Basic Example

This example provisions the root module with mostly default values.

## Usage

```bash
terraform init
terraform plan
terraform apply
```

You will typically want to override at least:

- `dc_name`
- `ssh_public_key_paths`
- server sizes and IP layout if the defaults do not fit your environment
