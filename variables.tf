variable "azure_region" {
  description = "Región de Azure"
  type        = string
  default     = "brazilsouth"
}

variable "tamano_vm" {
  description = "Tamaño de la máquina virtual"
  type        = string
  default     = "Standard_A1_v2"
}