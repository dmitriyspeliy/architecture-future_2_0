output "vm_id" {
  description = "ID of the dev virtual machine."
  value       = module.vm.vm_id
}

output "vm_name" {
  description = "Name of the dev virtual machine."
  value       = module.vm.vm_name
}

output "internal_ip" {
  description = "Internal IP address of the dev virtual machine."
  value       = module.vm.internal_ip
}

output "external_ip" {
  description = "External IP address of the dev virtual machine."
  value       = module.vm.external_ip
}

output "data_disk_id" {
  description = "ID of the attached data disk."
  value       = module.vm.data_disk_id
}

output "zone" {
  description = "Availability zone of the dev virtual machine."
  value       = module.vm.zone
}