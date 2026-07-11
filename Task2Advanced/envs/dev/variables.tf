variable "environment" {
  description = "Environment name."
  type        = string

  validation {
    condition     = contains(["dev", "stage", "prod"], var.environment)
    error_message = "Environment must be dev, stage or prod."
  }
}

variable "vm_name" {
  description = "Virtual machine name."
  type        = string
}

variable "cores" {
  description = "Number of vCPU cores."
  type        = number
}

variable "memory_gb" {
  description = "Amount of RAM in GB."
  type        = number
}

variable "data_disk_size_gb" {
  description = "Attached data disk size in GB."
  type        = number
}

variable "subnet_id" {
  description = "Yandex Cloud subnet ID."
  type        = string
}

variable "image_id" {
  description = "Boot disk image ID."
  type        = string
}

variable "ssh_public_key" {
  description = "Public SSH key added to the virtual machine."
  type        = string
  sensitive   = true

  validation {
    condition     = length(trimspace(var.ssh_public_key)) > 0
    error_message = "The public SSH key must not be empty."
  }
}

variable "nat" {
  description = "Whether the VM receives an external IP address."
  type        = bool
  default     = false
}

variable "preemptible" {
  description = "Whether the VM is preemptible."
  type        = bool
  default     = false
}

variable "security_group_ids" {
  description = "Security groups assigned to the VM network interface."
  type        = set(string)
  default     = []
}

variable "labels" {
  description = "Additional labels assigned to resources."
  type        = map(string)
  default     = {}
}