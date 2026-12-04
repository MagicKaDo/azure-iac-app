variable "location" {
  description = "Azure region."
  type        = string
  default     = "swedencentral"
}

variable "kubernetes_version" {
  description = "Kubernetes version (full patch version)."
  type        = string
  default     = "1.36.5"
}

variable "node_count" {
  description = "Node count of the system pool (scaled to 1 only during upgrades)."
  type        = number
  default     = 2
}

variable "cluster_admin_object_id" {
  description = "Entra ID object ID of the cluster admin (set via TF_VAR_cluster_admin_object_id)."
  type        = string
}

variable "node_vm_size" {
  description = "VM size of the nodes."
  type        = string
  default     = "Standard_D2s_v5"
}
