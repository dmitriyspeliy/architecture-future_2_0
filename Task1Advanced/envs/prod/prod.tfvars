environment = "prod"
vm_name     = "future-2-0-prod"

cores             = 4
memory_gb         = 8
data_disk_size_gb = 100

image_id  = "replace-with-image-id"
subnet_id = "e2li2cokb6skcnf5uike"

ssh_public_key_path = "~/.ssh/id_ed25519.pub"

nat         = false
preemptible = false

security_group_ids = []

labels = {
  project     = "architecture-future-2-0"
  owner       = "platform-team"
  criticality = "high"
}