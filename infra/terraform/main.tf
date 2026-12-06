resource "kubernetes_namespace" "clinic_ns" {
  for_each = toset(var.namespaces)

  metadata {
    name = each.value
    labels = {
      project    = "clinic-enterprise"
      managed-by = "terraform"
      tier       = each.value
    }
  }
}
