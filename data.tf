data "ionoscloud_image" "ubuntu_24_04" {
  name     = "ubuntu-24.04"
  type     = "HDD"
  location = var.dc_location
}
