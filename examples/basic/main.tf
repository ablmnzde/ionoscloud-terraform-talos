provider "ionoscloud" {}

module "talos_cluster" {
  source = "../.."

  dc_name = "ExampleTalosDC"

  ssh_public_key_paths = [
    pathexpand("~/.ssh/id_rsa.pub"),
  ]
}
