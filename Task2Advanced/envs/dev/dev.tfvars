environment = "dev"
vm_name     = "future-2-0-dev"

cores             = 2
memory_gb         = 2
data_disk_size_gb = 20

image_id  = "fd8jcu0hns086qm7ldj7"
subnet_id = "e9b2ik1ffrmdvbjo2mgv"

ssh_public_key_path = "C:/Users/User/.ssh/id_ed25519.pub"

nat         = true
preemptible = true

security_group_ids = []

labels = {
  project = "architecture-future-2-0"
  owner   = "platform-team"
}