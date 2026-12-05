variable "kubeconfig_path" {
  description = "Path to kubeconfig file"
  type        = string
  default     = "~/.kube/config"
}

variable "kube_context" {
  description = "Kubernetes context name for k3d cluster"
  type        = string
  default     = "k3d-clinic-k8s"
}

variable "namespaces" {
  description = "Isolated Kubernetes namespaces for ClinicEnterprise"
  type        = list(string)
  default     = ["clinic-db", "clinic-app", "clinic-cdc", "clinic-obs"]
}
