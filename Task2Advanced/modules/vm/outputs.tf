output "vm_id" {
  description = "ID of the created virtual machine."
  value       = yandex_compute_instance.this.id
}

output "vm_name" {
  description = "Name of the created virtual machine."
  value       = yandex_compute_instance.this.name
}

output "vm_fqdn" {
  description = "Fully qualified domain name of the virtual machine."
  value       = yandex_compute_instance.this.fqdn
}

output "internal_ip" {
  description = "Internal IPv4 address of the virtual machine."
  value       = yandex_compute_instance.this.network_interface[0].ip_address
}

output "external_ip" {
  description = "External IPv4 address of the virtual machine, if NAT is enabled."
  value       = try(yandex_compute_instance.this.network_interface[0].nat_ip_address, null)
}

output "boot_disk_id" {
  description = "ID of the boot disk."
  value       = yandex_compute_instance.this.boot_disk[0].disk_id
}

output "data_disk_id" {
  description = "ID of the attached data disk."
  value       = yandex_compute_disk.attached.id
}

output "data_disk_name" {
  description = "Name of the attached data disk."
  value       = yandex_compute_disk.attached.name
}

output "data_disk_device_name" {
  description = "Device name of the attached data disk."
  value       = var.data_disk_device_name
}

output "zone" {
  description = "Availability zone in which the resources were created."
  value       = data.yandex_vpc_subnet.selected.zone
}