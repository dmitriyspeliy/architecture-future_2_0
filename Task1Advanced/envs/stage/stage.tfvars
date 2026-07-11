environment = "stage"
vm_name     = "future-2-0-stage"

cores             = 2
memory_gb         = 4
data_disk_size_gb = 40

image_id  = "replace-with-image-id"
subnet_id = "b0chij5t192620jqtdjv"

ssh_public_key_path = "~/.ssh/id_ed25519.pub"

nat         = true
preemptible = false

security_group_ids = []

labels = {
  project = "architecture-future-2-0"
  owner   = "platform-team"
}