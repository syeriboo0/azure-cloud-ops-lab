variable "location" {
  type    = string
  default = "koreacentral"
}

variable "prefix" {
  type    = string
  default = "cloudops"
}

variable "my_ip" {
  type = string
}

variable "vm_size" {
  type    = string
  default = "Standard_B1s"
}

variable "admin_username" {
  type    = string
  default = "azureuser"
}

variable "ssh_public_key_path" {
  type    = string
  default = "~/.ssh/labvm.pub"
}

variable "tags" {
  type = map(string)
  default = {
    project = "azure-cloud-ops-lab"
    owner   = "farah"
    env     = "lab"
  }
}

variable "image_sku" {
  type    = string
  default = "server"
}

variable "alert_email" {
  description = "Where alert emails are sent"
  type        = string
}

variable "low_memory_bytes" {
  description = "Alert when available memory drops below this (bytes)"
  type        = number
  default     = 104857600 # 100 MB
}
