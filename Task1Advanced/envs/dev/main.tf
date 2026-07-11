module "vm" {
  source = "../../modules/vm"

  name              = var.vm_name
  cores             = var.cores
  memory_gb         = var.memory_gb
  data_disk_size_gb = var.data_disk_size_gb

  subnet_id          = var.subnet_id
  security_group_ids = var.security_group_ids
  image_id           = var.image_id

  ssh_public_key = file(pathexpand(var.ssh_public_key_path))

  nat         = var.nat
  preemptible = var.preemptible

  labels = merge(
    var.labels,
    {
      environment = var.environment
      managed-by  = "terraform"
    }
  )
}