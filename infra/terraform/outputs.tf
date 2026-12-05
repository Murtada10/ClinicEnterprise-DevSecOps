output "managed_namespaces" {
  description = "List of Terraform-managed ClinicEnterprise namespaces"
  value       = sort([for ns in kubernetes_namespace.clinic_ns : ns.metadata[0].name])
}
