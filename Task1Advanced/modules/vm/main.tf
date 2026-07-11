terraform {
  required_providers {
    yandex = {
      source = "yandex-cloud/yandex"
    }
  }
}

data "yandex_vpc_subnet" "selected" {
  subnet_id = var.subnet_id
}

resource "yandex_compute_disk" "attached" {
  name   = "${var.name}-data"
  type   = var.data_disk_type
  zone   = data.yandex_vpc_subnet.selected.zone
  size   = var.data_disk_size_gb
  labels = var.labels
}

resource "yandex_compute_instance" "this" {
  name        = var.name
  description = var.description
  platform_id = var.platform_id
  zone        = data.yandex_vpc_subnet.selected.zone
  labels      = var.labels

  allow_stopping_for_update = true

  resources {
    cores         = var.cores
    memory        = var.memory_gb
    core_fraction = var.core_fraction
  }

  boot_disk {
    auto_delete = true

    initialize_params {
      name     = "${var.name}-boot"
      image_id = var.image_id
      size     = var.boot_disk_size_gb
      type     = var.boot_disk_type
    }
  }

  secondary_disk {
    disk_id     = yandex_compute_disk.attached.id
    device_name = var.data_disk_device_name
    mode        = "READ_WRITE"

    # Диск управляется отдельным Terraform-ресурсом.
    auto_delete = false
  }

  network_interface {
    subnet_id          = var.subnet_id
    nat                = var.nat
    security_group_ids = var.security_group_ids
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${trimspace(var.ssh_public_key)}"
  }

  scheduling_policy {
    preemptible = var.preemptible
  }
}