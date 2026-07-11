variable "name" {
  description = "Name of the virtual machine."
  type        = string

  validation {
    condition     = length(trimspace(var.name)) > 0
    error_message = "The VM name must not be empty."
  }
}

variable "cores" {
  description = "Number of vCPU cores allocated to the virtual machine."
  type        = number

  validation {
    condition     = var.cores >= 1 && floor(var.cores) == var.cores
    error_message = "The number of CPU cores must be a positive integer."
  }
}

variable "memory_gb" {
  description = "Amount of RAM allocated to the virtual machine, in GB."
  type        = number

  validation {
    condition     = var.memory_gb > 0
    error_message = "The amount of RAM must be greater than zero."
  }
}

variable "core_fraction" {
  description = "Baseline CPU performance as a percentage."
  type        = number
  default     = 100

  validation {
    condition     = var.core_fraction > 0 && var.core_fraction <= 100
    error_message = "Core fraction must be between 1 and 100."
  }
}

variable "platform_id" {
  description = "Yandex Compute Cloud hardware platform."
  type        = string
  default     = "standard-v3"
}

variable "image_id" {
  description = "ID of the image used to create the boot disk."
  type        = string

  validation {
    condition     = length(trimspace(var.image_id)) > 0
    error_message = "The image ID must not be empty."
  }
}

variable "boot_disk_size_gb" {
  description = "Boot disk size in GB."
  type        = number
  default     = 20

  validation {
    condition     = var.boot_disk_size_gb > 0
    error_message = "The boot disk size must be greater than zero."
  }
}

variable "boot_disk_type" {
  description = "Boot disk type."
  type        = string
  default     = "network-hdd"
}

variable "data_disk_size_gb" {
  description = "Size of the attached data disk in GB."
  type        = number

  validation {
    condition     = var.data_disk_size_gb > 0
    error_message = "The attached disk size must be greater than zero."
  }
}

variable "data_disk_type" {
  description = "Type of the attached data disk."
  type        = string
  default     = "network-hdd"
}

variable "data_disk_device_name" {
  description = "Device name of the attached data disk."
  type        = string
  default     = "data-disk"

  validation {
    condition     = length(trimspace(var.data_disk_device_name)) > 0
    error_message = "The data disk device name must not be empty."
  }
}

variable "subnet_id" {
  description = "ID of the subnet to which the VM network interface is connected."
  type        = string

  validation {
    condition     = length(trimspace(var.subnet_id)) > 0
    error_message = "The subnet ID must not be empty."
  }
}

variable "security_group_ids" {
  description = "Security group IDs assigned to the VM network interface."
  type        = set(string)
  default     = []
}

variable "nat" {
  description = "Whether to assign a public IPv4 address to the VM."
  type        = bool
  default     = false
}

variable "ssh_user" {
  description = "Operating system user for SSH access."
  type        = string
  default     = "ubuntu"

  validation {
    condition     = length(trimspace(var.ssh_user)) > 0
    error_message = "The SSH user must not be empty."
  }
}

variable "ssh_public_key" {
  description = "Public SSH key added to the VM metadata."
  type        = string

  validation {
    condition     = length(trimspace(var.ssh_public_key)) > 0
    error_message = "The public SSH key must not be empty."
  }
}

variable "preemptible" {
  description = "Whether the VM is preemptible."
  type        = bool
  default     = false
}

variable "description" {
  description = "Optional VM description."
  type        = string
  default     = null
}

variable "labels" {
  description = "Labels assigned to the VM and attached disk."
  type        = map(string)
  default     = {}
}